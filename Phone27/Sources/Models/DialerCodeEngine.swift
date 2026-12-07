import Foundation

enum DialerCodeResolution {
    case emptyRecallLast
    case immediate(DialerCodePresentation)
    case mmiInterrogation(MMIResponse)
    case regularCall
}

enum DialerCodeEngine {
    /// Codes that trigger immediately upon typing the final `#` without pressing Call.
    static func immediateMatch(for dialString: String) -> DialerCodePresentation? {
        if dialString == "*#06#" {
            return .deviceInfo
        }
        return nil
    }

    /// Resolves a dial string when the user presses the green Call button.
    static func resolveOnCall(
        _ raw: String,
        carrierName: String,
        enableSamsung0Star: Bool
    ) -> DialerCodeResolution {
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return .emptyRecallLast }

        switch code {
        case "*#06#":
            return .immediate(.deviceInfo)

        case "*3001#12345#*":
            return .immediate(.fieldTest)

        case "*#0000#":
            return .immediate(.mockSettings)

        case "*#0*#":
            if enableSamsung0Star {
                return .immediate(.samsungDiagnostic)
            }
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Error performing request",
                    message: "Unknown Error",
                    isError: true,
                    rows: []
                )
            )

        case "*#21#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Call Forwarding Unconditional",
                    isError: false,
                    rows: [
                        ("Voice", "Disabled"),
                        ("Data", "Disabled"),
                        ("Fax", "Disabled"),
                        ("SMS", "Disabled"),
                        ("Sync Data Circuit", "Disabled"),
                        ("Async Data Circuit", "Disabled"),
                        ("Packet Access", "Disabled"),
                        ("PAD Access", "Disabled")
                    ]
                )
            )

        case "*#67#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Voice Call Forwarding When Busy",
                    isError: false,
                    rows: [
                        ("Status", "Disabled"),
                        ("Carrier", carrierName)
                    ]
                )
            )

        case "*#62#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Voice Call Forwarding When Unreachable",
                    isError: false,
                    rows: [
                        ("Status", "Enabled"),
                        ("Forwards to", "+1 (805) 637-7243")
                    ]
                )
            )

        case "*#61#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Voice Call Forwarding When Unanswered",
                    isError: false,
                    rows: [
                        ("Status", "Disabled"),
                        ("Delay", "20 seconds")
                    ]
                )
            )

        case "*#43#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Voice Call Waiting",
                    isError: false,
                    rows: [
                        ("Voice", "Enabled"),
                        ("Data", "Disabled")
                    ]
                )
            )

        case "*#33#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Call Barring",
                    isError: false,
                    rows: [
                        ("All Outgoing", "Disabled"),
                        ("International", "Disabled"),
                        ("All Incoming", "Disabled")
                    ]
                )
            )

        case "*#31#", "*#30#":
            let title = code == "*#31#" ? "Calling Line ID Restriction" : "Calling Line ID Presentation"
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: title,
                    isError: false,
                    rows: [
                        ("Status", "Enabled"),
                        ("Line", "Primary")
                    ]
                )
            )

        case "*#76#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Setting Interrogation Succeeded",
                    message: "Connected Line Presentation",
                    isError: false,
                    rows: [("Status", "Enabled")]
                )
            )

        case "*#5005*25371#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Test Alerts",
                    message: "Emergency Alert Test Mode",
                    isError: false,
                    rows: [("Status", "Disabled")]
                )
            )

        case "*3370#", "#3370#":
            return .mmiInterrogation(
                MMIResponse(
                    code: code,
                    title: "Error performing request",
                    message: "Unsupported on VoLTE / 5G NR network",
                    isError: true,
                    rows: []
                )
            )

        default:
            if (code.hasPrefix("*") || code.hasPrefix("#")) && code.hasSuffix("#") {
                return .mmiInterrogation(
                    MMIResponse(
                        code: code,
                        title: "Error performing request",
                        message: "Unknown Error",
                        isError: true,
                        rows: []
                    )
                )
            }
            return .regularCall
        }
    }
}
