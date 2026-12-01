
import SwiftUI
import FirebaseAuth

struct EditProfileView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss

    let onSaved: () -> Void

    @State private var name = ""
    @State private var phoneNumber = ""
    @State private var dateOfBirth = Date()
    @State private var hasDateOfBirth = false
    @State private var gender = ""
    @State private var address = ""

    @State private var isLoading = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let service = UserService()

    var body: some View {
        Form {
            Section("Thông tin cơ bản") {
                TextField("Họ và tên", text: $name)
                    .textContentType(.name)

                TextField("Số điện thoại", text: $phoneNumber)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)

                Toggle("Cập nhật ngày sinh", isOn: $hasDateOfBirth)

                if hasDateOfBirth {
                    DatePicker(
                        "Ngày sinh",
                        selection: $dateOfBirth,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                }

                Picker("Giới tính", selection: $gender) {
                    Text("Chưa chọn").tag("")
                    Text("Nam").tag("male")
                    Text("Nữ").tag("female")
                    Text("Khác").tag("other")
                }
            }

            Section("Địa chỉ liên hệ") {
                TextField("Địa chỉ", text: $address, axis: .vertical)
                    .lineLimit(2...4)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task { await saveProfile() }
                } label: {
                    HStack {
                        Spacer()
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Lưu thay đổi")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(isSaving || isLoading)
            }
        }
        .navigationTitle("Chỉnh sửa hồ sơ")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadProfile()
        }
        .overlay {
            if isLoading {
                ProgressView("Đang tải...")
            }
        }
    }

    @MainActor
    private func loadProfile() async {
        guard let uid = auth.user?.uid else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let user = try await service.getUser(uid: uid)
            guard auth.user?.uid == uid else { return }

            name = user.name
            phoneNumber = user.phoneNumber
            gender = user.gender
            address = user.address

            if let birthday = user.dateOfBirth {
                dateOfBirth = birthday
                hasDateOfBirth = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func saveProfile() async {
        guard let uid = auth.user?.uid else {
            errorMessage = "Phiên đăng nhập đã hết hạn."
            return
        }

        let cleanName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let cleanPhone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanName.isEmpty else {
            errorMessage = "Vui lòng nhập họ và tên."
            return
        }

        if !cleanPhone.isEmpty &&
            cleanPhone.range(
                of: #"^0[0-9]{9}$"#,
                options: .regularExpression
            ) == nil {
            errorMessage = "Số điện thoại không hợp lệ."
            return
        }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await service.updateProfile(
                uid: uid,
                name: cleanName,
                phoneNumber: cleanPhone,
                dateOfBirth: hasDateOfBirth ? dateOfBirth : nil,
                gender: gender,
                address: address.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
            )

            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
//
//  EditProfileView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/20/26.
//

