
import SwiftUI

struct DoctorAppointmentsView: View {

    @State private var appointments: [Appointment] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    @State private var selectedDate = Date()
    @State private var selectedSession = 0
    @State private var selectedStatus = 0
    @State private var showDatePicker = false

    private let service = DoctorAppointmentService()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "vi_VN")
        calendar.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )!
        calendar.firstWeekday = 2
        return calendar
    }

    private var filteredAppointments: [Appointment] {
        appointments
            .filter {
                calendar.isDate(
                    $0.date,
                    inSameDayAs: selectedDate
                )
            }
            .filter { appointment in
                switch selectedSession {
                case 1:
                    return appointment.session == .morning
                case 2:
                    return appointment.session == .afternoon
                default:
                    return true
                }
            }
            .filter { appointment in
                switch selectedStatus {
                case 1:
                    return appointment.status == .pending
                case 2:
                    return appointment.status == .confirmed
                case 3:
                    return appointment.status == .completed
                case 4:
                    return appointment.status == .cancelled
                default:
                    return true
                }
            }
            .sorted {
                if $0.session != $1.session {
                    return $0.session == .morning
                }
                return $0.queueNumber < $1.queueNumber
            }
    }

    private var dailyAppointments: [Appointment] {
        appointments.filter {
            calendar.isDate(
                $0.date,
                inSameDayAs: selectedDate
            )
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {

                header

                dateSection

                filterSection

                appointmentSection
            }
            .padding(.bottom, 24)
        }
        .background(background)
        .navigationTitle("Lịch khám")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task {
                        await loadAppointments()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .sheet(isPresented: $showDatePicker) {
            NavigationStack {
                DatePicker(
                    "Chọn ngày khám",
                    selection: $selectedDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .environment(\.locale, Locale(identifier: "vi_VN"))
                .padding()

                Spacer()
            }
            .navigationTitle("Chọn ngày")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") {
                        showDatePicker = false
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        .task {
            await loadAppointments()
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Lịch khám của tôi")
                        .font(.title2.bold())

                    Text("Quản lý lịch hẹn và bệnh nhân")
                        .font(.subheadline)
                        .opacity(0.9)
                }

                Spacer()

                Image(systemName: "stethoscope")
                    .font(.system(size: 30))
            }

            HStack(spacing: 10) {
                summaryCard(
                    "Tổng lịch",
                    count: dailyAppointments.count,
                    icon: "calendar"
                )

                summaryCard(
                    "Chờ khám",
                    count: dailyAppointments.filter {
                        $0.status == .pending ||
                        $0.status == .confirmed
                    }.count,
                    icon: "clock.fill"
                )

                summaryCard(
                    "Hoàn thành",
                    count: dailyAppointments.filter {
                        $0.status == .completed
                    }.count,
                    icon: "checkmark.circle.fill"
                )
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    blue,
                    Color(red: 0.03, green: 0.7, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22)
        )
        .padding(.horizontal, 16)
    }

    private func summaryCard(
        _ title: String,
        count: Int,
        icon: String
    ) -> some View {
        VStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 19))

            Text("\(count)")
                .font(.title2.bold())

            Text(title)
                .font(.system(size: 11))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            .white.opacity(0.17),
            in: RoundedRectangle(cornerRadius: 15)
        )
    }

    // MARK: - Date Filter

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 15) {

            HStack {
                Text("Chọn ngày khám")
                    .font(.headline)

                Spacer()

                Button {
                    showDatePicker = true
                } label: {
                    Label(
                        selectedDate.formatted(
                            .dateTime
                                .month(.wide)
                                .year()
                                .locale(Locale(identifier: "vi_VN"))
                        ),
                        systemImage: "calendar"
                    )
                    .font(.caption.bold())
                }
            }

            HStack(spacing: 8) {
                ForEach(-2...2, id: \.self) { offset in
                    let date = calendar.date(
                        byAdding: .day,
                        value: offset,
                        to: selectedDate
                    ) ?? selectedDate

                    dateButton(date)
                }
            }

            HStack {
                Button {
                    changeDate(by: -1)
                } label: {
                    Label("Ngày trước", systemImage: "chevron.left")
                }

                Spacer()

                Button("Hôm nay") {
                    selectedDate = Date()
                }

                Spacer()

                Button {
                    changeDate(by: 1)
                } label: {
                    Label("Ngày sau", systemImage: "chevron.right")
                }
            }
            .font(.caption.bold())
            .foregroundStyle(blue)
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
        .padding(.horizontal, 16)
    }

    private func dateButton(_ date: Date) -> some View {
        let isSelected = calendar.isDate(
            date,
            inSameDayAs: selectedDate
        )

        return Button {
            selectedDate = date
        } label: {
            VStack(spacing: 8) {
                Text(
                    date.formatted(
                        .dateTime
                            .weekday(.abbreviated)
                            .locale(Locale(identifier: "vi_VN"))
                    )
                )
                .font(.caption2)

                Text(
                    date.formatted(
                        .dateTime.day()
                    )
                )
                .font(.headline)
            }
            .foregroundStyle(
                isSelected ? .white : .primary
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                isSelected
                    ? blue
                    : background,
                in: RoundedRectangle(cornerRadius: 13)
            )
        }
        .buttonStyle(.plain)
    }

    private func changeDate(by days: Int) {
        if let newDate = calendar.date(
            byAdding: .day,
            value: days,
            to: selectedDate
        ) {
            selectedDate = newDate
        }
    }

    // MARK: - Filters

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("Lọc lịch khám")
                .font(.headline)

            Picker("Ca khám", selection: $selectedSession) {
                Text("Tất cả ca").tag(0)
                Text("Buổi sáng").tag(1)
                Text("Buổi chiều").tag(2)
            }
            .pickerStyle(.segmented)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    statusButton("Tất cả", index: 0)
                    statusButton("Chờ xác nhận", index: 1)
                    statusButton("Đã xác nhận", index: 2)
                    statusButton("Hoàn thành", index: 3)
                    statusButton("Đã hủy", index: 4)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func statusButton(
        _ title: String,
        index: Int
    ) -> some View {
        Button {
            selectedStatus = index
        } label: {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(
                    selectedStatus == index ? .white : blue
                )
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(
                    selectedStatus == index
                        ? blue
                        : .white,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Appointment List

    private var appointmentSection: some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack {
                Text("Danh sách bệnh nhân")
                    .font(.headline)

                Spacer()

                Text("\(filteredAppointments.count) lịch khám")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if isLoading {
                ProgressView("Đang tải lịch khám...")
                    .frame(maxWidth: .infinity)
                    .padding(35)

            } else if let errorMessage {
                ContentUnavailableView(
                    "Không thể tải lịch khám",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )

            } else if filteredAppointments.isEmpty {
                ContentUnavailableView(
                    "Không có lịch khám",
                    systemImage: "calendar.badge.clock",
                    description: Text(
                        "Không có lịch khám phù hợp với ngày và bộ lọc đã chọn."
                    )
                )

            } else {
               
                LazyVStack(spacing: 12) {
                    ForEach(filteredAppointments) { appointment in
                        NavigationLink {
                            DoctorAppointmentDetailView(
                                appointment: appointment
                            )
                        } label: {
                            appointmentCard(appointment)
                        }
                        .buttonStyle(.plain)
                    }
                }

            }
        }
        .padding(.horizontal, 16)
    }

    private func appointmentCard(
        _ appointment: Appointment
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack(spacing: 12) {
                Image(systemName: "person.fill")
                    .font(.title2)
                    .foregroundStyle(blue)
                    .frame(width: 48, height: 48)
                    .background(
                        blue.opacity(0.09),
                        in: RoundedRectangle(cornerRadius: 14)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    Text(
                        appointment.patientName.isEmpty
                            ? "Bệnh nhân"
                            : appointment.patientName
                    )
                    .font(.headline)

                    Text(appointment.phoneNumber)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(spacing: 3) {
                    Text("STT")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Text(appointment.queueNumberText)
                        .font(.title.bold())
                        .foregroundStyle(blue)
                }
            }

            Divider()

            Label(
                appointment.date.formatted(
                    .dateTime
                        .day()
                        .month()
                        .year()
                        .locale(Locale(identifier: "vi_VN"))
                ),
                systemImage: "calendar"
            )

            Label(
                "\(appointment.session.label) • \(appointment.session.timeRange)",
                systemImage: "clock"
            )

            HStack {
                statusBadge(appointment.status)

                Spacer()

                Text("Chi tiết lịch khám")
                    .font(.caption.bold())
                    .foregroundStyle(blue)

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(blue)
            }
        }
        .font(.subheadline)
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func statusBadge(
        _ status: AppointmentStatus
    ) -> some View {
        let color: Color

        switch status {
        case .pending:
            color = .orange
        case .confirmed:
            color = .blue
        case .completed:
            color = .green
        case .cancelled:
            color = .red
        }

        return Text(status.label)
            .font(.caption.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                color.opacity(0.1),
                in: Capsule()
            )
    }

    // MARK: - Firebase

    @MainActor
    private func loadAppointments() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            appointments = try await service.fetchAppointments()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
