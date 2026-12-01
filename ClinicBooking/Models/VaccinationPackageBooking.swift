import Foundation

enum VaccinationPackageBookingStatus: String, Codable {

    case pending
    case confirmed
    case inProgress
    case completed
    case cancelled

    var label: String {

        switch self {
        case .pending:
            return "Chờ xác nhận"
        case .confirmed:
            return "Đã xác nhận"
        case .inProgress:
            return "Đang thực hiện"
        case .completed:
            return "Hoàn thành"
        case .cancelled:
            return "Đã hủy"
        }
    }
}

enum VaccinationPackageDoseStatus: String, Codable {

    case planned
    case scheduled
    case completed
    case postponed
    case cancelled

    var label: String {

        switch self {
        case .planned:
            return "Chưa xếp lịch"
        case .scheduled:
            return "Đã xếp lịch"
        case .completed:
            return "Đã tiêm"
        case .postponed:
            return "Hoãn tiêm"
        case .cancelled:
            return "Đã hủy"
        }
    }
}

struct VaccinationPackageBookingDose: Codable, Identifiable {

    let id: String

    let vaccineId: String
    let vaccineName: String

    let doseNumber: Int
    let offsetDays: Int

    var plannedAt: Date?
    var scheduledAt: Date?
    var administeredAt: Date?

    var bookingId: String?

    var status: VaccinationPackageDoseStatus = .planned
}

struct VaccinationPackageBooking: Identifiable {

    let id: String

    let patientId: String
    let recipient: VaccinationRecipient

    let packageId: String
    let packageRevision: Int
    let packageName: String

    let clinicId: String
    let clinicName: String

    let amount: Int
    let currency: String

    var status: VaccinationPackageBookingStatus

    var paymentStatus: VaccinationPaymentStatus

    var paymentCode: String

    var paymentTestMode: Bool = true

    var doses: [VaccinationPackageBookingDose]

    var createdAt: Date

    var completedDoses: Int {

        doses.filter {
            $0.status == .completed
        }.count
    }

    var progress: Double {

        guard !doses.isEmpty else {
            return 0
        }

        return Double(completedDoses) /
            Double(doses.count)
    }

    var formattedAmount: String {

        VaccinationPackage.formatMoney(amount)
    }
}
