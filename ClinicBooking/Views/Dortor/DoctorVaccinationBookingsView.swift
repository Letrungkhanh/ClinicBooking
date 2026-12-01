
import SwiftUI

struct DoctorVaccinationBookingsView: View {

    let schedule: VaccinationSchedule

    @State private var bookings: [VaccinationBooking] = []
    @State private var selectedFilter = 0
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let service = DoctorVaccinationService()

    private let blue = Color(
        red: 0.02,
        green: 0.55,
        blue: 0.97
    )

    private var filteredBookings: [VaccinationBooking] {
        switch selectedFilter {
        case 1:
            return bookings.filter { $0.status == .confirmed }
        case 2:
            return bookings.filter { $0.status == .completed }
        case 3:
            return bookings.filter { $0.status == .cancelled }
        case 4:
            return bookings.filter { $0.status == .noShow }
        default:
            return bookings
        }
    }

    private var activeCount: Int {
        bookings.filter {
            $0.status == .confirmed || $0.status == .pending
        }.count
    }

    private var completedCount: Int {
        bookings.filter { $0.status == .completed }.count
    }

    private var cancelledCount: Int {
        bookings.filter { $0.status == .cancelled }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                scheduleHeader
                filterSection
                patientSection
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Bệnh nhân đăng ký")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await loadBookings() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .task {
            await loadBookings()
        }
        .refreshable {
            await loadBookings()
        }
    }

    // MARK: - Thông tin lịch tiêm

    private var scheduleHeader: some View {
        VStack(alignment: .leading, spacing: 18) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Danh sách bệnh nhân")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text(schedule.vaccineName)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }

                Spacer()

                Image(systemName: "syringe.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 10) {
                headerInfo(
                    "cross.case.fill",
                    schedule.clinicName
                )

                headerInfo(
                    "calendar",
                    schedule.startAt.formatted(
                        date: .abbreviated,
                        time: .shortened
                    )
                )

                headerInfo(
                    "clock.fill",
                    "Kết thúc: " +
                    schedule.endAt.formatted(
                        date: .omitted,
                        time: .shortened
                    )
                )
            }

            HStack(spacing: 10) {
                statisticCard(
                    "\(activeCount)",
                    "Đang đăng ký",
                    "person.2.fill"
                )

                statisticCard(
                    "\(completedCount)",
                    "Hoàn thành",
                    "checkmark.seal.fill"
                )

                statisticCard(
                    "\(cancelledCount)",
                    "Đã hủy",
                    "xmark.circle.fill"
                )
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Số chỗ đã đăng ký")
                        .font(.caption.weight(.medium))

                    Spacer()

                    Text(
                        "\(schedule.registeredCount)/\(schedule.capacity)"
                    )
                    .font(.caption.bold())
                }
                .foregroundStyle(.white)

                ProgressView(
                    value: Double(
                        min(
                            max(schedule.registeredCount, 0),
                            max(schedule.capacity, 1)
                        )
                    ),
                    total: Double(max(schedule.capacity, 1))
                )
                .tint(.white)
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

    private func headerInfo(
        _ icon: String,
        _ value: String
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .frame(width: 20)

            Text(value)
                .font(.subheadline)
        }
        .foregroundStyle(.white.opacity(0.95))
    }

    private func statisticCard(
        _ value: String,
        _ title: String,
        _ icon: String
    ) -> some View {
        VStack(spacing: 7) {
            Image(systemName: icon)
                .font(.title3)

            Text(value)
                .font(.title2.bold())

            Text(title)
                .font(.system(size: 10))
                .multilineTextAlignment(.center)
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
            Text("Lọc bệnh nhân")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterButton("Tất cả", index: 0)
                    filterButton("Đã xác nhận", index: 1)
                    filterButton("Hoàn thành", index: 2)
                    filterButton("Đã hủy", index: 3)
                    filterButton("Vắng mặt", index: 4)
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
                    selectedFilter == index ? Color.white : blue
                )
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    selectedFilter == index ? blue : Color.white
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Danh sách bệnh nhân

    private var patientSection: some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack {
                Text("Danh sách đăng ký")
                    .font(.headline)

                Spacer()

                Text("\(filteredBookings.count) bệnh nhân")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if isLoading && bookings.isEmpty {
                ProgressView("Đang tải danh sách...")
                    .frame(maxWidth: .infinity)
                    .padding(40)

            } else if let errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundStyle(.orange)

                    Text(errorMessage)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)

                    Button("Thử lại") {
                        Task { await loadBookings() }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))

            } else if filteredBookings.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.2.slash")
                        .font(.system(size: 42))
                        .foregroundStyle(.gray)

                    Text("Chưa có bệnh nhân")
                        .font(.headline)

                    Text("Không có phiếu đăng ký phù hợp với bộ lọc.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(30)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))

            } else {
                LazyVStack(spacing: 12) {
                    ForEach(
                        filteredBookings.sorted {
                            $0.createdAt < $1.createdAt
                        }
                    ) { booking in

                        NavigationLink {
                            DoctorVaccinationBookingDetailView(
                                booking: booking
                            )
                        } label: {
                            patientCard(booking)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Card bệnh nhân

    private func patientCard(
        _ booking: VaccinationBooking
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack(spacing: 12) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(blue)

                VStack(alignment: .leading, spacing: 5) {
                    Text(booking.patientName)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(booking.phoneNumber)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 4)
            }

            HStack {
                Text(booking.status.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor(booking.status))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        statusColor(booking.status).opacity(0.1)
                    )
                    .clipShape(Capsule())

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.tertiary)
            }

            Divider()

            infoRow(
                "calendar",
                "Đăng ký: " +
                booking.createdAt.formatted(
                    date: .abbreviated,
                    time: .shortened
                )
            )

            infoRow(
                "clock.fill",
                "Giờ tiêm: " +
                booking.scheduledAt.formatted(
                    date: .omitted,
                    time: .shortened
                )
            )

            HStack {
                Spacer()

                Label(
                    "Xem chi tiết bệnh nhân",
                    systemImage: "arrow.right.circle.fill"
                )
                .font(.subheadline.weight(.semibold))

                Spacer()
            }
            .foregroundStyle(blue)
            .padding(.vertical, 12)
            .background(blue.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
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
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(blue)
                .frame(width: 20)

            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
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

    // MARK: - Firebase

    @MainActor
    private func loadBookings() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            bookings = try await service.fetchBookings(
                scheduleId: schedule.id
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Chi tiết đăng ký

struct DoctorVaccinationBookingDetailView: View {

    let booking: VaccinationBooking

    private let blue = Color(
        red: 0.02,
        green: 0.55,
        blue: 0.97
    )

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {

                patientHeader

                infoSection(
                    title: "Thông tin bệnh nhân",
                    icon: "person.text.rectangle"
                ) {
                    detailRow("Họ và tên", booking.patientName)
                    detailRow("Số điện thoại", booking.phoneNumber)
                }

                infoSection(
                    title: "Thông tin lịch tiêm",
                    icon: "syringe.fill"
                ) {
                    detailRow("Vắc-xin", booking.vaccineName)
                    detailRow("Phòng khám", booking.clinicName)
                    detailRow(
                        "Thời gian tiêm",
                        booking.scheduledAt.formatted(
                            date: .abbreviated,
                            time: .shortened
                        )
                    )
                    detailRow(
                        "Ngày đăng ký",
                        booking.createdAt.formatted(
                            date: .abbreviated,
                            time: .shortened
                        )
                    )
                    detailRow("Trạng thái", booking.status.label)
                }

                infoSection(
                    title: "Ghi chú của bệnh nhân",
                    icon: "text.bubble"
                ) {
                    Text(
                        booking.note.isEmpty
                        ? "Không có ghi chú"
                        : booking.note
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                }
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Chi tiết đăng ký")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var patientHeader: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 65))
                .foregroundStyle(.white)

            Text(booking.patientName)
                .font(.title2.bold())
                .foregroundStyle(.white)

            Text(booking.status.label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(.white.opacity(0.18))
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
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

    private func infoSection<Content: View>(
        title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 15) {

            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(blue)

            Divider()

            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func detailRow(
        _ title: String,
        _ value: String
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 115, alignment: .leading)

            Text(value)
                .font(.subheadline.weight(.medium))
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
        }
    }
}
