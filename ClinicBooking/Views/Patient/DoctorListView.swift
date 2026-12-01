
import SwiftUI

struct DoctorListView: View {

    var clinicId: String = ""
    var departmentId: String = ""

    @State private var doctors: [Doctor] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var selectedDoctor: Doctor?

    private let service = DoctorService()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let pageBackground = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    private var filteredDoctors: [Doctor] {
        guard !searchText.isEmpty else { return doctors }

        return doctors.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.specialty.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {

                departmentHeader

                searchBar

                sectionHeader

                doctorContent

                if !isLoading && errorMessage == nil &&
                    doctors.count == 1 {
                    singleDoctorNotice
                }
            }
            .padding(18)
        }
        .background(pageBackground)
        .navigationTitle("Chọn bác sĩ")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: "\(clinicId)|\(departmentId)") {
            await loadDoctors()
        }
        .sheet(item: $selectedDoctor) { doctor in
            DoctorInfoSheet(doctor: doctor)
        }
    }

    // MARK: - Department Header

    private var departmentHeader: some View {
        HStack(spacing: 15) {
            Image(systemName: "stethoscope")
                .font(.system(size: 30))
                .foregroundStyle(blue)
                .frame(width: 65, height: 65)
                .background(
                    Color.blue.opacity(0.1),
                    in: RoundedRectangle(cornerRadius: 18)
                )

            VStack(alignment: .leading, spacing: 6) {
                Text("Danh sách bác sĩ")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(
                    departmentId.isEmpty
                    ? "Các bác sĩ trong hệ thống"
                    : "Bác sĩ thuộc chuyên khoa đã chọn"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Label(
                    "Đặt lịch khám thuận tiện",
                    systemImage: "checkmark.seal.fill"
                )
                .font(.caption)
                .foregroundStyle(blue)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [.white, Color.blue.opacity(0.09)],
                startPoint: .leading,
                endPoint: .trailing
            ),
            in: RoundedRectangle(cornerRadius: 22)
        )
    }

    // MARK: - Search

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(blue)

            TextField(
                "Tìm tên bác sĩ hoặc chuyên khoa...",
                text: $searchText
            )
            .font(.subheadline)
            .autocorrectionDisabled()

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(15)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - Section Header

    private var sectionHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Danh sách bác sĩ")
                    .font(.title3.bold())

                Spacer()

                Text("\(filteredDoctors.count) bác sĩ")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text("Chọn bác sĩ phù hợp để xem thông tin và đặt lịch")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Doctor Content

    @ViewBuilder
    private var doctorContent: some View {
        if isLoading {
            ProgressView("Đang tải danh sách bác sĩ...")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 55)

        } else if let errorMessage {
            ContentUnavailableView {
                Label(
                    "Không thể tải bác sĩ",
                    systemImage: "wifi.exclamationmark"
                )
            } description: {
                Text(errorMessage)
            } actions: {
                Button("Thử lại") {
                    Task { await loadDoctors() }
                }
            }

        } else if filteredDoctors.isEmpty {
            ContentUnavailableView(
                "Không tìm thấy bác sĩ",
                systemImage: "stethoscope",
                description: Text(
                    searchText.isEmpty
                    ? "Chuyên khoa này chưa có bác sĩ đang hoạt động."
                    : "Hãy thử tìm kiếm với từ khóa khác."
                )
            )

        } else {
            LazyVStack(spacing: 16) {
                ForEach(filteredDoctors) { doctor in
                    doctorCard(doctor)
                }
            }
        }
    }

    // MARK: - Doctor Card

    private func doctorCard(_ doctor: Doctor) -> some View {
        VStack(alignment: .leading, spacing: 17) {

            HStack(alignment: .top, spacing: 14) {

                doctorAvatar(doctor)

                VStack(alignment: .leading, spacing: 8) {

                    Text(doctor.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )
                    ReviewRatingBadge(
                        targetId: doctor.id,
                        targetType: .doctor
                    )

                    Text(doctor.specialty)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if !doctor.qualification.isEmpty {
                        infoRow(
                            icon: "graduationcap.fill",
                            text: doctor.qualification
                        )
                    }

                    if doctor.experienceYears > 0 {
                        infoRow(
                            icon: "briefcase.fill",
                            text: "\(doctor.experienceYears) năm kinh nghiệm"
                        )
                    }
                }

                Spacer(minLength: 0)
            }

            if !doctor.biography.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "text.book.closed.fill")
                        .foregroundStyle(blue)

                    Text(doctor.biography)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(13)
                .background(
                    Color.blue.opacity(0.055),
                    in: RoundedRectangle(cornerRadius: 13)
                )
            }

            HStack(spacing: 10) {

                Button {
                    selectedDoctor = doctor
                } label: {
                    Label(
                        "Xem chi tiết",
                        systemImage: "info.circle"
                    )
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                }
                .buttonStyle(.plain)
                .foregroundStyle(blue)
                .background(
                    .white,
                    in: RoundedRectangle(cornerRadius: 13)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 13)
                        .stroke(blue, lineWidth: 1)
                }

                NavigationLink {
                    BookingView(doctor: doctor)
                } label: {
                    Label(
                        "Đặt lịch",
                        systemImage: "calendar.badge.plus"
                    )
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .foregroundStyle(.white)
                    .background(
                        blue,
                        in: RoundedRectangle(cornerRadius: 13)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 22)
        )
        .shadow(
            color: .black.opacity(0.045),
            radius: 12,
            y: 5
        )
    }

    // MARK: - Avatar

    private func doctorAvatar(_ doctor: Doctor) -> some View {
        Group {
            if !doctor.imageURL.isEmpty,
               UIImage(named: doctor.imageURL) != nil {

                Image(doctor.imageURL)
                    .resizable()
                    .scaledToFill()

            } else {
                Image(systemName: "person.crop.square.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(blue.opacity(0.8))
                    .padding(12)
            }
        }
        .frame(width: 88, height: 100)
        .background(
            Color.blue.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Info Row

    private func infoRow(
        icon: String,
        text: String
    ) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(
                    Color(red: 0.45, green: 0.53, blue: 0.66)
                )
                .frame(width: 17)

            Text(text)
                .foregroundStyle(.secondary)
        }
        .font(.caption)
    }

    // MARK: - Single Doctor Notice

    private var singleDoctorNotice: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.circle")
                .font(.system(size: 42))
                .foregroundStyle(blue.opacity(0.55))

            Text("Hiện có 1 bác sĩ trong chuyên khoa này")
                .font(.subheadline.bold())
                .multilineTextAlignment(.center)

            Text(
                "Bạn có thể xem thông tin bác sĩ và chọn thời gian khám phù hợp."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(25)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Firebase

    @MainActor
    private func loadDoctors() async {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            doctors = try await service.fetchDoctors(
                clinicId: clinicId,
                departmentId: departmentId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Doctor Information Sheet

private struct DoctorInfoSheet: View {

    let doctor: Doctor

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    VStack(spacing: 12) {
                        
                        Group {
                            if !doctor.imageURL.isEmpty,
                               UIImage(named: doctor.imageURL) != nil {

                                Image(doctor.imageURL)
                                    .resizable()
                                    .scaledToFill()

                            } else {
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .foregroundStyle(.blue)
                                    .padding(15)
                            }
                        }
                        .frame(width: 120, height: 120)
                        .background(Color.blue.opacity(0.08))
                        .clipShape(Circle())
                        .overlay {
                            Circle()
                                .stroke(Color.blue.opacity(0.12), lineWidth: 2)
                        }


                        Text(doctor.name)
                            .font(.title2.bold())
                        ReviewRatingBadge(
                                       targetId: doctor.id,
                                       targetType: .doctor
                                   )

                        Text(doctor.specialty)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 15)

                    VStack(alignment: .leading, spacing: 16) {
                        detailRow(
                            title: "Chuyên khoa",
                            value: doctor.specialty,
                            icon: "stethoscope"
                        )

                        if !doctor.qualification.isEmpty {
                            detailRow(
                                title: "Trình độ chuyên môn",
                                value: doctor.qualification,
                                icon: "graduationcap"
                            )
                        }

                        if doctor.experienceYears > 0 {
                            detailRow(
                                title: "Kinh nghiệm",
                                value: "\(doctor.experienceYears) năm",
                                icon: "briefcase"
                            )
                        }

                        if !doctor.biography.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Giới thiệu")
                                    .font(.headline)

                                Text(doctor.biography)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        .white,
                        in: RoundedRectangle(cornerRadius: 20)
                    )
                }
                .padding(18)
            }
            .background(Color(red: 0.96, green: 0.98, blue: 1))
            .navigationTitle("Thông tin bác sĩ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func detailRow(
        title: String,
        value: String,
        icon: String
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 25)

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(value)
                    .font(.subheadline.weight(.medium))
            }

            Spacer()
        }
    }
}
