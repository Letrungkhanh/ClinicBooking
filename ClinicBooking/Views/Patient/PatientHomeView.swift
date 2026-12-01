
import SwiftUI
import FirebaseAuth

struct PatientHomeView: View {

    @Environment(AuthViewModel.self) private var auth

    @State private var searchText = ""
    @State private var selectedTab = 0
    @State private var showClinicAI = false
    @State private var navigationResetID = UUID()
    @State private var patientNavigation = PatientNavigation()
    @State private var clinics: [Clinic] = []
    @State private var isLoadingClinics = false
    @State private var clinicError: String?
    @State private var vaccinationViewModel = VaccinationViewModel()
    private let blue = Color(
        red: 0.04, green: 0.49, blue: 0.96
    )

    private let pageBackground = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    private var filteredClinics: [Clinic] {
        guard !searchText.isEmpty else { return clinics }

        return clinics.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.address.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Group {
                    switch selectedTab {
                    case 0:
                        homeContent
                    case 1:
                        MyAppointmentsView()
                    //case 2:
                        //PatientNotificationsView()
                    default:
                        PatientAccountView(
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
        .id(navigationResetID)
        .environment(patientNavigation)
        .onChange(of: patientNavigation.requestedTab) { _, newTab in
            guard let newTab else { return }

            returnToTab(newTab)

            patientNavigation.requestedTab = nil
        }
        .tint(blue)
        .task {
            await loadClinics()
        }
    }

    // MARK: - Main Home

    // MARK: - Main Home

    private var homeContent: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 0) {

                header

                VStack(spacing: 28) {

                    bookingBanner

                    servicesSection

                    clinicsSection

                    specialtiesSection

                    doctorsSection

                    healthSection
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 22)
            }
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

                    Text("Chăm sóc sức khỏe dễ dàng hơn")
                        .font(.caption)
                        .opacity(0.9)
                }
                .foregroundStyle(.white)

                Spacer()

                Image(systemName: "bell.badge")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .accessibilityLabel("Thông báo")

                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.white)
                    .onTapGesture {
                        selectedTab = 3
                    }
                    .accessibilityLabel("Tài khoản")
            }

            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.gray)

                TextField(
                    "Tìm phòng khám, cơ sở y tế...",
                    text: $searchText
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(.primary)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.gray)
                    }
                }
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

    // MARK: - Booking Banner

    private var bookingBanner: some View {
        NavigationLink {
            ClinicListView()
        } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Đặt lịch khám\nnhanh chóng")
                        .font(.title2.bold())
                        .foregroundStyle(
                            Color(red: 0.07, green: 0.16, blue: 0.33)
                        )

                    Text("Chủ động chăm sóc sức khỏe cho bạn và gia đình")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        Text("Đặt lịch ngay")
                        Image(systemName: "arrow.right")
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(blue, in: Capsule())
                }

                Spacer(minLength: 0)

                Image(systemName: "stethoscope")
                    .font(.system(size: 67, weight: .light))
                    .foregroundStyle(blue.opacity(0.75))
                    .frame(width: 100)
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

    // MARK: - Clinic AI

    private var clinicAIButton: some View {
        Button {
            showClinicAI = true
        } label: {
            HStack(spacing: 15) {

                Image(systemName: "sparkles")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
                    .frame(width: 55, height: 55)
                    .background(
                        .white.opacity(0.2),
                        in: RoundedRectangle(cornerRadius: 16)
                    )

                VStack(alignment: .leading, spacing: 6) {
                    Text("Clinic AI")
                        .font(.headline)
                        .foregroundStyle(.white)

                    Text("Trợ lý ảo hỗ trợ thông tin phòng khám")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 25))
                    .foregroundStyle(.white)
            }
            .padding(16)
            .background {
                LinearGradient(
                    colors: [
                        Color(red: 0.25, green: 0.42, blue: 0.95),
                        Color(red: 0.48, green: 0.30, blue: 0.90)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .navigationDestination(isPresented: $showClinicAI) {
            ClinicAIChatView()
        }
    }
 

    // MARK: - Services

    private var servicesSection: some View {

        VStack(alignment: .leading, spacing: 18) {

            sectionTitle("Dịch vụ y tế")

            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: 12),
                    count: 4
                ),
                alignment: .center,
                spacing: 20
            ) {

                // 1. Đặt khám tại cơ sở

                NavigationLink {
                    ClinicListView()
                } label: {
                    serviceTile(
                        "Đặt khám\ntại cơ sở",
                        icon: "building.2.crop.circle.fill",
                        color: .blue
                    )
                }

                // 2. Đặt khám bác sĩ

                NavigationLink {
                    DoctorListView()
                } label: {
                    serviceTile(
                        "Đặt khám\nbác sĩ",
                        icon: "stethoscope",
                        color: .blue
                    )
                }

                // 3. Đặt lịch tiêm chủng

                NavigationLink {
                    VaccinationView()
                } label: {
                    serviceTile(
                        "Đặt lịch\ntiêm chủng",
                        icon: "syringe.fill",
                        color: .cyan
                    )
                }

                // 4. Hỏi đáp Clinic AI

                NavigationLink {
                    ClinicAIChatView()
                } label: {
                    serviceTile(
                        "Hỏi đáp\nClinic AI",
                        icon: "sparkles",
                        color: .purple
                    )
                }

                // 5. Lịch khám của tôi

                Button {
                    selectedTab = 1
                } label: {
                    serviceTile(
                        "Lịch khám\ncủa tôi",
                        icon: "calendar.badge.checkmark",
                        color: .blue
                    )
                }

                // 6. Lịch tiêm của tôi

                NavigationLink{
                    MyVaccinationBookingsView(
                        viewModel:vaccinationViewModel
                    )
                }label: {
                    serviceTile("Lịch tiêm\ncủa tôi", icon: "calendar.badge.clock", color: .cyan)
                }
                

                // 7. Kết quả khám bệnh

                NavigationLink {
                    MyMedicalRecordsView()
                } label: {
                    serviceTile(
                        "Kết quả\nkhám bệnh",
                        icon: "doc.text.fill",
                        color: .indigo
                    )
                }

                // 8. Hồ sơ sức khỏe

                NavigationLink{
                    MyReviewsView()
                }label: {
                    serviceTile("Đánh giá", icon: "star.fill", color: .orange)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func serviceTile(
        _ title: String,
        icon: String,
        color: Color
    ) -> some View {

        VStack(spacing: 9) {

            Image(systemName: icon)
                .font(.system(size: 29, weight: .medium))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(height: 70)
                .background(
                    color.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 18)
                )

            Text(title)
                .font(.system(size: 11, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(
                    Color(red: 0.07, green: 0.15, blue: 0.29)
                )
                .lineLimit(2)
                .frame(height: 34)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .contentShape(Rectangle())
    }

    // MARK: - Appointment Banner

    private var appointmentBanner: some View {
        Button {
            selectedTab = 1
        } label: {
            HStack(spacing: 15) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 38))
                    .foregroundStyle(blue)
                    .frame(width: 54)

                VStack(alignment: .leading, spacing: 7) {
                    Text("Quản lý lịch khám dễ dàng")
                        .font(.headline)
                        .foregroundStyle(.blue)

                    Text("Theo dõi lịch hẹn và cập nhật trạng thái khám.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .foregroundStyle(blue)
            }
            .padding(18)
            .background(
                Color.blue.opacity(0.07),
                in: RoundedRectangle(cornerRadius: 20)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Clinics

    private var clinicsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                sectionTitle("Cơ sở khám đề xuất")

                Spacer()

                NavigationLink("Xem tất cả") {
                    ClinicListView()
                }
                .font(.subheadline)
            }

            Text("Các cơ sở đang có trên ClinicBooking")
                .font(.caption)
                .foregroundStyle(.secondary)

            if isLoadingClinics {
                ProgressView("Đang tải cơ sở khám...")
                    .frame(maxWidth: .infinity)
                    .padding(25)

            } else if let clinicError {
                Text(clinicError)
                    .font(.subheadline)
                    .foregroundStyle(.red)

            } else if filteredClinics.isEmpty {
                ContentUnavailableView(
                    "Chưa tìm thấy cơ sở khám",
                    systemImage: "cross.case",
                    description: Text(
                        "Hãy thử từ khóa khác hoặc thêm dữ liệu cơ sở vào Firestore."
                    )
                )

            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(filteredClinics) { clinic in
                            clinicCard(clinic)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func clinicCard(_ clinic: Clinic) -> some View {
        NavigationLink {
            ClinicDetailView(clinic: clinic)
        } label: {
            VStack(alignment: .leading, spacing: 0) {

                // Ảnh phòng khám từ Assets hoặc URL
                ClinicImageView(
                    imageURL: clinic.imageURL,
                    height: 145
                )
                .frame(width: 245)
                .clipped()

                VStack(alignment: .leading, spacing: 10) {

                    Text(clinic.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )

                    Label {
                        Text(clinic.address)
                            .lineLimit(2)
                    } icon: {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundStyle(blue)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    if !clinic.description.isEmpty {
                        Text(clinic.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }

                    HStack(spacing: 5) {
                        Text("Xem chi tiết")
                            .font(.caption.bold())

                        Image(systemName: "arrow.right")
                            .font(.caption)
                    }
                    .foregroundStyle(blue)
                }
                .padding(13)
            }
            .frame(width: 245, alignment: .topLeading)
            .background(
                Color(.systemBackground),
                in: RoundedRectangle(cornerRadius: 19)
            )
            .clipShape(RoundedRectangle(cornerRadius: 19))
            .shadow(
                color: .black.opacity(0.07),
                radius: 8,
                y: 3
            )
        }
        .buttonStyle(.plain)
    }


    // MARK: - Specialties

    private var specialtiesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Chuyên khoa phổ biến")

            HStack(alignment: .top, spacing: 12) {
                specialtyItem(
                    "Nội tổng quát",
                    icon: "heart.text.square",
                    color: .blue
                )

                specialtyItem(
                    "Nhi khoa",
                    icon: "figure.child",
                    color: .cyan
                )

                specialtyItem(
                    "Tai mũi họng",
                    icon: "ear",
                    color: .blue
                )

                specialtyItem(
                    "Da liễu",
                    icon: "hand.raised",
                    color: .orange
                )
            }

            Text("Danh mục minh họa. Danh sách chuyên khoa sẽ được lấy từ Firestore.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func specialtyItem(
        _ name: String,
        icon: String,
        color: Color
    ) -> some View {
        VStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 26))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(height: 65)
                .background(
                    color.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 17)
                )

            Text(name)
                .font(.system(size: 11))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    // MARK: - Doctors

    private var doctorsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionTitle("Tìm bác sĩ")

                Spacer()

                NavigationLink("Xem tất cả") {
                    DoctorListView()
                }
                .font(.subheadline)
            }

            NavigationLink {
                DoctorListView()
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "person.crop.rectangle.stack")
                        .font(.system(size: 32))
                        .foregroundStyle(blue)
                        .frame(width: 58, height: 58)
                        .background(
                            Color.blue.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 14)
                        )

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Khám theo bác sĩ")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("Tìm bác sĩ và lựa chọn lịch khám phù hợp")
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

    // MARK: - Health Articles

    private var healthSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Bài viết sức khỏe")

            HStack(spacing: 12) {
                Image(systemName: "heart.text.clipboard")
                    .font(.system(size: 32))
                    .foregroundStyle(blue)
                    .frame(width: 65, height: 65)
                    .background(
                        Color.blue.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 14)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    Text("Góc kiến thức sức khỏe")
                        .font(.headline)

                    Text("Các bài viết sẽ xuất hiện khi có nội dung được quản trị viên đăng.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 18)
            )
        }
    }

    // MARK: - Favorites

    private var favoritesContent: some View {
        ContentUnavailableView(
            "Danh sách yêu thích",
            systemImage: "heart",
            description: Text(
                "Tính năng lưu cơ sở khám và bác sĩ yêu thích đang được phát triển."
            )
        )
    }

    // MARK: - Account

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
                title: "Thông báo",
                icon: "bell",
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

    // MARK: - Firebase

    @MainActor
    private func loadClinics() async {
        isLoadingClinics = true
        clinicError = nil

        defer {
            isLoadingClinics = false
        }

        do {
            clinics = try await ClinicService().fetchClinics()
        } catch {
            clinicError = "Không thể tải cơ sở khám: \(error.localizedDescription)"
        }
    }
    private func returnToTab(_ tab: Int) {
        selectedTab = tab
        navigationResetID = UUID()
    }
}
