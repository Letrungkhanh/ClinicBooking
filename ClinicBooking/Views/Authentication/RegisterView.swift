//
//  RegisterView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/20/26.
//


import SwiftUI

struct RegisterView: View {

    let authViewModel: AuthViewModel

    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var email = ""
    @State private var phoneNumber = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    @State private var showPassword = false
    @State private var showConfirmPassword = false
    @State private var localError: String?

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                VStack(spacing: 10) {
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(blue)

                    Text("Tạo tài khoản")
                        .font(.largeTitle.bold())

                    Text("Đăng ký tài khoản bệnh nhân")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)

                field("Họ và tên", icon: "person") {
                    TextField("Nhập họ và tên", text: $name)
                        .textContentType(.name)
                }

                field("Email", icon: "envelope") {
                    TextField("example@gmail.com", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                field("Số điện thoại", icon: "phone") {
                    TextField("Nhập số điện thoại", text: $phoneNumber)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                }

                field("Mật khẩu", icon: "lock") {
                    HStack {
                        Group {
                            if showPassword {
                                TextField("Ít nhất 8 ký tự", text: $password)
                            } else {
                                SecureField("Ít nhất 8 ký tự", text: $password)
                            }
                        }
                        .textContentType(.newPassword)

                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName:
                                showPassword ? "eye.slash" : "eye"
                            )
                        }
                        .accessibilityLabel(
                            showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu"
                        )
                    }
                }

                field("Xác nhận mật khẩu", icon: "lock.shield") {
                    HStack {
                        Group {
                            if showConfirmPassword {
                                TextField("Nhập lại mật khẩu", text: $confirmPassword)
                            } else {
                                SecureField("Nhập lại mật khẩu", text: $confirmPassword)
                            }
                        }
                        .textContentType(.newPassword)

                        Button {
                            showConfirmPassword.toggle()
                        } label: {
                            Image(systemName:
                                showConfirmPassword ? "eye.slash" : "eye"
                            )
                        }
                        .accessibilityLabel(
                            showConfirmPassword
                                ? "Ẩn mật khẩu xác nhận"
                                : "Hiện mật khẩu xác nhận"
                        )
                    }
                }

                if let message = localError ?? authViewModel.errorMessage {
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }

                Button {
                    Task {
                        await register()
                    }
                } label: {
                    HStack {
                        Spacer()

                        if authViewModel.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Đăng ký tài khoản")
                                .font(.headline)
                        }

                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(17)
                    .background(
                        blue,
                        in: RoundedRectangle(cornerRadius: 15)
                    )
                }
                .disabled(authViewModel.isLoading)

                HStack(spacing: 4) {
                    Text("Đã có tài khoản?")

                    Button("Đăng nhập") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(blue)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity)
            }
            .padding(22)
        }
        .background(
            Color(red: 0.96, green: 0.98, blue: 1)
        )
        .navigationTitle("Đăng ký")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            authViewModel.errorMessage = nil
        }
    }

    private func field<Content: View>(
        _ title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.bold())

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(blue)
                    .frame(width: 20)

                content()
            }
            .padding(15)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
    }

    @MainActor
    private func register() async {
        guard !authViewModel.isLoading else { return }

        localError = nil
        authViewModel.errorMessage = nil

        guard password == confirmPassword else {
            localError = "Mật khẩu xác nhận không khớp."
            return
        }

        let success = await authViewModel.signUp(
            name: name,
            email: email,
            password: password,
            phoneNumber: phoneNumber
        )

        if success {
            dismiss()
        }
    }
}
