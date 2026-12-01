
import SwiftUI
import FirebaseAuth

struct DoctorAccountView: View {
    @Environment(AuthViewModel.self) private var auth

    let onShowAppointments: () -> Void

    @State private var profile: AppUser?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showLogout = false

    private let service = UserService()

    private let blue = Color(
        red: 0.04, green: 0.49, blue: 0.96
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                Text("Tài khoản bác sĩ")
                    .font(.title2.bold())
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )

                profileCard

                if isLoading {
                    ProgressView("Đang tải hồ sơ...")
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)

                    Button("Thử lại") {
                        Task { await loadProfile() }
                    }
                }

                personalInformationSection

                professionalSection

                logoutButton

                Text("ClinicBooking • Phiên bản 1.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(18)
        }
        .background(background)
        .task(id: auth.user?.uid) {
            await loadProfile()
        }
        .confirmationDialog(
            "Bạn muốn đăng xuất?",
            isPresented: $showLogout,
            titleVisibility: .visible
        ) {
            Button("Đăng xuất", role: .destructive) {
                auth.signOut()
            }

            Button("Hủy", role: .cancel) {}
        } message: {
            Text(
                "Bạn sẽ cần đăng nhập lại để sử dụng tài khoản."
            )
        }
    }

    // MARK: - Thông tin bác sĩ

    private var profileCard: some View {
        HStack(spacing: 15) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 62))
                .foregroundStyle(blue)

            VStack(alignment: .leading, spacing: 6) {
                Text(displayName)
                    .font(.headline)

                Text(
                    profile?.email
                    ?? auth.user?.email
                    ?? ""
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

                Label(
                    "Tài khoản bác sĩ",
                    systemImage: "checkmark.seal.fill"
                )
                .font(.caption.bold())
                .foregroundStyle(blue)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    blue.opacity(0.1),
                    in: Capsule()
                )
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private var displayName: String {
        guard let name = profile?.name,
              !name.isEmpty else {
            return "Bác sĩ"
        }

        return name
    }

    // MARK: - Thông tin cá nhân

    private var personalInformationSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            sectionHeading("THÔNG TIN CÁ NHÂN")

            NavigationLink {
                ProfileDetailView(
                    profile: profile,
                    email: auth.user?.email ?? ""
                )
            } label: {
                menuRow(
                    "Thông tin cá nhân",
                    subtitle: "Xem hồ sơ của bạn",
                    icon: "person.text.rectangle"
                )
            }

            NavigationLink {
                EditProfileView {
                    Task { await loadProfile() }
                }
            } label: {
                menuRow(
                    "Chỉnh sửa hồ sơ",
                    subtitle: "Cập nhật thông tin liên hệ",
                    icon: "square.and.pencil"
                )
            }

            NavigationLink {
                ChangePasswordView()
            } label: {
                menuRow(
                    "Đổi mật khẩu",
                    subtitle: "Bảo mật tài khoản",
                    icon: "lock.shield"
                )
            }
        }
        .padding(15)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Hoạt động chuyên môn

    private var professionalSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            sectionHeading("HOẠT ĐỘNG CHUYÊN MÔN")

            NavigationLink {
                DoctorProfessionalProfileView()
            } label: {
                menuRow(
                    "Hồ sơ chuyên môn",
                    subtitle: "Chuyên khoa, bằng cấp, kinh nghiệm",
                    icon: "stethoscope"
                )
            }

            Button {
                onShowAppointments()
            } label: {
                menuRow(
                    "Lịch khám của tôi",
                    subtitle: "Xem và quản lý lịch khám",
                    icon: "calendar.badge.clock"
                )
            }

            HStack(spacing: 12) {
                menuRow(
                    "Đánh giá từ bệnh nhân",
                    subtitle: "Sẽ phát triển ở bước tiếp theo",
                    icon: "star.bubble"
                )
            }
            .opacity(0.55)
        }
        .padding(15)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Đăng xuất

    private var logoutButton: some View {
        Button(role: .destructive) {
            showLogout = true
        } label: {
            Label(
                "Đăng xuất",
                systemImage:
                    "rectangle.portrait.and.arrow.right"
            )
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 16)
            )
        }
    }

    // MARK: - Components

    private func sectionHeading(
        _ title: String
    ) -> some View {
        Text(title)
            .font(.caption.bold())
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.bottom, 6)
    }

    private func menuRow(
        _ title: String,
        subtitle: String,
        icon: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(blue)
                .frame(width: 42, height: 42)
                .background(
                    blue.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 12)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.gray)
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }

    // MARK: - Firebase

    @MainActor
    private func loadProfile() async {
        guard let uid = auth.user?.uid else {
            profile = nil
            return
        }

        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            let loaded = try await service.getUser(
                uid: uid
            )

            guard auth.user?.uid == uid else {
                return
            }

            profile = loaded
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
