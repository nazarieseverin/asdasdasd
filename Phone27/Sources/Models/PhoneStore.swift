import Contacts
import Foundation
import Observation
import SwiftUI
import UIKit

@MainActor
@Observable
final class PhoneStore {
    // Navigation & Layout
    var layoutMode: PhoneLayoutMode {
        didSet { UserDefaults.standard.set(layoutMode.rawValue, forKey: "phone.layoutMode") }
    }
    var selectedUnifiedTab: UnifiedTab = .keypad
    var selectedClassicTab: ClassicTab = .keypad
    var callsFilter: CallsFilter = .all
    var searchText: String = ""

    // iOS 27 Liquid Glass & Appearance Preferences
    /// 0.0 = Ultra Clear (iOS 27 Liquid Glass slider), 1.0 = Tinted / Frosted
    var glassClarity: Double {
        didSet { UserDefaults.standard.set(glassClarity, forKey: "phone.glassClarity") }
    }
    var backdropStyle: BackdropStyle {
        didSet { UserDefaults.standard.set(backdropStyle.rawValue, forKey: "phone.backdropStyle") }
    }
    var callActionMode: CallActionMode {
        didSet { UserDefaults.standard.set(callActionMode.rawValue, forKey: "phone.callActionMode") }
    }
    var tonesEnabled: Bool {
        didSet {
            UserDefaults.standard.set(tonesEnabled, forKey: "phone.tonesEnabled")
            DTMFEngine.shared.tonesEnabled = tonesEnabled
        }
    }
    var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: "phone.hapticsEnabled")
            DTMFEngine.shared.hapticsEnabled = hapticsEnabled
        }
    }
    var enableSamsung0Star: Bool {
        didSet { UserDefaults.standard.set(enableSamsung0Star, forKey: "phone.enableSamsung0Star") }
    }

    // Customizable Device Info (*#06#) & Field Test (*3001#12345#*)
    var eid: String { didSet { UserDefaults.standard.set(eid, forKey: "phone.eid") } }
    var imei1: String { didSet { UserDefaults.standard.set(imei1, forKey: "phone.imei1") } }
    var imei2: String { didSet { UserDefaults.standard.set(imei2, forKey: "phone.imei2") } }
    var meid: String { didSet { UserDefaults.standard.set(meid, forKey: "phone.meid") } }
    var iccid: String { didSet { UserDefaults.standard.set(iccid, forKey: "phone.iccid") } }
    var carrierName: String { didSet { UserDefaults.standard.set(carrierName, forKey: "phone.carrierName") } }
    var ratType: String { didSet { UserDefaults.standard.set(ratType, forKey: "phone.ratType") } }

    // Dialer State
    var dialString: String = ""
    var lastDialedNumber: String = "+14085550192"
    var isPerformingMMIRequest: Bool = false
    var activePresentation: DialerCodePresentation?
    var activeCallSession: ActiveCallSession?
    var pendingAddNumber: String?
    var selectedContactForDetail: MockContact?

    // Data Stores
    var contacts: [MockContact] = []
    var callRecords: [CallRecord] = []
    var voicemails: [VoicemailItem] = []
    var hasImportedDeviceContacts: Bool = false

    init() {
        let ud = UserDefaults.standard
        self.layoutMode = PhoneLayoutMode(rawValue: ud.string(forKey: "phone.layoutMode") ?? "") ?? .unified
        self.glassClarity = ud.object(forKey: "phone.glassClarity") as? Double ?? 0.35
        self.backdropStyle = BackdropStyle(rawValue: ud.string(forKey: "phone.backdropStyle") ?? "") ?? .system
        self.callActionMode = CallActionMode(rawValue: ud.string(forKey: "phone.callActionMode") ?? "") ?? .simulatedCall
        self.tonesEnabled = ud.object(forKey: "phone.tonesEnabled") as? Bool ?? true
        self.hapticsEnabled = ud.object(forKey: "phone.hapticsEnabled") as? Bool ?? true
        self.enableSamsung0Star = ud.object(forKey: "phone.enableSamsung0Star") as? Bool ?? false

        let savedIMEI1 = ud.string(forKey: "phone.imei1") ?? "356942841093824"
        let savedIMEI2 = ud.string(forKey: "phone.imei2") ?? "356942841093832"
        self.eid = ud.string(forKey: "phone.eid") ?? "89049032005008882600138945107241"
        self.imei1 = savedIMEI1
        self.imei2 = savedIMEI2
        self.meid = ud.string(forKey: "phone.meid") ?? String(savedIMEI1.prefix(14))
        self.iccid = ud.string(forKey: "phone.iccid") ?? "8914800000837492014"
        self.carrierName = ud.string(forKey: "phone.carrierName") ?? "T-Mobile"
        self.ratType = ud.string(forKey: "phone.ratType") ?? "5G SA"

        DTMFEngine.shared.tonesEnabled = tonesEnabled
        DTMFEngine.shared.hapticsEnabled = hapticsEnabled

        seedDemoData()
    }

    // MARK: - Keypad Input & Codes

    func appendDigit(_ char: String) {
        dialString.append(char)
        checkImmediateCode()
    }

    func replaceLastCharacter(with char: String) {
        guard !dialString.isEmpty else {
            dialString.append(char)
            checkImmediateCode()
            return
        }
        dialString.removeLast()
        dialString.append(char)
        checkImmediateCode()
    }

    func deleteLastDigit() {
        guard !dialString.isEmpty else { return }
        dialString.removeLast()
    }

    func clearDialString() {
        dialString = ""
    }

    func pasteIntoDialer(_ text: String) {
        let allowed = Set("0123456789+*#,;")
        let cleaned = String(text.filter { allowed.contains($0) })
        guard !cleaned.isEmpty else { return }
        dialString.append(cleaned)
        checkImmediateCode()
    }

    private func checkImmediateCode() {
        if let immediate = DialerCodeEngine.immediateMatch(for: dialString) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                guard let self else { return }
                self.activePresentation = immediate
            }
        }
    }

    func performCallAction() {
        DTMFEngine.shared.hapticAction()
        let resolution = DialerCodeEngine.resolveOnCall(
            dialString,
            carrierName: carrierName,
            enableSamsung0Star: enableSamsung0Star
        )

        switch resolution {
        case .emptyRecallLast:
            if !lastDialedNumber.isEmpty {
                dialString = lastDialedNumber
            }

        case .immediate(let presentation):
            activePresentation = presentation

        case .mmiInterrogation(let response):
            isPerformingMMIRequest = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self else { return }
                self.isPerformingMMIRequest = false
                self.activePresentation = .mmiResult(response)
            }

        case .regularCall:
            startOutgoingCall(to: dialString)
        }
    }

    func startOutgoingCall(to number: String, contact: MockContact? = nil) {
        let trimmed = number.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        lastDialedNumber = trimmed

        let matched = contact ?? findExactContact(for: trimmed)

        if callActionMode == .systemTelHandoff {
            let clean = trimmed.filter { "0123456789+*#".contains($0) }
            if let url = URL(string: "tel://\(clean)"), UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
                return
            }
        }

        let display = matched?.fullName ?? PhoneFormatter.formatDisplay(trimmed)
        let formattedNum = PhoneFormatter.formatDisplay(trimmed)
        let subtitle = matched?.label ?? "mobile"
        let palette = matched?.palette ?? PosterPalette(topHex: "1C2738", bottomHex: "0D1117", accentHex: "4D8DFF")

        activeCallSession = ActiveCallSession(
            displayName: display,
            formattedNumber: formattedNum,
            subtitle: subtitle,
            palette: palette,
            initials: matched?.initials ?? "#",
            startedAt: Date()
        )

        let record = CallRecord(
            displayName: display,
            number: trimmed,
            label: subtitle,
            direction: .outgoing,
            timestamp: Date(),
            durationSeconds: nil,
            isUnknownCaller: matched == nil,
            contactID: matched?.id
        )
        callRecords.insert(record, at: 0)
    }

    func endActiveCall(duration: Int) {
        if !callRecords.isEmpty {
            callRecords[0].durationSeconds = max(1, duration)
        }
        activeCallSession = nil
    }

    func randomizeMockIdentifiers() {
        let newIMEI1 = PhoneFormatter.randomValidIMEI()
        let newIMEI2 = PhoneFormatter.randomValidIMEI()
        imei1 = newIMEI1
        imei2 = newIMEI2
        meid = PhoneFormatter.meidFromIMEI(newIMEI1)
        eid = PhoneFormatter.randomEID()
    }

    // MARK: - T9 & Contact Matching

    var t9MatchedContacts: [MockContact] {
        guard !dialString.isEmpty,
              !dialString.contains("*"),
              !dialString.contains("#") else {
            return []
        }

        let queryDigits = PhoneFormatter.digitsOnly(dialString)
        guard !queryDigits.isEmpty else { return [] }

        return contacts.filter { contact in
            let phoneDigits = PhoneFormatter.digitsOnly(contact.phoneNumber)
            let nameT9 = PhoneFormatter.t9Digits(for: contact.fullName)
            let firstT9 = PhoneFormatter.t9Digits(for: contact.firstName)
            let lastT9 = PhoneFormatter.t9Digits(for: contact.lastName)
            return phoneDigits.contains(queryDigits)
                || nameT9.hasPrefix(queryDigits)
                || firstT9.hasPrefix(queryDigits)
                || lastT9.hasPrefix(queryDigits)
        }
    }

    func findExactContact(for number: String) -> MockContact? {
        let target = PhoneFormatter.digitsOnly(number)
        guard target.count >= 4 else { return nil }
        return contacts.first { contact in
            let cDigits = PhoneFormatter.digitsOnly(contact.phoneNumber)
            return cDigits == target || cDigits.hasSuffix(target) || target.hasSuffix(cDigits)
        }
    }

    var favoriteContacts: [MockContact] {
        contacts.filter(\.isFavorite)
    }

    var filteredCalls: [CallRecord] {
        switch callsFilter {
        case .all:
            return callRecords
        case .missed:
            return callRecords.filter { $0.direction == .missed }
        case .voicemails:
            return []
        case .unknown:
            return callRecords.filter(\.isUnknownCaller)
        }
    }

    func addContact(firstName: String, lastName: String, phone: String, label: String, favorite: Bool = false) {
        let palettes: [PosterPalette] = [
            PosterPalette(topHex: "305F72", bottomHex: "192935", accentHex: "56CFE1"),
            PosterPalette(topHex: "5E4B8B", bottomHex: "231942", accentHex: "B892FF"),
            PosterPalette(topHex: "7F4F24", bottomHex: "2D1B0D", accentHex: "E6A15C"),
            PosterPalette(topHex: "2D6A4F", bottomHex: "12291E", accentHex: "52B788")
        ]
        let chosen = palettes[contacts.count % palettes.count]
        let newContact = MockContact(
            firstName: firstName.trimmingCharacters(in: .whitespaces),
            lastName: lastName.trimmingCharacters(in: .whitespaces),
            phoneNumber: phone,
            label: label,
            isFavorite: favorite,
            palette: chosen
        )
        contacts.append(newContact)
        contacts.sort { $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending }
    }

    // MARK: - Optional Real Device Contacts Import

    func importDeviceContacts() async {
        let store = CNContactStore()
        do {
            let granted = try await store.requestAccess(for: .contacts)
            guard granted else { return }

            let keys: [CNKeyDescriptor] = [
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactOrganizationNameKey as CNKeyDescriptor
            ]
            let request = CNContactFetchRequest(keysToFetch: keys)
            var imported: [MockContact] = []
            let palettes: [PosterPalette] = [
                PosterPalette(topHex: "24486E", bottomHex: "101D2C", accentHex: "5AA9E6"),
                PosterPalette(topHex: "4B3869", bottomHex: "1C142B", accentHex: "A480F2"),
                PosterPalette(topHex: "245953", bottomHex: "0D2321", accentHex: "4FBDBA"),
                PosterPalette(topHex: "6B3A4B", bottomHex: "241319", accentHex: "E07A9A")
            ]

            try store.enumerateContacts(with: request) { cn, _ in
                guard let firstPhone = cn.phoneNumbers.first else { return }
                let rawLabel = CNLabeledValue<NSString>.localizedString(forLabel: firstPhone.label ?? "mobile")
                let palette = palettes[imported.count % palettes.count]
                let contact = MockContact(
                    firstName: cn.givenName,
                    lastName: cn.familyName,
                    phoneNumber: firstPhone.value.stringValue,
                    label: rawLabel.isEmpty ? "mobile" : rawLabel,
                    isFavorite: false,
                    company: cn.organizationName,
                    palette: palette
                )
                if !contact.fullName.isEmpty {
                    imported.append(contact)
                }
            }

            if !imported.isEmpty {
                self.contacts = imported.sorted {
                    $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending
                }
                self.hasImportedDeviceContacts = true
            }
        } catch {
            // Keep demo contacts cleanly if denied or unavailable
        }
    }

    // MARK: - Demo Seed Data

    private func seedDemoData() {
        let sarah = MockContact(
            firstName: "Sarah",
            lastName: "Jenkins",
            phoneNumber: "+14085550192",
            label: "mobile",
            isFavorite: true,
            favoriteMethod: "mobile",
            company: "Cupertino Design",
            palette: PosterPalette(topHex: "2C4E78", bottomHex: "101B2D", accentHex: "64B5F6")
        )
        let mom = MockContact(
            firstName: "Mom",
            lastName: "",
            phoneNumber: "+14155550148",
            label: "iPhone",
            isFavorite: true,
            favoriteMethod: "FaceTime",
            palette: PosterPalette(topHex: "6F3D5C", bottomHex: "251220", accentHex: "EC8FD0")
        )
        let alex = MockContact(
            firstName: "Alex",
            lastName: "Rivera",
            phoneNumber: "+16505550174",
            label: "mobile",
            isFavorite: true,
            favoriteMethod: "mobile",
            company: "Studio North",
            palette: PosterPalette(topHex: "235B52", bottomHex: "0C231F", accentHex: "4DD0B8")
        )
        let marcus = MockContact(
            firstName: "Marcus",
            lastName: "Chen",
            phoneNumber: "+12125550133",
            label: "work",
            isFavorite: true,
            favoriteMethod: "mobile",
            company: "Silicon Labs",
            palette: PosterPalette(topHex: "5D4E2B", bottomHex: "211B0D", accentHex: "F2C14E")
        )
        let elena = MockContact(
            firstName: "Elena",
            lastName: "Vance",
            phoneNumber: "+13105550165",
            label: "iPhone",
            isFavorite: false,
            palette: PosterPalette(topHex: "423A75", bottomHex: "17142B", accentHex: "9580FF")
        )
        let david = MockContact(
            firstName: "David",
            lastName: "Kim",
            phoneNumber: "+12065550119",
            label: "mobile",
            isFavorite: false,
            palette: PosterPalette(topHex: "2C5364", bottomHex: "0F2027", accentHex: "63C5DA")
        )
        let appleSupport = MockContact(
            firstName: "Apple",
            lastName: "Support",
            phoneNumber: "+18002752273",
            label: "main",
            isFavorite: false,
            company: "Apple Inc.",
            palette: PosterPalette(topHex: "373B44", bottomHex: "16181D", accentHex: "8E9AAF")
        )

        self.contacts = [appleSupport, marcus, david, sarah, mom, alex, elena]
            .sorted { $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending }

        let now = Date()
        self.callRecords = [
            CallRecord(
                displayName: sarah.fullName,
                number: sarah.phoneNumber,
                label: "mobile",
                direction: .incoming,
                timestamp: now.addingTimeInterval(-900),
                durationSeconds: 312,
                contactID: sarah.id
            ),
            CallRecord(
                displayName: mom.fullName,
                number: mom.phoneNumber,
                label: "FaceTime Audio",
                direction: .missed,
                timestamp: now.addingTimeInterval(-4200),
                durationSeconds: nil,
                contactID: mom.id
            ),
            CallRecord(
                displayName: alex.fullName,
                number: alex.phoneNumber,
                label: "mobile",
                direction: .outgoing,
                timestamp: now.addingTimeInterval(-14_400),
                durationSeconds: 94,
                contactID: alex.id
            ),
            CallRecord(
                displayName: "+1 (888) 555-0199",
                number: "+18885550199",
                label: "San Jose, CA",
                direction: .missed,
                timestamp: now.addingTimeInterval(-48_000),
                durationSeconds: nil,
                isUnknownCaller: true,
                contactID: nil
            ),
            CallRecord(
                displayName: marcus.fullName,
                number: marcus.phoneNumber,
                label: "work",
                direction: .incoming,
                timestamp: now.addingTimeInterval(-92_000),
                durationSeconds: 540,
                contactID: marcus.id
            )
        ]

        self.voicemails = [
            VoicemailItem(
                callerName: mom.fullName,
                number: mom.phoneNumber,
                location: "San Francisco, CA",
                timestamp: now.addingTimeInterval(-4150),
                durationSeconds: 18,
                transcript: "Hey, just calling to check if you're free for dinner around seven tonight. Call me back when you get a chance!",
                isUnread: true,
                contactID: mom.id
            ),
            VoicemailItem(
                callerName: "+1 (888) 555-0199",
                number: "+18885550199",
                location: "San Jose, CA",
                timestamp: now.addingTimeInterval(-47_900),
                durationSeconds: 26,
                transcript: "Hi there, this is an automated reminder regarding your scheduled delivery window tomorrow between 10 AM and 12 PM.",
                isUnread: false,
                contactID: nil
            )
        ]
    }
}
