
import Foundation

// MARK: - Trạng thái lịch hẹn


enum AppointmentStatus: String {
    case pending
    case confirmed
    case completed
    case cancelled

    var label: String {
        switch self {
        case .pending:
            return "Chờ xác nhận"
        case .confirmed:
            return "Đã xác nhận"
        case .completed:
            return "Đã hoàn thành"
        case .cancelled:
            return "Đã hủy"
        }
    }
}


// MARK: - Ca khám

enum AppointmentSession: String, CaseIterable, Identifiable {
    case morning
    case afternoon

    var id: String { rawValue }

    var label: String {
        switch self {
        case .morning:
            return "Buổi sáng"
        case .afternoon:
            return "Buổi chiều"
        }
    }

    var startHour: Int {
        switch self {
        case .morning:
            return 8
        case .afternoon:
            return 14
        }
    }

    var timeRange: String {
        switch self {
        case .morning:
            return "08:00 - 11:00"
        case .afternoon:
            return "14:00 - 17:00"
        }
    }
}

// MARK: - Lịch hẹn

struct Appointment: Identifiable {
    let id: String
    let doctorId: String
    let doctorName: String
    let date: Date

    var status: AppointmentStatus

    // Thông tin phòng khám
    var clinicId: String = ""
    var departmentId: String = ""

    // Thông tin bệnh nhân
    var patientId: String = ""
    var patientName: String = ""
    var phoneNumber: String = ""

    // Thông tin ca khám và số thứ tự
    var queueNumber: Int = 0
    var session: AppointmentSession = .morning

    // Ghi chú
    var note: String = ""

    // Giá khám tại thời điểm đặt lịch
    var consultationFee: Int? = nil

    // Thời gian tạo
    var createdAt: Date = Date()

    // Số thứ tự dạng 01, 02, ... 20
    var queueNumberText: String {
        queueNumber > 0
            ? String(format: "%02d", queueNumber)
            : "--"
    }
}
