
import Foundation

struct Review: Identifiable {
    let id: String

    let appointmentId: String
    let patientId: String
    let clinicId: String
    let doctorId: String

    let doctorRating: Int
    let clinicRating: Int
    let comment: String

    let createdAt: Date
}
//
//  Review.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/21/26.
//

