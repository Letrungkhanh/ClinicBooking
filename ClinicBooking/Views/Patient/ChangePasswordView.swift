
import SwiftUI
import FirebaseAuth

struct ChangePasswordView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var showSuccess = false

    var body: some View {
        Form {
            Section("Bảo mật tài khoản") {
                SecureField(
                    "Mật khẩu hiện tại",
                    text: $currentPassword
                )

                SecureField(
                    "Mật khẩu mới",
                    text: $newPassword
                )

                SecureField(
                    "Xác nhận mật khẩu mới",
                    text: $confirmPassword
                )
            }

            Section {
                Text("Mật khẩu mới cần có ít nhất 8 ký tự.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task { await changePassword() }
                } label: {
                    HStack {
                        Spacer()

                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Cập nhật mật khẩu")
                                .fontWeight(.semibold)
                        }

                        Spacer()
                    }
                }
                .disabled(isSaving)
            }
        }
        .navigationTitle("Đổi mật khẩu")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Đổi mật khẩu thành công", isPresented: $showSuccess) {
            Button("Hoàn tất") {
                dismiss()
            }
        } message: {
            Text("Mật khẩu tài khoản đã được cập nhật.")
        }
    }

    @MainActor
    private func changePassword() async {
        errorMessage = nil

        guard !currentPassword.isEmpty else {
            errorMessage = "Vui lòng nhập mật khẩu hiện tại."
            return
        }

        guard newPassword.count >= 8 else {
            errorMessage = "Mật khẩu mới phải có ít nhất 8 ký tự."
            return
        }

        guard newPassword == confirmPassword else {
            errorMessage = "Mật khẩu xác nhận không khớp."
            return
        }

        guard let user = Auth.auth().currentUser,
              let email = user.email else {
            errorMessage = "Không tìm thấy tài khoản đăng nhập."
            return
        }

        isSaving = true
        defer { isSaving = false }

        do {
            let credential = EmailAuthProvider.credential(
                withEmail: email,
                password: currentPassword
            )

            try await user.reauthenticate(with: credential)
            try await user.updatePassword(to: newPassword)

            showSuccess = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
//
//  ChangePasswordView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/20/26.
//

