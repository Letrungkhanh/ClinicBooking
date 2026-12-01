//
//  VaccinationSchedule.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/16/26.
//



import Foundation

// MARK: - Trạng thái lịch tiêm chủng

enum VaccinationScheduleStatus: String, CaseIterable, Identifiable {

    case draft
    case pendingApproval
    case published
    case rejected
    case cancelled
    case completed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .draft:
            return "Bản nháp"
        case .pendingApproval:
            return "Chờ bác sĩ duyệt"
        case .published:
            return "Đang mở đăng ký"
        case .rejected:
            return "Đã từ chối"
        case .cancelled:
            return "Đã hủy"
        case .completed:
            return "Đã kết thúc"
        }
    }
}

// MARK: - Lịch tiêm chủng

struct VaccinationSchedule: Identifiable {

    let id: String

    // Thông tin vắc-xin
    var vaccineId: String
    var vaccineName: String

    // Thông tin phòng khám
    var clinicId: String
    var clinicName: String

    // Bác sĩ phụ trách
    var doctorId: String
    var doctorName: String

    // Thời gian tổ chức
    var startAt: Date
    var endAt: Date

    // Số lượng đăng ký
    var capacity: Int
    var registeredCount: Int = 0

    // Trạng thái
    var status: VaccinationScheduleStatus = .draft

    // Mô tả chương trình
    var description: String = ""

    // Người tạo lịch
    var createdBy: String
    var createdAt: Date = Date()

    // Thông tin kiểm duyệt
    var reviewedBy: String? = nil
    var reviewedAt: Date? = nil
    var rejectionReason: String? = nil

    // Số chỗ còn lại
    var remainingSlots: Int {
        max(capacity - registeredCount, 0)
    }
}
