import Foundation

// MARK: - Trạng thái ngày không nhận lịch

enum DoctorLeaveStatus: String, Codable, CaseIterable {
    case active
    case cancelled

    var label: String {
        switch self {
        case .active:
            return "Đang áp dụng"
        case .cancelled:
            return "Đã hủy"
        }
    }
}

// MARK: - Thời gian không nhận lịch

enum DoctorLeaveSession: String, Codable, CaseIterable {
    case morning
    case afternoon
    case fullDay

    var label: String {
        switch self {
        case .morning:
            return "Buổi sáng"
        case .afternoon:
            return "Buổi chiều"
        case .fullDay:
            return "Cả ngày"
        }
    }
}

// MARK: - Ngày không nhận lịch

struct DoctorLeaveRequest: Identifiable, Codable {

    var id: String

    var doctorId: String
    var doctorName: String

    var leaveDate: Date
    var session: DoctorLeaveSession

    var reason: String
    var status: DoctorLeaveStatus

    var createdAt: Date
    var cancelledAt: Date?

    var userId: String = ""
    var dateKey: String = ""
}
