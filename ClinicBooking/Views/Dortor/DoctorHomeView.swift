
import SwiftUI

struct DoctorHomeView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var selectedTab = 0
    
    @State private var homeAppointments: [Appointment] = []
    @State private var isLoadingAppointments = false
   
    @State private var approvalError: String?
    @State private var showApprovalError = false
    @State private var showAppointmentApproval = false

    

    private let appointmentService = DoctorAppointmentService()

    private var todayAppointments: [Appointment] {
        homeAppointments.filter {
            Calendar.current.isDateInToday($0.date)
        }
    }

    private var pendingAppointments: [Appointment] {
        todayAppointments
            .filter { $0.status == .pending }
            .sorted {
                if $0.session != $1.session {
                    return $0.session == .morning
                }
                return $0.queueNumber < $1.queueNumber
            }
    }


    private let blue = Color(
        red: 0.04, green: 0.49, blue: 0.96
    )

    private let pageBackground = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 12),
        count: 4
    )

   
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Group {
                    switch selectedTab {
                    case 0:
                        homeContent

                    case 1:
                        DoctorAppointmentsView()

                    case 2:
                        DoctorResultsView()

                    default:
                        DoctorAccountView(
                            onShowAppointments: {
                                selectedTab = 1
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomBar
            }
            .background(pageBackground)
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(blue)
        .sheet(
            isPresented: $showAppointmentApproval,
            onDismiss: {
                Task {
                    await loadHomeAppointments()
                }
            }
        ) {
            NavigationStack {
                DoctorAppointmentApprovalView()
            }
        }
        .task {
            await loadHomeAppointments()
        }
        .alert("Thông báo", isPresented: $showApprovalError) {
            Button("Đóng", role: .cancel) {}
        } message: {
            Text(approvalError ?? "Đã xảy ra lỗi.")
        }
    }


    // MARK: - Home

    
    private var homeContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                header

                VStack(alignment: .leading, spacing: 26) {
                    appointmentBanner
                    servicesSection
                    overviewSection
                    upcomingSection
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 22)
            }
        }
        .refreshable {
            await loadHomeAppointments()
        }
    }


    // MARK: - Header

    private var header: some View {
        VStack(spacing: 22) {
            HStack(spacing: 12) {
                Image(systemName: "cross.case.fill")
                    .font(.system(size: 27))
                    .foregroundStyle(blue)
                    .frame(width: 48, height: 48)
                    .background(.white, in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text("ClinicBooking")
                        .font(.title2.bold())

                    Text("Cổng làm việc dành cho bác sĩ")
                        .font(.caption)
                        .opacity(0.9)
                }
                .foregroundStyle(.white)

                Spacer()

                Image(systemName: "bell.badge")
                    .font(.title3)
                    .foregroundStyle(.white)

                Button {
                    selectedTab = 3
                } label: {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.white)
                }
            }

            HStack(spacing: 12) {
                Image(systemName: "stethoscope")
                    .font(.title2)
                    .foregroundStyle(blue)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Xin chào, Bác sĩ!")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text("Chúc bạn một ngày làm việc hiệu quả")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(16)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 17)
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 28)
        .background {
            LinearGradient(
                colors: [
                    blue,
                    Color(red: 0.05, green: 0.7, blue: 0.97)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    // MARK: - Banner

    private var appointmentBanner: some View {
        Button {
            selectedTab = 1
        } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Quản lý lịch khám\nnhanh chóng")
                        .font(.title2.bold())
                        .foregroundStyle(
                            Color(red: 0.07, green: 0.16, blue: 0.33)
                        )

                    Text("Theo dõi lịch hẹn và chăm sóc bệnh nhân mỗi ngày")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        Text("Xem lịch khám")
                        Image(systemName: "arrow.right")
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(blue, in: Capsule())
                }

                Spacer(minLength: 0)

                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 58, weight: .light))
                    .foregroundStyle(blue.opacity(0.75))
                    .frame(width: 90)
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 190)
            .background {
                LinearGradient(
                    colors: [
                        Color(red: 0.88, green: 0.95, blue: 1),
                        Color(red: 0.75, green: 0.91, blue: 1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Services

    private var servicesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("Dịch vụ quản lý")

            LazyVGrid(columns: columns, spacing: 20) {
                Button {
                    selectedTab = 1
                } label: {
                    serviceTile(
                        "Lịch\nkhám",
                        icon: "calendar",
                        
                       

                        color: .blue
                    )
                }
                Button {
                        showAppointmentApproval = true
                    } label: {
                        serviceTile(
                            "Duyệt\nlịch",
                            icon: "checkmark.seal.fill",
                            color: .green
                        )
                    }
                
                NavigationLink {
                    DoctorLeaveView(
                        doctorName: "Tên bác sĩ"
                    )
                } label: {
                    serviceTile(
                        "Lịch làm việc\n& Nghỉ phép",
                        icon: "calendar.badge.clock",
                        color: .blue,
                        comingSoon: false
                    )
                }



                NavigationLink {
                    DoctorVaccinationManagementView()
                } label: {
                    serviceTile(
                        "Tiêm\nchủng",
                        icon: "syringe.fill",
                        color: .cyan,
                        comingSoon: false
                    )
                }
                .buttonStyle(.plain)
                Button {
                    selectedTab = 2
                } label: {
                    serviceTile(
                        "Kết quả\nkhám",
                        icon: "doc.text.fill",
                        color: .indigo
                    )
                }

                serviceTile(
                    "Bệnh\nnhân",
                    icon: "person.2.fill",
                    color: .blue,
                    comingSoon: true
                )

                serviceTile(
                    "Lịch làm\nviệc",
                    icon: "calendar.badge.clock",
                    color: .purple,
                    comingSoon: true
                )

                serviceTile(
                    "Đánh\ngiá",
                    icon: "star.fill",
                    color: .orange,
                    comingSoon: true
                )

                serviceTile(
                    "Thông\nbáo",
                    icon: "bell.fill",
                    color: .teal,
                    comingSoon: true
                )

                Button {
                    selectedTab = 3
                } label: {
                    serviceTile(
                        "Tài\nkhoản",
                        icon: "person.crop.circle.fill",
                        color: .blue
                    )
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func serviceTile(
        _ title: String,
        icon: String,
        color: Color,
        comingSoon: Bool = false
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 29))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(height: 70)
                .background(
                    color.opacity(0.09),
                    in: RoundedRectangle(cornerRadius: 18)
                )

            Text(title)
                .font(.system(size: 11, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .lineLimit(2)
                .frame(height: 34)

            if comingSoon {
                Text("Sắp ra mắt")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .opacity(comingSoon ? 0.65 : 1)
    }

    // MARK: - Overview

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Tổng quan công việc")

            HStack(spacing: 10) {
                summaryCard(
                    "Lịch hôm nay",
                    count: todayAppointments.count,
                    icon: "calendar",
                    color: .blue
                )

                summaryCard(
                    "Chờ duyệt",
                    count: pendingAppointments.count,
                    icon: "clock.fill",
                    color: .orange
                )

                summaryCard(
                    "Đã duyệt",
                    count: todayAppointments.filter {
                        $0.status == .confirmed
                    }.count,
                    icon: "checkmark.circle.fill",
                    color: .green
                )
            }

            Text("Số liệu sẽ hiển thị sau khi kết nối thống kê lịch khám.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func summaryCard(
        _ title: String,
        count: Int,
        icon: String,
        color: Color
    ) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)

            Text("\(count)")
                .font(.title2.bold())

            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Upcoming Appointments

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionTitle("Lịch khám sắp tới")

                Spacer()

                Button("Xem tất cả") {
                    selectedTab = 1
                }
                .font(.subheadline)
            }

            Button {
                selectedTab = 1
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 30))
                        .foregroundStyle(blue)
                        .frame(width: 58, height: 58)
                        .background(
                            blue.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 14)
                        )

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Danh sách bệnh nhân")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("Xem lịch hẹn theo ngày và buổi khám")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .foregroundStyle(blue)
                }
                .padding(16)
                .background(
                    .white,
                    in: RoundedRectangle(cornerRadius: 18)
                )
            }
            .buttonStyle(.plain)
        }
    }

    
    private func placeholder(
        _ title: String,
        icon: String,
        description: String
    ) -> some View {
        ContentUnavailableView(
            title,
            systemImage: icon,
            description: Text(description)
        )
    }

    // MARK: - Bottom Navigation

    private var bottomBar: some View {
        HStack {
            tabButton(
                title: "Trang chủ",
                icon: "house.fill",
                index: 0
            )

            tabButton(
                title: "Lịch khám",
                icon: "calendar",
                index: 1
            )

            tabButton(
                title: "Kết quả",
                icon: "doc.text",
                index: 2
            )

            tabButton(
                title: "Tài khoản",
                icon: "person.crop.circle",
                index: 3
            )
        }
        .padding(.top, 12)
        .padding(.bottom, 7)
        .background {
            Color(.systemBackground)
                .ignoresSafeArea(edges: .bottom)
                .shadow(
                    color: .black.opacity(0.06),
                    radius: 8,
                    y: -3
                )
        }
    }

    private func tabButton(
        title: String,
        icon: String,
        index: Int
    ) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 21))

                Text(title)
                    .font(.system(size: 11))
            }
            .foregroundStyle(
                selectedTab == index ? blue : .gray
            )
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Shared UI

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 19, weight: .bold))
            .foregroundStyle(
                Color(red: 0.07, green: 0.15, blue: 0.29)
            )
    }
    
    

    @MainActor
    private func loadHomeAppointments() async {
        isLoadingAppointments = true
        defer { isLoadingAppointments = false }

        do {
            homeAppointments = try await appointmentService.fetchAppointments()
        } catch {
            approvalError = error.localizedDescription
            showApprovalError = true
        }
    }

  

}
