
import SwiftUI
import Combine
import FirebaseAuth

struct BookingView: View {

    let doctor: Doctor

    @State private var selectedDate = Date()
    @State private var selectedSession: AppointmentSession = .morning
    @State private var currentTime = Date()
    @State private var showNextStep = false

    // MARK: - Dữ liệu ngày không nhận lịch

    @State private var store = AppointmentStore()

    @State private var unavailableSlots: [DoctorUnavailableSlot] = []

    @State private var isLoadingAvailability = false
    @State private var hasLoadedAvailability = false
    @State private var availabilityError: String?

    // Phải đặt trước giờ bắt đầu ca ít nhất 30 phút

    private let bookingLeadTime: TimeInterval = 30 * 60

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    // MARK: - Múi giờ Việt Nam

    private var calendar: Calendar {

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )!

        return calendar
    }

    // MARK: - Thời gian bắt đầu ca khám

    private func sessionStart(
        on date: Date,
        session: AppointmentSession
    ) -> Date {

        calendar.date(
            bySettingHour: session.startHour,
            minute: 0,
            second: 0,
            of: date
        ) ?? date
    }

    // MARK: - Kiểm tra bác sĩ nghỉ theo ca

    private func isDoctorUnavailable(
        date: Date,
        session: AppointmentSession
    ) -> Bool {

        unavailableSlots.contains { slot in

            calendar.isDate(
                slot.date,
                inSameDayAs: date
            ) && (
                slot.session == .fullDay ||
                slot.session.rawValue == session.rawValue
            )
        }
    }

    // MARK: - Kiểm tra nghỉ cả ngày

    private func isFullDayUnavailable(
        _ date: Date
    ) -> Bool {

        isDoctorUnavailable(
            date: date,
            session: .morning
        ) &&
        isDoctorUnavailable(
            date: date,
            session: .afternoon
        )
    }

    // MARK: - Kiểm tra ca khám hợp lệ

    private func canBook(
        date: Date,
        session: AppointmentSession,
        at time: Date? = nil
    ) -> Bool {

        guard hasLoadedAvailability,
              availabilityError == nil,
              !isLoadingAvailability,
              doctor.active else {

            return false
        }

        guard !isDoctorUnavailable(
            date: date,
            session: session
        ) else {

            return false
        }

        let start = sessionStart(
            on: date,
            session: session
        )

        let now = time ?? currentTime

        return now.addingTimeInterval(
            bookingLeadTime
        ) <= start
    }

    // MARK: - Danh sách 14 ngày khám

    private var availableDates: [Date] {

        let today = calendar.startOfDay(
            for: currentTime
        )

        return (0..<14).compactMap { offset in

            calendar.date(
                byAdding: .day,
                value: offset,
                to: today
            )
        }
    }

    // MARK: - Tải ngày không nhận lịch

    @MainActor
    private func loadDoctorAvailability() async {

        guard !isLoadingAvailability else {
            return
        }

        isLoadingAvailability = true
        availabilityError = nil

        defer {

            isLoadingAvailability = false

            refreshBookingAvailability()
        }

        do {

            unavailableSlots = try await store
                .fetchUnavailableSlots(
                    doctorId: doctor.id
                )

            hasLoadedAvailability = true

        } catch {

            hasLoadedAvailability = false

            availabilityError =
                "Không thể tải lịch làm việc của bác sĩ. Vui lòng thử lại."
        }
    }

    // MARK: - Tự động cập nhật ngày và ca

    private func refreshBookingAvailability() {

        guard let firstDate = availableDates.first else {
            return
        }

        let dateIsAvailable = availableDates.contains {

            calendar.isDate(
                $0,
                inSameDayAs: selectedDate
            )
        }

        if !dateIsAvailable {

            selectedDate = firstDate
        }

        if !canBook(
            date: selectedDate,
            session: selectedSession
        ) {

            if canBook(
                date: selectedDate,
                session: .morning
            ) {

                selectedSession = .morning

            } else if canBook(
                date: selectedDate,
                session: .afternoon
            ) {

                selectedSession = .afternoon
            }
        }
    }

    // MARK: - Body

    var body: some View {

        ScrollView(showsIndicators: false) {

            VStack(alignment: .leading, spacing: 24) {

                doctorCard

                dateSection

                availabilityStatus

                sessionSection

                informationCard
            }
            .padding(18)
            .padding(.bottom, 16)
        }
        .background(background)
        .navigationTitle("Đặt lịch khám")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {

            continueButton
        }
        .task {

            currentTime = Date()

            await loadDoctorAvailability()
        }
        .refreshable {

            currentTime = Date()

            await loadDoctorAvailability()
        }
        .onReceive(
            Timer.publish(
                every: 30,
                on: .main,
                in: .common
            ).autoconnect()
        ) { now in

            currentTime = now

            guard !showNextStep else {
                return
            }

            Task {

                await loadDoctorAvailability()
            }
        }
        .sheet(
            isPresented: $showNextStep,
            onDismiss: {

                Task {

                    currentTime = Date()

                    await loadDoctorAvailability()
                }
            }
        ) {

            BookingConfirmationView(
                doctor: doctor,
                date: selectedDate,
                session: selectedSession
            )
        }
    }

    // MARK: - Doctor Card

    private var doctorCard: some View {

        HStack(spacing: 15) {

            doctorImage

            VStack(alignment: .leading, spacing: 8) {

                Text(doctor.name)
                    .font(.headline)

                ReviewRatingBadge(
                    targetId: doctor.id,
                    targetType: .doctor
                )

                Text(doctor.specialty)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        blue.opacity(0.1),
                        in: Capsule()
                    )

                if !doctor.qualification.isEmpty {

                    Label(
                        doctor.qualification,
                        systemImage: "graduationcap.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if doctor.experienceYears > 0 {

                    Label(
                        "\(doctor.experienceYears) năm kinh nghiệm",
                        systemImage: "briefcase.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private var doctorImage: some View {

        Group {

            if !doctor.imageURL.isEmpty,
               UIImage(named: doctor.imageURL) != nil {

                Image(doctor.imageURL)
                    .resizable()
                    .scaledToFill()

            } else {

                Image(
                    systemName: "person.crop.square.fill"
                )
                .resizable()
                .scaledToFit()
                .foregroundStyle(blue)
                .padding(12)
                .background(blue.opacity(0.08))
            }
        }
        .frame(width: 95, height: 110)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - Date Section

    private var dateSection: some View {

        VStack(alignment: .leading, spacing: 15) {

            sectionTitle(
                "Chọn ngày khám",
                icon: "calendar"
            )

            ScrollView(
                .horizontal,
                showsIndicators: false
            ) {

                HStack(spacing: 10) {

                    ForEach(
                        availableDates,
                        id: \.self
                    ) { date in

                        dateCard(date)
                    }
                }
            }
        }
    }

    // MARK: - Date Card

    private func dateCard(
        _ date: Date
    ) -> some View {

        let isSelected = calendar.isDate(
            date,
            inSameDayAs: selectedDate
        )

        let isFullDayOff =
            hasLoadedAvailability &&
            isFullDayUnavailable(date)

        let isPartialDayOff =
            hasLoadedAvailability &&
            !isFullDayOff && (
                isDoctorUnavailable(
                    date: date,
                    session: .morning
                ) ||
                isDoctorUnavailable(
                    date: date,
                    session: .afternoon
                )
            )

        return Button {

            selectedDate = date

            refreshBookingAvailability()

        } label: {

            VStack(spacing: 7) {

                Text(vietnameseWeekday(date))
                    .font(.subheadline.bold())

                Text(formatShortDate(date))
                    .font(.caption)

                if isFullDayOff {

                    Text("Nghỉ")
                        .font(.caption2.bold())
                        .foregroundStyle(
                            isSelected
                            ? Color.white
                            : Color.red
                        )

                } else if isPartialDayOff {

                    Text("Nghỉ 1 ca")
                        .font(.caption2.bold())
                        .foregroundStyle(
                            isSelected
                            ? Color.white
                            : Color.orange
                        )

                } else {

                    Text(" ")
                        .font(.caption2)
                }
            }
            .foregroundStyle(
                isSelected ? .white : .primary
            )
            .frame(width: 72, height: 88)
            .background(
                isSelected
                ? blue
                : isFullDayOff
                    ? Color.red.opacity(0.08)
                    : Color.white,
                in: RoundedRectangle(
                    cornerRadius: 15
                )
            )
            .overlay {

                if isFullDayOff && !isSelected {

                    RoundedRectangle(
                        cornerRadius: 15
                    )
                    .stroke(
                        Color.red.opacity(0.25),
                        lineWidth: 1
                    )
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Định dạng ngày

    private func formatShortDate(
        _ date: Date
    ) -> String {

        let formatter = DateFormatter()

        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(
            identifier: "vi_VN"
        )

        formatter.dateFormat = "dd/MM"

        return formatter.string(from: date)
    }

    // MARK: - Hiển thị thứ bằng tiếng Việt

    private func vietnameseWeekday(
        _ date: Date
    ) -> String {

        switch calendar.component(
            .weekday,
            from: date
        ) {

        case 1: return "CN"
        case 2: return "Thứ 2"
        case 3: return "Thứ 3"
        case 4: return "Thứ 4"
        case 5: return "Thứ 5"
        case 6: return "Thứ 6"
        case 7: return "Thứ 7"
        default: return ""
        }
    }

    // MARK: - Trạng thái lịch làm việc

    @ViewBuilder
    private var availabilityStatus: some View {

        if isLoadingAvailability {

            HStack(spacing: 10) {

                ProgressView()

                Text("Đang cập nhật lịch làm việc...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )

        } else if let availabilityError {

            VStack(alignment: .leading, spacing: 10) {

                Label(
                    availabilityError,
                    systemImage: "exclamationmark.triangle"
                )
                .font(.subheadline)
                .foregroundStyle(.red)

                Button("Thử lại") {

                    Task {

                        await loadDoctorAvailability()
                    }
                }
                .font(.subheadline.bold())
                .foregroundStyle(blue)
            }
            .padding(14)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background(
                Color.red.opacity(0.07),
                in: RoundedRectangle(cornerRadius: 14)
            )

        } else if !doctor.active {

            availabilityNotice(
                "Bác sĩ hiện không nhận lịch khám.",
                color: .red
            )

        } else if hasLoadedAvailability {

            if isFullDayUnavailable(selectedDate) {

                availabilityNotice(
                    "Bác sĩ không nhận lịch khám vào ngày này. Vui lòng chọn ngày khác.",
                    color: .red
                )

            } else if isDoctorUnavailable(
                date: selectedDate,
                session: .morning
            ) {

                availabilityNotice(
                    "Bác sĩ không nhận lịch buổi sáng. Bạn có thể chọn ca chiều nếu còn thời gian đặt lịch.",
                    color: .orange
                )

            } else if isDoctorUnavailable(
                date: selectedDate,
                session: .afternoon
            ) {

                availabilityNotice(
                    "Bác sĩ không nhận lịch buổi chiều. Bạn có thể chọn ca sáng nếu còn thời gian đặt lịch.",
                    color: .orange
                )

            } else if !canBook(
                date: selectedDate,
                session: .morning
            ) && !canBook(
                date: selectedDate,
                session: .afternoon
            ) {

                availabilityNotice(
                    "Đã hết thời gian đặt lịch trong ngày. Vui lòng chọn ngày khác.",
                    color: .orange
                )
            }
        }
    }

    private func availabilityNotice(
        _ message: String,
        color: Color
    ) -> some View {

        HStack(alignment: .top, spacing: 10) {

            Image(systemName: "calendar.badge.exclamationmark")
                .font(.title3)

            Text(message)
                .font(.subheadline)

            Spacer(minLength: 0)
        }
        .foregroundStyle(color)
        .padding(14)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            color.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - Session Section

    private var sessionSection: some View {

        VStack(alignment: .leading, spacing: 15) {

            sectionTitle(
                "Chọn ca khám",
                icon: "calendar.badge.clock"
            )

            HStack(spacing: 12) {

                sessionCard(
                    session: .morning,
                    icon: "sun.max.fill",
                    time: AppointmentSession.morning.timeRange
                )

                sessionCard(
                    session: .afternoon,
                    icon: "moon.fill",
                    time: AppointmentSession.afternoon.timeRange
                )
            }
        }
        .padding(14)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Session Card

    private func sessionCard(
        session: AppointmentSession,
        icon: String,
        time: String
    ) -> some View {

        let isUnavailable = isDoctorUnavailable(
            date: selectedDate,
            session: session
        )

        let isAvailable = canBook(
            date: selectedDate,
            session: session
        )

        let isSelected =
            selectedSession == session &&
            isAvailable

        return Button {

            selectedSession = session

        } label: {

            VStack(spacing: 7) {

                Label(
                    session.label,
                    systemImage: isUnavailable
                        ? "lock.fill"
                        : icon
                )
                .font(.subheadline.bold())

                Text(time)
                    .font(.caption2)

                if isUnavailable {

                    Text("Không nhận lịch")
                        .font(.caption2.bold())
                        .foregroundStyle(.red)

                } else if isLoadingAvailability ||
                            !hasLoadedAvailability {

                    Text("Đang kiểm tra")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                } else if !doctor.active {

                    Text("Không nhận lịch")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                } else if !isAvailable {

                    Text("Hết thời gian đặt")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                } else {

                    Text("Có thể đặt lịch")
                        .font(.caption2)
                }
            }
            .foregroundStyle(
                isSelected ? .white : .primary
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(
                isSelected
                ? blue
                : isUnavailable
                    ? Color.red.opacity(0.06)
                    : Color(
                        red: 0.94,
                        green: 0.96,
                        blue: 0.99
                    ),
                in: RoundedRectangle(
                    cornerRadius: 15
                )
            )
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
        .opacity(
            isAvailable || isUnavailable
            ? 1
            : 0.55
        )
    }

    // MARK: - Information

    private var informationCard: some View {

        HStack(alignment: .top, spacing: 12) {

            Image(systemName: "info.circle.fill")
                .font(.title3)
                .foregroundStyle(blue)

            VStack(alignment: .leading, spacing: 8) {

                Text("Thông tin")
                    .font(.headline)
                    .foregroundStyle(blue)

                Text(
                    "Số thứ tự khám sẽ được hệ thống tự động cấp khi bạn đặt lịch thành công. Mỗi ca khám tối đa 20 lượt."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Text(
                    "Vui lòng đặt lịch trước giờ bắt đầu ca ít nhất 30 phút và đến trước giờ khám 15 phút."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            blue.opacity(0.07),
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Continue Button

    private var continueButton: some View {

        let isAvailable = canBook(
            date: selectedDate,
            session: selectedSession
        )

        return VStack(spacing: 0) {

            Button {

                currentTime = Date()

                guard canBook(
                    date: selectedDate,
                    session: selectedSession,
                    at: Date()
                ) else {

                    return
                }

                showNextStep = true

            } label: {

                HStack {

                    Spacer()

                    if isLoadingAvailability {

                        ProgressView()
                            .tint(.white)

                    } else {

                        Text("Tiếp tục đặt lịch")
                            .font(.headline)
                    }

                    Spacer()

                    Image(systemName: "arrow.right")
                }
                .foregroundStyle(.white)
                .padding(18)
                .background(
                    isAvailable
                    ? blue
                    : Color.gray.opacity(0.6),
                    in: RoundedRectangle(
                        cornerRadius: 16
                    )
                )
            }
            .buttonStyle(.plain)
            .disabled(!isAvailable)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }

    // MARK: - Components

    private func sectionTitle(
        _ title: String,
        icon: String
    ) -> some View {

        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(.primary)
            .labelStyle(.titleAndIcon)
    }
}
