import Foundation

enum PhoneFormatter {
    /// Formats a dialer string in the same pattern as the iOS Phone keypad:
    /// - Any string containing `*`, `#`, `,`, or `;` stays raw so USSD/MMI codes render cleanly.
    /// - Pure digits follow US/NANP formatting up to 11 digits (`1 (XXX) XXX-XXXX`), then revert to raw.
    static func formatDisplay(_ raw: String) -> String {
        guard !raw.isEmpty else { return "" }

        if raw.contains("*") || raw.contains("#") || raw.contains(",") || raw.contains(";") {
            return raw
        }

        if raw.hasPrefix("+") {
            let tailDigits = String(raw.dropFirst().filter(\.isNumber))
            if tailDigits.isEmpty { return "+" }
            if tailDigits.hasPrefix("1") {
                let rest = String(tailDigits.dropFirst())
                if rest.isEmpty { return "+1" }
                if rest.count <= 10 {
                    return "+1 " + formatNANP10(rest)
                }
            }
            return "+" + chunkInternational(tailDigits)
        }

        let digits = String(raw.filter(\.isNumber))
        guard digits.count == raw.count else { return raw }

        if digits.count <= 3 {
            return digits
        } else if digits.count <= 10 {
            return formatNANP10(digits)
        } else if digits.count == 11, digits.hasPrefix("1") {
            let rest = String(digits.dropFirst())
            return "1 " + formatNANP10(rest)
        } else {
            return digits
        }
    }

    private static func formatNANP10(_ digits: String) -> String {
        let chars = Array(digits)
        switch chars.count {
        case 0...3:
            return digits
        case 4...7:
            let p1 = String(chars[0..<3])
            let p2 = String(chars[3...])
            return "\(p1)-\(p2)"
        default:
            let p1 = String(chars[0..<3])
            let p2 = String(chars[3..<6])
            let p3 = String(chars[6...])
            return "(\(p1)) \(p2)-\(p3)"
        }
    }

    private static func chunkInternational(_ digits: String) -> String {
        var result = ""
        for (idx, ch) in digits.enumerated() {
            if idx > 0 && idx % 3 == 0 && idx < 10 {
                result.append(" ")
            }
            result.append(ch)
        }
        return result
    }

    static func digitsOnly(_ input: String) -> String {
        String(input.filter(\.isNumber))
    }

    static func t9Digits(for text: String) -> String {
        var output = ""
        for ch in text.uppercased() {
            switch ch {
            case "A", "B", "C": output.append("2")
            case "D", "E", "F": output.append("3")
            case "G", "H", "I": output.append("4")
            case "J", "K", "L": output.append("5")
            case "M", "N", "O": output.append("6")
            case "P", "Q", "R", "S": output.append("7")
            case "T", "U", "V": output.append("8")
            case "W", "X", "Y", "Z": output.append("9")
            case "0"..."9": output.append(ch)
            default: break
            }
        }
        return output
    }

    /// Generates a valid 15-digit Luhn IMEI with an Apple-style TAC prefix (35).
    static func randomValidIMEI(tacPrefix: String = "35") -> String {
        var body = tacPrefix
        while body.count < 14 {
            body.append(String(Int.random(in: 0...9)))
        }
        let check = luhnCheckDigit(for: body)
        return body + String(check)
    }

    static func randomEID() -> String {
        var result = "89049032"
        while result.count < 32 {
            result.append(String(Int.random(in: 0...9)))
        }
        return result
    }

    static func meidFromIMEI(_ imei: String) -> String {
        String(imei.prefix(14))
    }

    private static func luhnCheckDigit(for digits: String) -> Int {
        let nums = digits.compactMap { Int(String($0)) }
        var sum = 0
        for (index, digit) in nums.reversed().enumerated() {
            if index % 2 == 0 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        return (10 - (sum % 10)) % 10
    }
}
