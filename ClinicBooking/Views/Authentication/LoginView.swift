
import SwiftUI

struct LoginView: View {

    @Environment(AuthViewModel.self) private var auth

    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // Logo phòng khám
                    Image(systemName: "cross.case.fill")
                        .font(.system(size: 65))
                        .foregroundStyle(.blue)
                        .padding(.top, 60)

                    VStack(spacing: 8) {
                        Text("ClinicBooking")
                            .font(.largeTitle.bold())

                        Text("Hệ thống đặt lịch khám")
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 18) {

                        // Email
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Email")
                                .font(.headline)

                            TextField("Nhập email", text: $email)
                                .textContentType(.username)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding()
                                .background(
                                    Color(.secondarySystemBackground),
                                    in: RoundedRectangle(cornerRadius: 12)
                                )
                        }

                        // Mật khẩu
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Mật khẩu")
                                .font(.headline)

                            HStack {
                                Group {
                                    if showPassword {
                                        TextField(
                                            "Nhập mật khẩu",
                                            text: $password
                                        )
                                    } else {
                                        SecureField(
                                            "Nhập mật khẩu",
                                            text: $password
                                        )
                                    }
                                }
                                .textContentType(.password)

                                Button {
                                    showPassword.toggle()
                                } label: {
                                    Image(
                                        systemName: showPassword
                                            ? "eye.slash"
                                            : "eye"
                                    )
                                    .foregroundStyle(.secondary)
                                }
                            }
                            .padding()
                            .background(
                                Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                        }
                    }

                    // Thông báo lỗi
                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Nút đăng nhập
                    Button {
                        Task {
                            await auth.signIn(
                                email: email.trimmingCharacters(
                                    in: .whitespacesAndNewlines
                                ),
                                password: password
                            )
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if auth.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Đăng nhập")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                    .background(
                        Color.blue,
                        in: RoundedRectangle(cornerRadius: 14)
                    )
                    .disabled(
                        auth.isLoading ||
                        email.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty ||
                        password.isEmpty
                    )
                    
                    HStack(spacing: 5) {
                        Text("Bạn chưa có tài khoản?")
                            .foregroundStyle(.secondary)

                        NavigationLink {
                            RegisterView(authViewModel: auth)
                        } label: {
                            Text("Đăng ký ngay")
                                .fontWeight(.semibold)
                                .foregroundStyle(.blue)
                        }
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)


                    Spacer(minLength: 30)
                }
                .padding(24)
            }
        }
    }
}
