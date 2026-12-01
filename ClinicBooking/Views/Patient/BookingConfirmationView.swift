
import SwiftUI
import FirebaseAuth

struct BookingConfirmationView: View {

    let doctor: Doctor
    let date: Date
    let session: AppointmentSession

    @Environment(\.dismiss) private var dismiss
    @Environment(PatientNavigation.self) private var patientNavigation

    @State private var phoneNumber = ""
    @State private var store = AppointmentStore()
    @State private var queueNumber: Int?
    @State private var errorMessage: String?
    @State private var isSubmitting = false

    private let blue = Color(
        red: 0.02,
        green: 0.51,
        blue: 0.98
    )

    // MARK: - Kiểm tra số điện thoại Việt Nam

    private func isValidPhoneNumber(_ phone: String) -> Bool {
        let pattern = #"^0(?:3[2-9]|5[689]|7[06789]|8[1-9]|9[0-9])[0-9]{7}$"#

        return phone.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }

    private var isPhoneValid: Bool {
        isValidPhoneNumber(phoneNumber)
    }

    // MARK: - Định dạng ngày

    private var vietnamDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: date)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if let queueNumber {
                    successContent(queueNumber: queueNumber)
                } else {
                    confirmationContent
                }
            }
            .navigationTitle(
                queueNumber == nil
                    ? "Xác nhận đặt lịch"
                    : "Đặt lịch thành công"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                    .disabled(isSubmitting)
                }
            }
        }
        .interactiveDismissDisabled(isSubmitting)
    }

    // MARK: - Nội dung xác nhận

    private var confirmationContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {

                Label(
                    "Thông tin lịch khám",
                    systemImage: "calendar.badge.clock"
                )
                .font(.title3.bold())
                .foregroundStyle(blue)

                VStack(alignment: .leading, spacing: 16) {
                    infoRow("Bác sĩ", doctor.name)
                    infoRow("Chuyên khoa", doctor.specialty)
                    infoRow("Ngày khám", vietnamDate)
                    infoRow("Ca khám", session.label)
                    infoRow("Thời gian", session.timeRange)

                    Divider()

                    infoRow(
                        "Giá khám",
                        doctor.formattedConsultationFee
                    )

                    Text("Giá khám chưa bao gồm các dịch vụ y tế phát sinh.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(18)
                .background(
                    .white,
                    in: RoundedRectangle(cornerRadius: 18)
                )

                // MARK: Số điện thoại

                VStack(alignment: .leading, spacing: 10) {

                    Text("Số điện thoại liên hệ")
                        .font(.headline)

                    TextField(
                        "Nhập số điện thoại (10 chữ số)",
                        text: $phoneNumber
                    )
                    .keyboardType(.numberPad)
                    .textContentType(.telephoneNumber)
                    .onChange(of: phoneNumber) { _, newValue in
                        let filtered = String(
                            newValue
                                .filter { $0 >= "0" && $0 <= "9" }
                                .prefix(10)
                        )

                        if phoneNumber != filtered {
                            phoneNumber = filtered
                        }

                        errorMessage = nil
                    }
                    .padding(16)
                    .background(
                        .white,
                        in: RoundedRectangle(cornerRadius: 14)
                    )

                    if !phoneNumber.isEmpty {
                        if isPhoneValid {
                            Label(
                                "Số điện thoại đúng định dạng",
                                systemImage: "checkmark.circle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(.green)
                        } else {
                            Label(
                                "Vui lòng nhập số di động Việt Nam hợp lệ gồm 10 chữ số.",
                                systemImage: "exclamationmark.circle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(.red)
                        }
                    }
                }

                // MARK: Thông tin số thứ tự

                Label {
                    Text(
                        "Hệ thống sẽ tự động cấp số thứ tự từ 01 đến 20. Số thứ tự không phải giờ khám chính xác."
                    )
                } icon: {
                    Image(systemName: "info.circle.fill")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                // MARK: Hiển thị lỗi

                if let errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }

                // MARK: Nút xác nhận

                Button {
                    Task {
                        await submitBooking()
                    }
                } label: {
                    HStack {
                        Spacer()

                        if isSubmitting {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Xác nhận đặt lịch")
                                .font(.headline)
                        }

                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(18)
                    .background(
                        blue,
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                }
                .disabled(isSubmitting || !isPhoneValid)
                .opacity(
                    isSubmitting || !isPhoneValid
                        ? 0.6
                        : 1
                )
            }
            .padding(20)
        }
        .background(
            Color(red: 0.96, green: 0.98, blue: 1)
        )
    }

    // MARK: - Màn hình thành công

    private func successContent(
        queueNumber: Int
    ) -> some View {
        ScrollView {
            VStack(spacing: 22) {

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 68))
                    .foregroundStyle(.green)

                Text("Đặt lịch thành công!")
                    .font(.title2.bold())

                Text("SỐ THỨ TỰ KHÁM")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                HStack(
                    alignment: .firstTextBaseline,
                    spacing: 5
                ) {
                    Text(
                        String(format: "%02d", queueNumber)
                    )
                    .font(
                        .system(size: 74, weight: .bold)
                    )
                    .foregroundStyle(blue)

                    Text("/ 20")
                        .font(.title2.bold())
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 16) {
                    infoRow("Bác sĩ", doctor.name)
                    infoRow("Ngày khám", vietnamDate)
                    infoRow("Ca khám", session.label)
                    infoRow("Thời gian", session.timeRange)
                    infoRow("Trạng thái", "Chờ xác nhận")
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(
                    .white,
                    in: RoundedRectangle(cornerRadius: 18)
                )

                Text(
                    "Vui lòng đến trước giờ bắt đầu ca khám 15 phút."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

                VStack(spacing: 12) {

                    Button {
                        patientNavigation.navigate(to: 1)
                    } label: {
                        Label(
                            "Xem lịch hẹn của tôi",
                            systemImage: "calendar.badge.clock"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(18)
                        .foregroundStyle(.white)
                        .background(
                            blue,
                            in: RoundedRectangle(cornerRadius: 16)
                        )
                    }

                    Button {
                        patientNavigation.navigate(to: 0)
                    } label: {
                        Label(
                            "Quay về trang chủ",
                            systemImage: "house.fill"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(18)
                        .foregroundStyle(blue)
                        .background(
                            blue.opacity(0.1),
                            in: RoundedRectangle(cornerRadius: 16)
                        )
                    }
                }
            }
            .padding(20)
        }
        .background(
            Color(red: 0.96, green: 0.98, blue: 1)
        )
    }

    // MARK: - Dòng thông tin

    private func infoRow(
        _ title: String,
        _ value: String
    ) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    // MARK: - Xác nhận đặt lịch

    @MainActor
    private func submitBooking() async {

        guard !isSubmitting else { return }

        errorMessage = nil

        guard let patientId = Auth.auth().currentUser?.uid else {
            errorMessage = "Vui lòng đăng nhập trước khi đặt lịch."
            return
        }

        let phone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !phone.isEmpty else {
            errorMessage = "Vui lòng nhập số điện thoại."
            return
        }

        guard isValidPhoneNumber(phone) else {
            errorMessage = "Số điện thoại không hợp lệ. Vui lòng nhập đúng số di động Việt Nam gồm 10 chữ số."
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let number = try await store.bookWithQueue(
                doctor: doctor,
                date: date,
                session: session,
                patientId: patientId,
                phoneNumber: phone
            )

            queueNumber = number

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
