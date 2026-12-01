//
//  VaccinationRecord.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/16/26.
//


import Foundation

// MARK: - Hồ sơ tiêm chủng

struct VaccinationRecord: Identifiable {

    let id: String

    // Liên kết đăng ký
    var bookingId: String

    // Thông tin bệnh nhân
    var patientId: String

    // Thông tin vắc-xin
    var vaccineId: String
    var vaccineName: String

    // Số thứ tự mũi tiêm
    var doseNumber: Int

    // Thời gian tiêm thực tế
    var vaccinationDate: Date

    // Phòng khám
    var clinicId: String
    var clinicName: String

    // Người thực hiện và xác nhận
    var administeredById: String
    var administeredByName: String

    // Thông tin lô vắc-xin
    var batchNumber: String = ""

    // Ngày tiêm tiếp theo nếu được chuyên môn xác định
    var nextDoseDate: Date? = nil

    // Ghi chú chuyên môn
    var notes: String = ""

    // Thời gian ghi nhận
    var createdAt: Date = Date()
}
