
import SwiftUI
import FirebaseCore
import FirebaseAuth
import FirebaseAppCheck

@main
struct ClinicBookingApp: App {

    @State private var store = AppointmentStore()
    @State private var auth: AuthViewModel

    init() {

        #if DEBUG
        let providerFactory = AppCheckDebugProviderFactory()
        AppCheck.setAppCheckProviderFactory(providerFactory)
        #endif

        FirebaseApp.configure()

        _auth = State(initialValue: AuthViewModel())
    }

    var body: some Scene {

        WindowGroup {

            RootView()
                .environment(store)
                .environment(auth)
        }
    }
}

// MARK: - Điều hướng theo vai trò

struct RootView: View {

    @Environment(AuthViewModel.self) private var auth
    @Environment(AppointmentStore.self) private var store

    var body: some View {

        Group {

            if auth.isRoleLoading {

                ProgressView("Đang kiểm tra tài khoản...")

            } else if auth.user == nil {

                LoginView()

            } else if let role = auth.role {

                switch role {

                case .patient:

                    PatientHomeView()

                case .doctor:

                    DoctorHomeView()

                default:

                    unsupportedRoleView
                }

            } else {

                unassignedRoleView
            }
        }
        .onChange(of: auth.user?.uid, initial: true) { _, _ in
            updateAppointmentListener()
        }
        .onChange(of: auth.role) { _, _ in
            updateAppointmentListener()
        }
        .onChange(of: auth.isRoleLoading) { _, _ in
            updateAppointmentListener()
        }
    }

    // MARK: - Tài khoản không được hỗ trợ trên iOS

    private var unsupportedRoleView: some View {

        VStack(spacing: 20) {

            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.system(size: 64))
                .foregroundStyle(.blue)

            Text("Tài khoản không được hỗ trợ")
                .font(.title2.bold())

            Text(
                "Ứng dụng ClinicBooking chỉ dành cho bệnh nhân và bác sĩ. Quản trị viên vui lòng sử dụng hệ thống quản lý trên Web."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button {

                auth.signOut()

            } label: {

                Text("Đăng xuất")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .foregroundStyle(.white)
                    .background(Color.blue)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
            }
        }
        .padding(24)
        .frame(maxWidth: 400)
    }

    // MARK: - Tài khoản chưa được phân quyền

    private var unassignedRoleView: some View {

        VStack(spacing: 16) {

            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 56))
                .foregroundStyle(.orange)

            Text("Tài khoản chưa được phân quyền")
                .font(.headline)

            Text(
                auth.errorMessage
                ?? "Vui lòng liên hệ quản trị viên."
            )
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button("Đăng xuất") {

                auth.signOut()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
    }

    // MARK: - Theo dõi lịch khám của bệnh nhân

    private func updateAppointmentListener() {

        store.stopListening()

        guard !auth.isRoleLoading,
              auth.role == .patient,
              let uid = auth.user?.uid else {

            return
        }

        store.startListening(patientId: uid)
    }
}
