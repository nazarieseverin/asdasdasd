import AVFoundation
import Foundation
import os
import UIKit

/// Synthesizes genuine ITU-T Q.23 dual-tone multi-frequency (DTMF) audio with zero-click envelopes
/// and triggers iOS-matched tactile haptics immediately on key touch-down.
@MainActor
final class DTMFEngine {
    static let shared = DTMFEngine()

    private struct SynthState {
        var isPlaying = false
        var envelope: Float = 0
        var targetEnvelope: Float = 0
        var freqLow: Double = 697
        var freqHigh: Double = 1209
        var phaseLow: Double = 0
        var phaseHigh: Double = 0
        var sampleRate: Double = 44_100
    }

    private let stateLock = OSAllocatedUnfairLock(initialState: SynthState())
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var stopWorkItem: DispatchWorkItem?
    private var toneStartTime: Date?
    private var isAudioConfigured = false

    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let impactSoft = UIImpactFeedbackGenerator(style: .soft)

    var tonesEnabled: Bool = true
    var hapticsEnabled: Bool = true

    private static let dtmfFrequencies: [String: (Double, Double)] = [
        "1": (697, 1209),
        "2": (697, 1336),
        "3": (697, 1477),
        "4": (770, 1209),
        "5": (770, 1336),
        "6": (770, 1477),
        "7": (852, 1209),
        "8": (852, 1336),
        "9": (852, 1477),
        "*": (941, 1209),
        "0": (941, 1336),
        "#": (941, 1477)
    ]

    private init() {
        impactLight.prepare()
        impactMedium.prepare()
        impactSoft.prepare()
    }

    func prepareIfNeeded() {
        guard !isAudioConfigured else { return }
        isAudioConfigured = true

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Audio session failures should never block UI interactions
        }

        let audioEngine = AVAudioEngine()
        let format = audioEngine.outputNode.outputFormat(forBus: 0)
        let sr = format.sampleRate > 0 ? format.sampleRate : 44_100

        stateLock.withLock { state in
            state.sampleRate = sr
        }

        let lockRef = stateLock
        let node = AVAudioSourceNode { _, _, frameCount, audioBufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let twoPi = 2.0 * Double.pi

            lockRef.withLock { state in
                let stepLow = twoPi * state.freqLow / state.sampleRate
                let stepHigh = twoPi * state.freqHigh / state.sampleRate
                let attackStep: Float = Float(1.0 / (0.005 * state.sampleRate))
                let releaseStep: Float = Float(1.0 / (0.008 * state.sampleRate))

                for frame in 0..<Int(frameCount) {
                    if state.envelope < state.targetEnvelope {
                        state.envelope = min(state.targetEnvelope, state.envelope + attackStep)
                    } else if state.envelope > state.targetEnvelope {
                        state.envelope = max(state.targetEnvelope, state.envelope - releaseStep)
                    }

                    let sample: Float
                    if state.envelope > 0.0001 {
                        let sLow = sin(state.phaseLow)
                        let sHigh = sin(state.phaseHigh)
                        sample = Float((sLow + sHigh) * 0.14) * state.envelope
                        state.phaseLow += stepLow
                        state.phaseHigh += stepHigh
                        if state.phaseLow >= twoPi { state.phaseLow -= twoPi }
                        if state.phaseHigh >= twoPi { state.phaseHigh -= twoPi }
                    } else {
                        sample = 0
                        state.isPlaying = false
                    }

                    for buffer in buffers {
                        let capacity = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
                        if frame < capacity, let data = buffer.mData?.assumingMemoryBound(to: Float.self) {
                            data[frame] = sample
                        }
                    }
                }
            }
            return noErr
        }

        let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)
        audioEngine.attach(node)
        audioEngine.connect(node, to: audioEngine.mainMixerNode, format: renderFormat)
        audioEngine.mainMixerNode.outputVolume = 1.0

        do {
            try audioEngine.start()
            self.engine = audioEngine
            self.sourceNode = node
        } catch {
            self.engine = nil
            self.sourceNode = nil
        }
    }

    func startTone(for key: String) {
        if hapticsEnabled {
            impactLight.impactOccurred(intensity: 0.72)
            impactLight.prepare()
        }

        guard tonesEnabled, let freqs = Self.dtmfFrequencies[key] else { return }
        prepareIfNeeded()

        stopWorkItem?.cancel()
        stopWorkItem = nil
        toneStartTime = Date()

        if let engine, !engine.isRunning {
            try? engine.start()
        }

        stateLock.withLock { state in
            state.freqLow = freqs.0
            state.freqHigh = freqs.1
            state.isPlaying = true
            state.targetEnvelope = 1.0
        }
    }

    func stopTone() {
        let minDuration: TimeInterval = 0.085
        let elapsed = toneStartTime.map { Date().timeIntervalSince($0) } ?? minDuration
        let remaining = max(0, minDuration - elapsed)

        stopWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.stateLock.withLock { state in
                state.targetEnvelope = 0.0
            }
        }
        stopWorkItem = work

        if remaining > 0.005 {
            DispatchQueue.main.asyncAfter(deadline: .now() + remaining, execute: work)
        } else {
            work.perform()
        }
    }

    func playBriefTone(for key: String) {
        startTone(for: key)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) { [weak self] in
            self?.stopTone()
        }
    }

    func hapticDelete() {
        guard hapticsEnabled else { return }
        impactSoft.impactOccurred(intensity: 0.6)
        impactSoft.prepare()
    }

    func hapticAction() {
        guard hapticsEnabled else { return }
        impactMedium.impactOccurred(intensity: 0.85)
        impactMedium.prepare()
    }
}
