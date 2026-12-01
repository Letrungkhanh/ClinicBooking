
import SwiftUI
import FirebaseAuth

struct DoctorVaccinationManagementView: View {

    @State private var schedules: [VaccinationSchedule] = []
    @State private var selectedTab = 0
    @State private var isLoading = false
    @State private var processingId: String?
    @State private var errorMessage: String?

    @State private var selectedSchedule: VaccinationSchedule?
    @State private var rejectionReason = ""
    @State private var showRejectSheet = false

    private let service = DoctorVaccinationService()

    private let blue = Color(
        red: 0.02,
        green: 0.55,
        blue: 0.97
    )

    private var currentUid: String {
        Auth.auth().currentUser?.uid ?? ""
    }

    private var filteredSchedules: [VaccinationSchedule] {
        let result: [VaccinationSchedule]

        switch selectedTab {
        case 0:
            result = schedules.filter {
                $0.status == .pendingApproval
            }

        case 1:
            result = schedules.filter {
                $0.reviewedBy == currentUid &&
                (
                    $0.status == .published ||
                    $0.status == .completed ||
                    $0.status == .cancelled
                )
            }

        default:
            result = schedules.filter {
                $0.status == .rejected &&
                $0.reviewedBy == currentUid
            }
        }

        return result.sorted { $0.startAt < $1.startAt }
    }

    private var pendingCount: Int {
        schedules.filter { $0.status == .pendingApproval }.count
    }

    private var approvedCount: Int {
        schedules.filter {
            $0.reviewedBy == currentUid &&
            (
                $0.status == .published ||
                $0.status == .completed ||
                $0.status == .cancelled
            )
        }.count
    }

    private var rejectedCount: Int {
        schedules.filter {
            $0.reviewedBy == currentUid &&
            $0.status == .rejected
        }.count
    }

    private var groupedSchedules: [(date: Date, schedules: [VaccinationSchedule])] {
        let groups = Dictionary(grouping: filteredSchedules) {
            Calendar.current.startOfDay(for: $0.startAt)
        }

        return groups.keys.sorted().map { date in
            (
                date: date,
                schedules: groups[date] ?? []
            )
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                filterSection
                scheduleSection
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Quản lý lịch tiêm")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await loadSchedules() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(isLoading || processingId != nil)
            }
        }
        .task {
            await loadSchedules()
        }
        .refreshable {
            await loadSchedules()
        }
        .sheet(isPresented: $showRejectSheet) {
            rejectSheet
        }
        .alert(
            "Thông báo",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: {
                    if !$0 { errorMessage = nil }
                }
            )
        ) {
            Button("Đóng", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Quản lý lịch tiêm")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Phê duyệt và theo dõi lịch tiêm chủng")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }

                Spacer()

                Image(systemName: "syringe.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
            }

            HStack(spacing: 10) {
                statCard(
                    value: pendingCount,
                    title: "Chờ duyệt",
                    icon: "clock.fill"
                )

                statCard(
                    value: approvedCount,
                    title: "Đã duyệt",
                    icon: "checkmark.circle.fill"
                )

                statCard(
                    value: rejectedCount,
                    title: "Từ chối",
                    icon: "xmark.circle.fill"
                )
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    blue,
                    Color(red: 0, green: 0.72, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func statCard(
        value: Int,
        title: String,
        icon: String
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)

            Text("\(value)")
                .font(.title2.bold())

            Text(title)
                .font(.system(size: 11))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(.white.opacity(0.17))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Bộ lọc

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lọc lịch tiêm")
                .font(.headline)

            HStack(spacing: 8) {
                filterButton("Chờ duyệt", index: 0)
                filterButton("Đã duyệt", index: 1)
                filterButton("Từ chối", index: 2)
            }
        }
    }

    private func filterButton(
        _ title: String,
        index: Int
    ) -> some View {
        Button {
            selectedTab = index
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(
                    selectedTab == index ? Color.white : blue
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    selectedTab == index ? blue : Color.white
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Danh sách theo ngày

    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack {
                Text("Danh sách lịch tiêm")
                    .font(.headline)

                Spacer()

                Text("\(filteredSchedules.count) lịch")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if isLoading && schedules.isEmpty {
                ProgressView("Đang tải lịch tiêm...")
                    .frame(maxWidth: .infinity)
                    .padding(40)

            } else if filteredSchedules.isEmpty {
                emptyState

            } else {
                LazyVStack(spacing: 22) {
                    ForEach(groupedSchedules, id: \.date) { group in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "calendar")
                                    .foregroundStyle(blue)

                                Text(
                                    group.date.formatted(
                                        .dateTime
                                            .weekday(.wide)
                                            .day()
                                            .month(.wide)
                                            .year()
                                            .locale(Locale(identifier: "vi_VN"))
                                    )
                                )
                                .font(.headline)

                                Spacer()

                                Text("\(group.schedules.count) lịch")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            ForEach(group.schedules) { schedule in
                                scheduleCard(schedule)
                            }
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 42))
                .foregroundStyle(.gray)

            Text("Không có lịch tiêm")
                .font(.headline)

            Text(emptyMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var emptyMessage: String {
        switch selectedTab {
        case 0:
            return "Bạn chưa có lịch tiêm nào chờ duyệt."
        case 1:
            return "Bạn chưa phê duyệt lịch tiêm nào."
        default:
            return "Bạn chưa từ chối lịch tiêm nào."
        }
    }

    // MARK: - Card lịch tiêm

    private func scheduleCard(
        _ schedule: VaccinationSchedule
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(schedule.vaccineName)
                        .font(.headline)

                    Text("Lịch tiêm chủng")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(schedule.status.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor(schedule.status))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        statusColor(schedule.status).opacity(0.1)
                    )
                    .clipShape(Capsule())
            }

            Divider()

            infoRow("cross.case.fill", schedule.clinicName)

            infoRow(
                "person.fill",
                "BS. \(schedule.doctorName)"
            )

            infoRow(
                "clock.fill",
                "\(schedule.startAt.formatted(date: .omitted, time: .shortened)) - \(schedule.endAt.formatted(date: .omitted, time: .shortened))"
            )

            infoRow(
                "person.2.fill",
                "Đã đăng ký: \(schedule.registeredCount)/\(schedule.capacity)"
            )

            if schedule.capacity > 0 {
                ProgressView(
                    value: Double(
                        min(
                            max(schedule.registeredCount, 0),
                            schedule.capacity
                        )
                    ),
                    total: Double(schedule.capacity)
                )
                .tint(blue)
            }

            if !schedule.description.isEmpty {
                Text(schedule.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(12)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .background(Color(uiColor: .systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if let reviewedAt = schedule.reviewedAt {
                infoRow(
                    "checkmark.circle",
                    "Xử lý: " +
                    reviewedAt.formatted(
                        date: .abbreviated,
                        time: .shortened
                    )
                )
            }

            if schedule.status == .rejected,
               let reason = schedule.rejectionReason,
               !reason.isEmpty {
                Label(
                    "Lý do: \(reason)",
                    systemImage: "exclamationmark.circle"
                )
                .font(.subheadline)
                .foregroundStyle(.red)
                .padding(12)
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .background(Color.red.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if schedule.status == .pendingApproval {
                HStack(spacing: 10) {
                    Button {
                        Task {
                            await review(schedule, approve: true)
                        }
                    } label: {
                        Label(
                            processingId == schedule.id
                                ? "Đang xử lý"
                                : "Phê duyệt",
                            systemImage: "checkmark.circle.fill"
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                    .background(Color.green)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button {
                        selectedSchedule = schedule
                        rejectionReason = ""
                        showRejectSheet = true
                    } label: {
                        Label(
                            "Từ chối",
                            systemImage: "xmark.circle"
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                    .background(Color.red.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .font(.subheadline.weight(.semibold))
                .disabled(processingId != nil)
            }

            if schedule.status == .published ||
               schedule.status == .completed ||
               schedule.status == .cancelled {

                NavigationLink {
                    DoctorVaccinationBookingsView(
                        schedule: schedule
                    )
                } label: {
                    Label(
                        "Xem bệnh nhân đăng ký",
                        systemImage: "person.2.fill"
                    )
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(blue)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.gray.opacity(0.1))
        )
    }

    private func infoRow(
        _ icon: String,
        _ value: String
    ) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(blue)
                .frame(width: 20)

            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func statusColor(
        _ status: VaccinationScheduleStatus
    ) -> Color {
        switch status {
        case .published:
            return .green
        case .rejected, .cancelled:
            return .red
        case .completed:
            return blue
        default:
            return .orange
        }
    }

    // MARK: - Sheet từ chối

    private var rejectSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Lý do từ chối lịch tiêm")
                    .font(.headline)

                TextField(
                    "Nhập lý do từ chối...",
                    text: $rejectionReason,
                    axis: .vertical
                )
                .lineLimit(3...5)
                .padding(14)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Spacer()
            }
            .padding(20)
            .navigationTitle("Từ chối lịch tiêm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") {
                        showRejectSheet = false
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        guard let schedule = selectedSchedule else {
                            return
                        }

                        let reason = rejectionReason
                            .trimmingCharacters(
                                in: .whitespacesAndNewlines
                            )

                        showRejectSheet = false

                        Task {
                            await review(
                                schedule,
                                approve: false,
                                reason: reason
                            )
                        }
                    }
                    .disabled(
                        rejectionReason.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty || processingId != nil
                    )
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Firebase

    @MainActor
    private func loadSchedules() async {
        isLoading = true
        defer { isLoading = false }

        do {
            schedules = try await service.fetchSchedules()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func review(
        _ schedule: VaccinationSchedule,
        approve: Bool,
        reason: String = ""
    ) async {
        processingId = schedule.id
        defer { processingId = nil }

        do {
            try await service.reviewSchedule(
                scheduleId: schedule.id,
                approve: approve,
                reason: reason
            )

            await loadSchedules()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
