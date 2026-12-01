//
//  VaccinationRecipient.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/28/26.
//

import Foundation

enum VaccinationRelationship: String, Codable, CaseIterable, Identifiable {
    case myself = "self"
    case child
    case father
    case mother
    case spouse
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .myself: return "Bản thân"
        case .child: return "Con"
        case .father: return "Bố"
        case .mother: return "Mẹ"
        case .spouse: return "Vợ / Chồng"
        case .other: return "Người thân khác"
        }
    }
}

struct VaccinationRecipient: Codable {
    let id: String

    var fullName: String
    var dateOfBirth: Date
    var gender: String
    var relationship: VaccinationRelationship
    var phoneNumber: String
    var healthNote: String

    var isSelf: Bool {
        relationship == .myself
    }
}
