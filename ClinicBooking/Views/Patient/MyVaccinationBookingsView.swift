
import SwiftUI

struct MyVaccinationBookingsView: View {

    let viewModel: VaccinationViewModel

    @State private var selectedFilter = 0
    @State private var selectedMode = 0
    @State private var bookingToCancel: VaccinationBooking?
    @State private var showCancelConfirmation = false
    @State private var showCancelSuccess = false

    private let blue = Color(
        red: 0.02,
        green: 0.55,
        blue: 0.97
    )

    // MARK: - Lọc theo trạng thái

    private var filteredBookings: [VaccinationBooking] {
        switch selectedFilter {
        case 1:
            return viewModel.myBookings.filter {
                $0.status == .pending
            }
        case 2:
            return viewModel.myBookings.filter {
                $0.status == .confirmed
            }
        case 3:
            return viewModel.myBookings.filter {
                $0.status == .completed
            }
        case 4:
            return viewModel.myBookings.filter {
                $0.status == .cancelled
            }
        default:
            return viewModel.myBookings
        }
    }

    // MARK: - Nhóm theo ngày

    private var groupedBookings: [(date: Date, bookings: [VaccinationBooking])] {
        let groups = Dictionary(grouping: filteredBookings) {
            Calendar.current.startOfDay(for: $0.scheduledAt)
        }

        return groups.keys.sorted().map { date in
            (
                date: date,
                bookings: (groups[date] ?? []).sorted {
                    $0.scheduledAt < $1.scheduledAt
                }
            )
        }
    }

    private var pendingCount: Int {
        viewModel.myBookings.filter {
            $0.status == .pending
        }.count
    }

    private var completedCount: Int {
        viewModel.myBookings.filter {
            $0.status == .completed
        }.count
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                

                Picker(
                    "Hình thức tiêm",
                    selection: $selectedMode
                ) {
                    Text("Tiêm lẻ").tag(0)
                    Text("Gói tiêm").tag(1)
                }
                .pickerStyle(.segmented)

                if selectedMode == 0 {

                    filterSection

                    bookingsSection

                } else {

                    MyVaccinationPackageBookingsView()
                }
            }
            .padding(16)
        }
        .background(
            Color(uiColor: .systemGroupedBackground)
        )
        .navigationTitle("Lịch tiêm của tôi")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task {
                        await viewModel.fetchMyBookings()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(viewModel.isLoadingBookings)
            }
        }
        .task {
            await viewModel.fetchMyBookings()
        }
        .refreshable {
            await viewModel.fetchMyBookings()
        }
        .confirmationDialog(
            "Bạn có chắc muốn hủy đăng ký?",
            isPresented: $showCancelConfirmation,
            titleVisibility: .visible
        ) {
            Button("Xác nhận hủy", role: .destructive) {
                guard let booking = bookingToCancel else {
                    return
                }

                Task {
                    let success = await viewModel.cancelBooking(
                        bookingId: booking.id
                    )

                    if success {
                        await viewModel.fetchMyBookings()
                        await viewModel.fetchSchedules()
                        showCancelSuccess = true
                    }

                    bookingToCancel = nil
                }
            }

            Button("Không hủy", role: .cancel) {
                bookingToCancel = nil
            }
        } message: {
            Text("Suất đăng ký sẽ được trả lại nếu hủy thành công.")
        }
        .alert(
            "Hủy đăng ký thành công",
            isPresented: $showCancelSuccess
        ) {
            Button("Đóng", role: .cancel) {}
        } message: {
            Text("Lịch tiêm của bạn đã được cập nhật.")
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

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 20) {

            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Lịch tiêm của tôi")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Quản lý và theo dõi lịch đăng ký")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }

                Spacer()

                Image(systemName: "calendar.badge.checkmark")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
            }

            HStack(spacing: 10) {
                statCard(
                    icon: "calendar",
                    value: viewModel.myBookings.count,
                    title: "Tổng lịch"
                )

                statCard(
                    icon: "clock",
                    value: pendingCount,
                    title: "Chờ xác nhận"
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
                    Color(
                        red: 0,
                        green: 0.72,
                        blue: 0.98
                    )
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func statCard(
        icon: String,
        value: Int,
        title: String
    ) -> some View {
        VStack(spacing: 8) {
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
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Bộ lọc

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("Lọc lịch tiêm")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterButton("Tất cả", index: 0)
                    filterButton("Chờ xác nhận", index: 1)
                    filterButton("Đã xác nhận", index: 2)
                    filterButton("Hoàn thành", index: 3)
                    filterButton("Đã hủy", index: 4)
                }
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
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    selectedFilter == index ? blue : .white
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Danh sách theo ngày

    private var bookingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack {
                Text("Danh sách lịch tiêm")
                    .font(.headline)

                Spacer()

                Text("\(filteredBookings.count) lịch")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if viewModel.isLoadingBookings &&
                viewModel.myBookings.isEmpty {

                ProgressView("Đang tải lịch đăng ký...")
                    .frame(maxWidth: .infinity)
                    .padding(40)

            } else if filteredBookings.isEmpty {

                emptyState

            } else {

                LazyVStack(spacing: 22) {
                    ForEach(groupedBookings, id: \.date) { group in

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

                                Text("\(group.bookings.count) lịch")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            ForEach(group.bookings) { booking in
                                bookingCard(booking)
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

            Text("Bạn chưa có lịch tiêm ở trạng thái này.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Card lịch tiêm

    private func bookingCard(
        _ booking: VaccinationBooking
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(booking.vaccineName)
                        .font(.headline)

                    Text("Phiếu đăng ký tiêm chủng")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(booking.status.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor(booking.status))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        statusColor(booking.status).opacity(0.1)
                    )
                    .clipShape(Capsule())
            }

            Divider()

            detailRow(
                "cross.case.fill",
                booking.clinicName
            )

            detailRow(
                "clock.fill",
                booking.scheduledAt.formatted(
                    date: .omitted,
                    time: .shortened
                )
            )

            detailRow(
                "person.fill",
                booking.patientName
            )

            detailRow(
                "phone.fill",
                booking.phoneNumber
            )

            if !booking.note.isEmpty {
                detailRow("text.bubble", booking.note)
            }

            HStack(spacing: 8) {
                Image(systemName: statusIcon(booking.status))

                Text(statusMessage(booking.status))
                    .font(.caption)
            }
            .foregroundStyle(statusColor(booking.status))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                statusColor(booking.status).opacity(0.08)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))

            if let paymentStatus = booking.paymentStatus {

                LabeledContent(
                    "Thanh toán",
                    value: paymentStatus.label
                )
                .font(.subheadline)
            }

            if booking.requiresPayment &&
                booking.scheduledAt > Date() {

                NavigationLink {

                    VaccinationPaymentView(
                        scheduleId: booking.scheduleId
                    )

                } label: {

                    Text("Tiếp tục thanh toán")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(.blue)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 12)
                        )
                }
            }

            if canCancel(booking) {
                Button(role: .destructive) {
                    bookingToCancel = booking
                    showCancelConfirmation = true
                } label: {
                    HStack {
                        Spacer()

                        if viewModel.cancellingBookingID == booking.id {
                            ProgressView()
                        } else {
                            Image(systemName: "xmark.circle")
                            Text("Hủy đăng ký")
                        }

                        Spacer()
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                    .padding(.vertical, 13)
                    .background(Color.red.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(viewModel.cancellingBookingID != nil)
            }
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }

    // MARK: - Helpers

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

    private func canCancel(
        _ booking: VaccinationBooking
    ) -> Bool {
        let active = booking.status == .pending ||
                     booking.status == .confirmed

        return active && booking.scheduledAt > Date()
    }

    private func statusColor(
        _ status: VaccinationBookingStatus
    ) -> Color {
        switch status {
        case .pending:
            return .orange
        case .confirmed:
            return blue
        case .completed:
            return .green
        case .cancelled:
            return .red
        case .noShow:
            return .gray
        }
    }

    private func statusIcon(
        _ status: VaccinationBookingStatus
    ) -> String {
        switch status {
        case .pending:
            return "clock.fill"
        case .confirmed:
            return "checkmark.circle.fill"
        case .completed:
            return "checkmark.seal.fill"
        case .cancelled:
            return "xmark.circle.fill"
        case .noShow:
            return "person.crop.circle.badge.xmark"
        }
    }

    private func statusMessage(
        _ status: VaccinationBookingStatus
    ) -> String {
        switch status {
        case .pending:
            return "Đăng ký thành công, đang chờ xác nhận."
        case .confirmed:
            return "Đăng ký thành công! Vui lòng đến đúng thời gian và địa điểm đã chọn."
        case .completed:
            return "Bạn đã hoàn thành lịch tiêm này."
        case .cancelled:
            return "Đăng ký này đã được hủy."
        case .noShow:
            return "Bạn được ghi nhận không đến tiêm."
        }
    }
}
