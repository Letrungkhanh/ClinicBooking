
import SwiftUI

struct VaccinationView: View {

    @State private var viewModel = VaccinationViewModel()
    @State private var selectedFilter = 0
    @State private var selectedMode = 0

    private let blue = Color(red: 0.02, green: 0.55, blue: 0.97)

    private var filteredSchedules: [VaccinationSchedule] {
        switch selectedFilter {
        case 1:
            return viewModel.schedules.filter {
                $0.remainingSlots > 0
            }
        case 2:
            return viewModel.schedules.filter {
                $0.remainingSlots == 0
            }
        default:
            return viewModel.schedules
        }
    }

    private var completedCount: Int {
        viewModel.myBookings.filter {
            $0.status == .completed
        }.count
    }

    private var activeBookingCount: Int {
        viewModel.myBookings.filter {
            $0.status == .pending ||
            $0.status == .confirmed
        }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    Picker("Hình thức tiêm", selection: $selectedMode) {

                        Text("Tiêm lẻ").tag(0)
                        Text("Gói tiêm").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if selectedMode == 0 {

                        headerSection

                        filterSection

                        scheduleSection

                    } else {

                        VaccinationPackagesView()
                    }
                }
                .padding(16)
            }
            .background(
                Color(uiColor: .systemGroupedBackground)
            )
            .navigationTitle("Tiêm chủng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        MyVaccinationBookingsView(
                            viewModel: viewModel
                        )
                    } label: {
                        Image(systemName: "calendar.badge.clock")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await reload()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(viewModel.isLoadingSchedules)
                }
            }
            .task {
                await reload()
            }
            .refreshable {
                await reload()
            }
            .alert(
                "Thông báo",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: {
                        if !$0 {
                            viewModel.clearMessages()
                        }
                    }
                )
            ) {
                Button("Đóng", role: .cancel) {
                    viewModel.clearMessages()
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 22) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Lịch tiêm chủng")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Chủ động chăm sóc sức khỏe")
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
                    icon: "calendar",
                    value: viewModel.schedules.count,
                    title: "Lịch đang mở"
                )

                statCard(
                    icon: "checkmark.circle",
                    value: activeBookingCount,
                    title: "Đã đăng ký"
                )

                statCard(
                    icon: "checkmark.seal",
                    value: completedCount,
                    title: "Hoàn thành"
                )
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    blue,
                    Color(red: 0.0, green: 0.72, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    private func statCard(
        icon: String,
        value: Int,
        title: String
    ) -> some View {
        VStack(spacing: 9) {
            Image(systemName: icon)
                .font(.title3)

            Text("\(value)")
                .font(.title2.bold())

            Text(title)
                .font(.system(size: 10))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(height: 28)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white.opacity(0.17))
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - Bộ lọc

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("Tìm lịch tiêm phù hợp")
                .font(.headline)

            HStack(spacing: 8) {
                filterButton("Tất cả", index: 0)
                filterButton("Còn chỗ", index: 1)
                filterButton("Hết chỗ", index: 2)
            }
        }
    }

    private func filterButton(
        _ title: String,
        index: Int
    ) -> some View {
        Button {
            selectedFilter = index
        } label: {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(
                    selectedFilter == index ? .white : blue
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    selectedFilter == index
                    ? blue
                    : Color.white
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Danh sách lịch tiêm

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

            if viewModel.isLoadingSchedules &&
               viewModel.schedules.isEmpty {

                ProgressView("Đang tải lịch tiêm...")
                    .frame(maxWidth: .infinity)
                    .padding(40)

            } else if filteredSchedules.isEmpty {

                emptyState

            } else {

                LazyVStack(spacing: 14) {
                    ForEach(filteredSchedules) { schedule in

                        if let booking = myBooking(for: schedule.id) {

                            // Đã đăng ký: không hiển thị nút đăng ký
                            NavigationLink {
                                MyVaccinationBookingsView(
                                    viewModel: viewModel
                                )
                            } label: {
                                VStack(spacing: 10) {
                                    scheduleCard(schedule,booking: booking)

                                    Label(
                                        booking.status == .pending
                                        ? "Đã đăng ký - Chờ xác nhận"
                                        : booking.status.label,
                                        systemImage: "checkmark.circle.fill"
                                    )
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.green)
                                    
                                }
                            }
                            .buttonStyle(.plain)

                        } else if schedule.remainingSlots > 0 {

                            // Chưa đăng ký: cho phép đăng ký
                            NavigationLink {
                                VaccinationRegistrationView(
                                    schedule: schedule,
                                    viewModel: viewModel
                                )
                            } label: {
                                scheduleCard(schedule)
                            }
                            .buttonStyle(.plain)

                        } else {

                            // Hết chỗ: chỉ hiển thị thông tin
                            scheduleCard(schedule)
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

            Text("Chưa có lịch tiêm phù hợp")
                .font(.headline)

            Text("Vui lòng quay lại sau hoặc chọn bộ lọc khác.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .background(.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - Thẻ lịch tiêm
    private func scheduleCard(
        _ schedule: VaccinationSchedule,
        booking: VaccinationBooking? = nil
    ) -> some View {

        let hasSlots = schedule.remainingSlots > 0

        return VStack(alignment: .leading, spacing: 14) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(schedule.vaccineName)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text("Lịch tiêm chủng")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(hasSlots ? "Còn chỗ" : "Hết chỗ")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(
                        hasSlots ? .green : .red
                    )
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        hasSlots
                        ? Color.green.opacity(0.1)
                        : Color.red.opacity(0.1)
                    )
                    .clipShape(Capsule())
            }

            Divider()

            detailRow(
                "cross.case.fill",
                schedule.clinicName
            )

            detailRow(
                "person.fill",
                "BS. \(schedule.doctorName)"
            )

            detailRow(
                "calendar",
                schedule.startAt.formatted(
                    date: .abbreviated,
                    time: .omitted
                )
            )

            detailRow(
                "clock.fill",
                "\(schedule.startAt.formatted(date: .omitted, time: .shortened)) - \(schedule.endAt.formatted(date: .omitted, time: .shortened))"
            )

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("Số lượng đã đăng ký")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("\(schedule.registeredCount)/\(schedule.capacity)")
                        .font(.caption.bold())
                        .foregroundStyle(blue)
                }

                ProgressView(
                    value: Double(schedule.registeredCount),
                    total: Double(max(schedule.capacity, 1))
                )
                .tint(blue)
            }

            HStack {
                Spacer()

                Label(
                    booking != nil
                        ? "Xem chi tiết đăng ký"
                        : (hasSlots ? "Đăng ký ngay" : "Đã hết chỗ"),
                    systemImage: booking != nil
                        ? "checkmark.circle.fill"
                        : (hasSlots ? "arrow.right.circle.fill" : "lock.fill")
                )
                .font(.subheadline.bold())

                Spacer()
            }
            
            .foregroundStyle(
                booking != nil || hasSlots
                    ? Color.white
                    : Color.secondary
            )
            .padding(.vertical, 13)
            .background(
                booking != nil
                    ? Color.green
                    : (hasSlots
                        ? blue
                        : Color(uiColor: .systemGray5))
            )

            .clipShape(
                RoundedRectangle(cornerRadius: 12)
            )
        }
        .padding(16)
        .background(.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    Color.gray.opacity(0.1),
                    lineWidth: 1
                )
        )
    }

    private func detailRow(
        _ icon: String,
        _ title: String
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(blue)
                .frame(width: 20)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    private func hasRegistered(
        scheduleId: String
    ) -> Bool {

        viewModel.myBookings.contains { booking in

            booking.scheduleId == scheduleId && (
                booking.status == .pending ||
                booking.status == .confirmed ||
                booking.status == .completed
            )
        }
    }
    private func myBooking(
        for scheduleId: String
    ) -> VaccinationBooking? {
        viewModel.myBookings.first {
            $0.scheduleId == scheduleId &&
            $0.status != .cancelled
        }
    }

    // MARK: - Firebase

    @MainActor
    private func reload() async {
        async let schedules: Void = viewModel.fetchSchedules()
        async let bookings: Void = viewModel.fetchMyBookings()

        _ = await (schedules, bookings)
    }
}
