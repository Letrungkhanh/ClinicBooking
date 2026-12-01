import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct VaccinationPackageProgressView: View {

    let bookingId: String

    @State private var packageName = ""
    @State private var patientName = ""
    @State private var clinicName = ""
    @State private var paymentStatus = ""
    @State private var bookingStatus = ""

    @State private var doses: [Dose] = []
    @State private var isLoading = true
    @State private var errorMessage = ""

    private let blue = Color(
        red: 0.04,
        green: 0.49,
        blue: 0.96
    )

    // MARK: - Dữ liệu từng mũi tiêm

    private struct Dose: Identifiable {

        let id: String
        let vaccineName: String
        let doseNumber: Int
        let offsetDays: Int
        let status: String

        let plannedAt: Date?
        let scheduledAt: Date?
        let administeredAt: Date?

        var statusTitle: String {

            switch status {

            case "completed":
                return "Đã tiêm"

            case "scheduled":
                return "Đã xếp lịch"

            case "postponed":
                return "Đã hoãn"

            case "cancelled":
                return "Đã hủy"

            default:
                return "Chưa xếp lịch"
            }
        }

        var color: Color {

            switch status {

            case "completed":
                return .green

            case "scheduled":
                return .blue

            case "postponed":
                return .orange

            case "cancelled":
                return .red

            default:
                return .gray
            }
        }

        var icon: String {

            switch status {

            case "completed":
                return "checkmark.circle.fill"

            case "scheduled":
                return "calendar.circle.fill"

            case "postponed":
                return "clock.arrow.circlepath"

            case "cancelled":
                return "xmark.circle.fill"

            default:
                return "circle.dashed"
            }
        }
    }

    // MARK: - Tính toán tiến độ

    private var completedCount: Int {

        doses.filter {
            $0.status == "completed"
        }.count
    }

    private var remainingCount: Int {

        doses.filter {
            $0.status != "completed" &&
            $0.status != "cancelled"
        }.count
    }

    private var progress: Double {

        guard !doses.isEmpty else {
            return 0
        }

        return Double(completedCount) /
            Double(doses.count)
    }

    private var nextDose: Dose? {

        doses.filter {

            $0.status == "scheduled" &&
            $0.scheduledAt != nil

        }
        .sorted {

            ($0.scheduledAt ?? .distantFuture) <
            ($1.scheduledAt ?? .distantFuture)

        }
        .first
    }

    // MARK: - Giao diện chính

    var body: some View {

        ScrollView {

            VStack(spacing: 20) {

                if isLoading {

                    ProgressView("Đang tải liệu trình...")
                        .padding(40)

                } else if !errorMessage.isEmpty {

                    errorSection

                } else {

                    progressHeader

                    nextDoseSection

                    timelineSection

                    informationSection
                }
            }
            .padding(16)
        }
        .background(
            Color(uiColor: .systemGroupedBackground)
        )
        .navigationTitle("Liệu trình tiêm chủng")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {

            ToolbarItem(placement: .topBarTrailing) {

                Button {

                    Task {
                        await loadProgress()
                    }

                } label: {

                    Image(systemName: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .task(id: bookingId) {

            await loadProgress()
        }
        .refreshable {

            await loadProgress()
        }
    }

    // MARK: - Tổng quan tiến độ

    private var progressHeader: some View {

        VStack(alignment: .leading, spacing: 18) {

            HStack(alignment: .top) {

                VStack(alignment: .leading, spacing: 8) {

                    Text(packageName)
                        .font(.title2.bold())

                    Label(
                        patientName,
                        systemImage: "person.fill"
                    )
                    .font(.subheadline)

                    Label(
                        clinicName,
                        systemImage: "cross.case.fill"
                    )
                    .font(.caption)
                }

                Spacer()

                Image(systemName: "syringe.fill")
                    .font(.system(size: 32))
            }

            Divider()
                .overlay(.white.opacity(0.3))

            Text("Tiến độ liệu trình")
                .font(.subheadline)

            HStack(alignment: .firstTextBaseline) {

                Text("\(completedCount)/\(doses.count) mũi")
                    .font(.system(size: 32, weight: .bold))

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.title2.bold())
            }

            ProgressView(value: progress)
                .tint(.white)
                .scaleEffect(
                    x: 1,
                    y: 1.8,
                    anchor: .center
                )

            HStack(spacing: 10) {

                statCard(
                    value: completedCount,
                    title: "Đã tiêm"
                )

                statCard(
                    value: remainingCount,
                    title: "Còn lại"
                )

                statCard(
                    value: doses.count,
                    title: "Tổng số mũi"
                )
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .background {

            LinearGradient(
                colors: [
                    blue,
                    Color.cyan
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(
            RoundedRectangle(cornerRadius: 22)
        )
    }

    private func statCard(
        value: Int,
        title: String
    ) -> some View {

        VStack(spacing: 8) {

            Text("\(value)")
                .font(.title2.bold())

            Text(title)
                .font(.caption)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(.white.opacity(0.18))
        .clipShape(
            RoundedRectangle(cornerRadius: 12)
        )
    }

    // MARK: - Lịch tiêm tiếp theo

    private var nextDoseSection: some View {

        VStack(alignment: .leading, spacing: 14) {

            Label(
                "Lịch tiêm tiếp theo",
                systemImage: "calendar.badge.clock"
            )
            .font(.headline)
            .foregroundStyle(blue)

            Divider()

            if bookingStatus == "cancelled" {

                Text("Gói tiêm đã bị hủy.")
                    .foregroundStyle(.secondary)

            } else if !doses.isEmpty &&
                        completedCount == doses.count {

                Label(
                    "Bạn đã hoàn thành toàn bộ liệu trình!",
                    systemImage: "checkmark.seal.fill"
                )
                .font(.headline)
                .foregroundStyle(.green)

            } else if let dose = nextDose {

                Text(
                    "\(dose.vaccineName) – Mũi \(dose.doseNumber)"
                )
                .font(.headline)

                if let date = dose.scheduledAt {

                    Label(
                        formatDate(date),
                        systemImage: "clock.fill"
                    )
                    .font(.subheadline.bold())
                    .foregroundStyle(blue)

                    if date < Date() {

                        Text(
                            "Lịch hẹn đã qua. Vui lòng liên hệ phòng khám để kiểm tra."
                        )
                        .font(.footnote)
                        .foregroundStyle(.orange)

                    } else {

                        Text("Đã được phòng khám xếp lịch.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

            } else {

                Label(
                    "Chưa có lịch tiêm được xác nhận",
                    systemImage: "clock"
                )
                .font(.subheadline.bold())
                .foregroundStyle(.orange)

                Text(
                    "Phòng khám sẽ cập nhật lịch tiêm phù hợp cho bạn."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(18)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Lộ trình từng mũi

    private var timelineSection: some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("Lộ trình tiêm chủng")
                .font(.headline)

            ForEach(doses) { dose in

                HStack(alignment: .top, spacing: 12) {

                    VStack(spacing: 5) {

                        Image(systemName: dose.icon)
                            .font(.system(size: 25))
                            .foregroundStyle(dose.color)

                        if dose.id != doses.last?.id {

                            Rectangle()
                                .fill(
                                    dose.status == "completed"
                                    ? Color.green.opacity(0.5)
                                    : Color.gray.opacity(0.25)
                                )
                                .frame(width: 2)
                                .frame(maxHeight: .infinity)
                        }
                    }
                    .frame(width: 30)

                    doseCard(dose)
                }
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
            }
        }
    }

    private func doseCard(
        _ dose: Dose
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack(alignment: .top) {

                VStack(alignment: .leading, spacing: 5) {

                    Text(dose.vaccineName)
                        .font(.headline)

                    Text("Mũi \(dose.doseNumber)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 4)

                Text(dose.statusTitle)
                    .font(.caption.bold())
                    .foregroundStyle(dose.color)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(
                        dose.color.opacity(0.1)
                    )
                    .clipShape(Capsule())
            }

            Divider()

            if let date = dose.administeredAt {

                dateRow(
                    icon: "checkmark.seal.fill",
                    title: "Ngày đã tiêm",
                    value: formatDate(date),
                    color: .green
                )
            }

            if let date = dose.scheduledAt {

                dateRow(
                    icon: "calendar",
                    title: "Lịch hẹn",
                    value: formatDate(date),
                    color: blue
                )
            }

            if let date = dose.plannedAt {

                dateRow(
                    icon: "clock",
                    title: "Ngày dự kiến",
                    value: formatDate(date),
                    color: .secondary
                )

            } else if dose.status == "planned" {

                dateRow(
                    icon: "calendar",
                    title: "Mốc dự kiến",
                    value: "Ngày thứ \(dose.offsetDays + 1) của liệu trình",
                    color: .secondary
                )
            }

            if dose.status == "completed" {

                Label(
                    "Đã ghi nhận hoàn thành mũi tiêm",
                    systemImage: "checkmark.circle"
                )
                .font(.caption)
                .foregroundStyle(.green)

            } else if dose.status == "planned" {

                Text("Chờ phòng khám bố trí lịch tiêm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

            } else if dose.status == "postponed" {

                Text("Chờ phòng khám cập nhật lịch mới.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(16)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
        .overlay {

            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    dose.color.opacity(0.2),
                    lineWidth: 1
                )
        }
    }

    private func dateRow(
        icon: String,
        title: String,
        value: String,
        color: Color
    ) -> some View {

        HStack(alignment: .top, spacing: 10) {

            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(value)
                    .font(.subheadline.weight(.medium))
            }
        }
    }

    // MARK: - Thông tin đăng ký

    private var informationSection: some View {

        VStack(alignment: .leading, spacing: 14) {

            Text("Thông tin đăng ký")
                .font(.headline)

            Divider()

            LabeledContent(
                "Người được tiêm",
                value: patientName
            )

            LabeledContent(
                "Phòng khám",
                value: clinicName
            )

            LabeledContent(
                "Trạng thái gói",
                value:
                    VaccinationPackageBookingStatus(
                        rawValue: bookingStatus
                    )?.label ?? bookingStatus
            )

            LabeledContent(
                "Thanh toán",
                value:
                    VaccinationPaymentStatus(
                        rawValue: paymentStatus
                    )?.label ?? paymentStatus
            )

            Divider()

            Text(
                "Lộ trình dự kiến có thể được điều chỉnh theo đánh giá của nhân viên y tế. Chỉ lịch hẹn đã xác nhận mới là lịch tiêm chính thức."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .padding(18)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Hiển thị lỗi

    private var errorSection: some View {

        VStack(spacing: 15) {

            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 45))
                .foregroundStyle(.orange)

            Text(errorMessage)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button("Tải lại") {

                Task {
                    await loadProgress()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(30)
    }

    // MARK: - Định dạng ngày giờ

    private func formatDate(
        _ date: Date
    ) -> String {

        let formatter = DateFormatter()

        formatter.locale = Locale(
            identifier: "vi_VN"
        )

        formatter.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )

        formatter.dateFormat = "HH:mm - dd/MM/yyyy"

        return formatter.string(from: date)
    }

    // MARK: - Đọc dữ liệu Firebase

    @MainActor
    private func loadProgress() async {

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        guard let uid = Auth.auth().currentUser?.uid else {

            doses = []
            errorMessage = "Bạn chưa đăng nhập."
            return
        }

        guard !bookingId.isEmpty,
              !bookingId.contains("/") else {

            errorMessage = "Mã đăng ký không hợp lệ."
            return
        }

        do {

            let snapshot = try await Firestore.firestore()
                .collection("vaccinationPackageBookings")
                .document(bookingId)
                .getDocument(source: .server)

            guard Auth.auth().currentUser?.uid == uid,

                  let data = snapshot.data(),

                  data["patientId"] as? String == uid else {

                doses = []

                errorMessage =
                    "Không tìm thấy liệu trình của bạn."

                return
            }

            guard let rawDoses =
                    data["doses"] as? [[String: Any]],

                  let totalDoses =
                    data["totalDoses"] as? Int,

                  totalDoses > 0,

                  rawDoses.count == totalDoses else {

                doses = []
                errorMessage = "Dữ liệu liệu trình không hợp lệ."
                return
            }

            let parsedDoses = rawDoses.compactMap {
                item -> Dose? in

                guard let id = item["id"] as? String,

                      let vaccineName =
                        item["vaccineName"] as? String,

                      let doseNumber =
                        item["doseNumber"] as? Int,

                      let offsetDays =
                        item["offsetDays"] as? Int,

                      let status =
                        item["status"] as? String,

                      doseNumber > 0,

                      offsetDays >= 0,

                      [
                        "planned",
                        "scheduled",
                        "completed",
                        "postponed",
                        "cancelled"
                      ].contains(status) else {

                    return nil
                }

                return Dose(

                    id: id,

                    vaccineName: vaccineName,

                    doseNumber: doseNumber,

                    offsetDays: offsetDays,

                    status: status,

                    plannedAt:
                        (item["plannedAt"] as? Timestamp)?
                        .dateValue(),

                    scheduledAt:
                        (item["scheduledAt"] as? Timestamp)?
                        .dateValue(),

                    administeredAt:
                        (item["administeredAt"] as? Timestamp)?
                        .dateValue()
                )
            }

            guard parsedDoses.count == totalDoses,

                  Set(parsedDoses.map(\.id)).count
                    == totalDoses else {

                doses = []
                errorMessage = "Thông tin mũi tiêm không hợp lệ."
                return
            }

            packageName =
                data["packageName"] as? String ?? ""

            patientName =
                data["patientName"] as? String ?? ""

            clinicName =
                data["clinicName"] as? String ?? ""

            paymentStatus =
                data["paymentStatus"] as? String ?? ""

            bookingStatus =
                data["status"] as? String ?? ""

            doses = parsedDoses.sorted {

                if $0.offsetDays != $1.offsetDays {

                    return $0.offsetDays < $1.offsetDays
                }

                if $0.vaccineName != $1.vaccineName {

                    return $0.vaccineName < $1.vaccineName
                }

                if $0.doseNumber != $1.doseNumber {

                    return $0.doseNumber < $1.doseNumber
                }

                return $0.id < $1.id
            }

        } catch {

            doses = []
            errorMessage = error.localizedDescription
        }
    }
}
