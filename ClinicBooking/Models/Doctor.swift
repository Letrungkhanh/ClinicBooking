//
//  Doctor.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/14/26.
//



import Foundation

struct Doctor: Identifiable {
    let id: String
    let name: String
    let specialty: String

    // UID tài khoản tương ứng trong users
    var userId: String = ""

    var clinicId: String = ""
    var departmentId: String = ""
    var experienceYears: Int = 0
    var qualification: String = ""
    var biography: String = ""
    var imageURL: String = ""
    var active: Bool = true
    var consultationFee: Int? = nil

    var formattedConsultationFee: String {
        guard let consultationFee,
              consultationFee > 0 else {
            return "Chưa cập nhật"
        }

        return consultationFee.formatted(
            .number.locale(Locale(identifier: "vi_VN"))
        ) + " đ"
    }
}
