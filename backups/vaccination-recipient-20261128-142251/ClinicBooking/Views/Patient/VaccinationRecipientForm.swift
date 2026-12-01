
import SwiftUI
import FirebaseFirestore

struct VaccinationRecipientForm: View {

    @Binding var relationship: VaccinationRelationship
    @Binding var fullName: String
    @Binding var dateOfBirth: Date
    @Binding var gender: String
    @Binding var phoneNumber: String
    @Binding var healthNote: String
    @Binding var birthdayConfirmed: Bool
    @Binding var authorized: Bool

    var body: some View {

        Section("Người được tiêm") {

            Picker("Đăng ký cho", selection: $relationship) {

                ForEach(VaccinationRelationship.allCases) { item in

                    Text(item.title)
                        .tag(item)
                }
            }

            TextField(
                "Họ và tên người được tiêm",
                text: $fullName
            )

            DatePicker(
                "Ngày sinh",
                selection: $dateOfBirth,
                in: ...Date(),
                displayedComponents: .date
            )
            .environment(
                \.timeZone,
                TimeZone(identifier: "Asia/Ho_Chi_Minh")!
            )

            Toggle(
                "Xác nhận ngày sinh chính xác",
                isOn: $birthdayConfirmed
            )

            Picker("Giới tính", selection: $gender) {

                Text("Chọn giới tính").tag("")
                Text("Nam").tag("male")
                Text("Nữ").tag("female")
                Text("Khác").tag("other")
            }

            TextField(
                "Số điện thoại liên hệ",
                text: $phoneNumber
            )
            .keyboardType(.phonePad)

            if relationship != .myself {

                Toggle(
                    "Tôi có quyền đăng ký cho người này",
                    isOn: $authorized
                )
            }
        }

        Section("Ghi chú sức khỏe") {

            TextField(
                "Dị ứng, tiền sử tiêm chủng (nếu có)",
                text: $healthNote,
                axis: .vertical
            )
            .lineLimit(3...5)
        }
        .onChange(of: dateOfBirth) { _, _ in
            birthdayConfirmed = false
        }
        .onChange(of: relationship) { _, _ in
            authorized = false
            birthdayConfirmed = false
        }
    }
}
extension VaccinationRecipient {

    var isValid: Bool {

        let name = fullName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let phone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return !id.isEmpty &&
            name.count >= 2 &&
            name.count <= 150 &&
            dateOfBirth <= Date() &&
            ["male", "female", "other"].contains(gender) &&
            phone.count >= 8 &&
            phone.count <= 20 &&
            healthNote.count <= 1000
    }
}
extension VaccinationRecipient {

    var firestoreData: [String: Any] {

        [
            "id": id,
            "fullName": fullName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            "dateOfBirth": Timestamp(date: dateOfBirth),
            "gender": gender,
            "relationship": relationship.rawValue,
            "phoneNumber": phoneNumber,
            "healthNote": healthNote
        ]
    }
}
