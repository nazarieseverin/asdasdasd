import Foundation
import SwiftUI

enum PhoneLayoutMode: String, CaseIterable, Codable, Identifiable {
    case unified = "Unified"
    case classic = "Classic"

    var id: String { rawValue }
}

enum UnifiedTab: String, Hashable {
    case calls
    case contacts
    case keypad
    case search
}

enum ClassicTab: String, Hashable {
    case favorites
    case recents
    case contacts
    case keypad
    case voicemail
}

enum CallsFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case missed = "Missed"
    case voicemails = "Voicemails"
    case unknown = "Unknown Callers"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .all: return "phone"
        case .missed: return "phone.arrow.down.left"
        case .voicemails: return "recordingtape"
        case .unknown: return "questionmark.circle"
        }
    }
}

enum BackdropStyle: String, CaseIterable, Codable, Identifiable {
    case system = "System"
    case softAmbient = "Ambient Glass"
    case darkDepth = "Refractive Depth"

    var id: String { rawValue }
}

enum CallActionMode: String, CaseIterable, Codable, Identifiable {
    case simulatedCall = "In-App Call UI"
    case systemTelHandoff = "System Phone Handoff"

    var id: String { rawValue }
}

struct PosterPalette: Codable, Hashable {
    var topHex: String
    var bottomHex: String
    var accentHex: String

    var topColor: Color { Color(hex: topHex) }
    var bottomColor: Color { Color(hex: bottomHex) }
    var accentColor: Color { Color(hex: accentHex) }
}

struct MockContact: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var firstName: String
    var lastName: String
    var phoneNumber: String
    var label: String = "mobile"
    var isFavorite: Bool = false
    var favoriteMethod: String = "mobile"
    var company: String = ""
    var email: String = ""
    var palette: PosterPalette

    var fullName: String {
        [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var initials: String {
        let f = firstName.first.map(String.init) ?? ""
        let l = lastName.first.map(String.init) ?? ""
        let combined = (f + l).uppercased()
        return combined.isEmpty ? "#" : combined
    }

    var sortKey: String {
        let key = lastName.isEmpty ? firstName : lastName
        return String(key.uppercased().prefix(1))
    }
}

enum CallDirection: String, Codable {
    case outgoing
    case incoming
    case missed
}

struct CallRecord: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var displayName: String
    var number: String
    var label: String
    var direction: CallDirection
    var timestamp: Date
    var durationSeconds: Int?
    var isUnknownCaller: Bool = false
    var contactID: UUID?

    var formattedDuration: String {
        guard let durationSeconds else { return "Canceled" }
        if durationSeconds < 60 {
            return "\(durationSeconds) sec"
        }
        let mins = durationSeconds / 60
        let secs = durationSeconds % 60
        return secs == 0 ? "\(mins) min" : "\(mins) min \(secs) sec"
    }
}

struct VoicemailItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var callerName: String
    var number: String
    var location: String
    var timestamp: Date
    var durationSeconds: Int
    var transcript: String
    var isUnread: Bool
    var contactID: UUID?

    var formattedLength: String {
        String(format: "%d:%02d", durationSeconds / 60, durationSeconds % 60)
    }
}

struct MMIResponse: Identifiable, Equatable {
    let id = UUID()
    let code: String
    let title: String
    let message: String
    let isError: Bool
    let rows: [(String, String)]

    static func == (lhs: MMIResponse, rhs: MMIResponse) -> Bool {
        lhs.id == rhs.id
    }
}

enum DialerCodePresentation: Identifiable, Equatable {
    case deviceInfo
    case fieldTest
    case mmiResult(MMIResponse)
    case samsungDiagnostic
    case mockSettings

    var id: String {
        switch self {
        case .deviceInfo: return "deviceInfo"
        case .fieldTest: return "fieldTest"
        case .mmiResult(let res): return "mmi-\(res.id)"
        case .samsungDiagnostic: return "samsungDiagnostic"
        case .mockSettings: return "mockSettings"
        }
    }
}

struct ActiveCallSession: Identifiable, Equatable {
    let id = UUID()
    let displayName: String
    let formattedNumber: String
    let subtitle: String
    let palette: PosterPalette
    let initials: String
    let startedAt: Date
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 0.2
            g = 0.25
            b = 0.35
        }
        self.init(red: r, green: g, blue: b)
    }
}
