import Foundation

// MARK: - Trạng thái đăng ký tiêm

enum VaccinationBookingStatus: String, CaseIterable, Identifiable {

    case pending
    case confirmed
    case cancelled
    case completed
    case noShow

    var id: String { rawValue }

    var label: String {
        switch self {
        case .pending:
            return "Chờ xác nhận"
        case .confirmed:
            return "Đã xác nhận"
        case .cancelled:
            return "Đã hủy"
        case .completed:
            return "Đã tiêm"
        case .noShow:
            return "Không đến"
        }
    }
}

// MARK: - Trạng thái thanh toán

enum VaccinationPaymentStatus: String, CaseIterable, Identifiable {

    case unpaid
    case pendingVerification
    case paid
    case refundPending
    case refunded

    var id: String { rawValue }

    var label: String {
        switch self {
        case .unpaid:
            return "Chưa thanh toán"
        case .pendingVerification:
            return "Chờ xác minh thanh toán"
        case .paid:
            return "Đã thanh toán"
        case .refundPending:
            return "Chờ hoàn tiền"
        case .refunded:
            return "Đã hoàn tiền"
        }
    }
}

// MARK: - Đăng ký tiêm chủng

struct VaccinationBooking: Identifiable {

    let id: String

    var scheduleId: String

    var vaccineId: String
    var vaccineName: String

    var clinicId: String
    var clinicName: String

    var patientId: String
    var patientName: String
    var phoneNumber: String
    var recipient: VaccinationRecipient? = nil

    var scheduledAt: Date

    var status: VaccinationBookingStatus = .pending

    var note: String = ""

    var createdAt: Date = Date()

    var cancelledAt: Date? = nil

    // MARK: - Thông tin thanh toán

    var amount: Int? = nil

    var currency: String = "VND"

    var paymentStatus: VaccinationPaymentStatus? = nil

    var paymentMethod: String? = nil

    var paymentCode: String? = nil

    var paymentSubmittedAt: Date? = nil

    var paidAt: Date? = nil

    var paymentTestMode: Bool = true

    // MARK: - Helpers

    var formattedAmount: String {

        guard let amount else {
            return "Chưa cập nhật"
        }

        let formatter = NumberFormatter()

        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "vi_VN")

        let value = formatter.string(
            from: NSNumber(value: amount)
        ) ?? String(amount)

        return "\(value) đ"
    }

    var requiresPayment: Bool {
        status == .pending &&
        paymentStatus == .unpaid
    }

    var isPaymentPending: Bool {
        paymentStatus == .pendingVerification
    }

    var isPaid: Bool {
        paymentStatus == .paid
    }
}
