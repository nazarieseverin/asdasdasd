import SwiftUI

struct AddContactSheet: View {
    @Bindable var store: PhoneStore
    let initialNumber: String
    @Environment(\.dismiss) private var dismiss

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phoneNumber: String
    @State private var label = "mobile"
    @State private var isFavorite = false

    private let labels = ["mobile", "iPhone", "home", "work", "main"]

    init(store: PhoneStore, initialNumber: String) {
        self.store = store
        self.initialNumber = initialNumber
        _phoneNumber = State(initialValue: initialNumber)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        ContactAvatarView(
                            initials: previewInitials,
                            palette: PosterPalette(topHex: "5C6470", bottomHex: "2F343B", accentHex: "9AA3B0"),
                            size: 86
                        )
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section {
                    TextField("First name", text: $firstName)
                    TextField("Last name", text: $lastName)
                }

                Section {
                    Picker("Label", selection: $label) {
                        ForEach(labels, id: \.self) { item in
                            Text(item).tag(item)
                        }
                    }
                    TextField("Phone", text: $phoneNumber)
                        .keyboardType(.phonePad)
                }

                Section {
                    Toggle("Add to Favorites", isOn: $isFavorite)
                }
            }
            .navigationTitle("New Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        store.addContact(
                            firstName: firstName.isEmpty ? PhoneFormatter.formatDisplay(phoneNumber) : firstName,
                            lastName: lastName,
                            phone: phoneNumber,
                            label: label,
                            favorite: isFavorite
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(phoneNumber.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var previewInitials: String {
        let f = firstName.first.map(String.init) ?? ""
        let l = lastName.first.map(String.init) ?? ""
        let combined = (f + l).uppercased()
        return combined.isEmpty ? "#" : combined
    }
}
