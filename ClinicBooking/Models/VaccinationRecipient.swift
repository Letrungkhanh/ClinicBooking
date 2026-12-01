//
//  VaccinationRecipient.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/28/26.
//

import Foundation
import FirebaseFirestore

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


extension VaccinationRecipient {

    var isValid: Bool {

        let name = fullName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let phone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return !id.isEmpty &&
            name.count >= 2 &&
            name.count <= 150 &&
            dateOfBirth <= Date() &&
            ["male", "female", "other"].contains(gender) &&
            phone.count >= 8 &&
            phone.count <= 20 &&
            healthNote.count <= 1000
    }
}
extension VaccinationRecipient {

    var firestoreData: [String: Any] {

        [
            "id": id,
            "fullName": fullName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            "dateOfBirth": Timestamp(date: dateOfBirth),
            "gender": gender,
            "relationship": relationship.rawValue,
            "phoneNumber": phoneNumber,
            "healthNote": healthNote
        ]
    }
}


extension VaccinationRecipient {

    static func fromFirestore(
        _ data: [String: Any]?
    ) -> VaccinationRecipient? {

        guard
            let data,
            let id = data["id"] as? String,
            let fullName = data["fullName"] as? String,
            let birthday = data["dateOfBirth"] as? Timestamp,
            let gender = data["gender"] as? String,
            let relation = data["relationship"] as? String,
            let relationship = VaccinationRelationship(rawValue: relation),
            let phoneNumber = data["phoneNumber"] as? String
        else {
            return nil
        }

        return VaccinationRecipient(
            id: id,
            fullName: fullName,
            dateOfBirth: birthday.dateValue(),
            gender: gender,
            relationship: relationship,
            phoneNumber: phoneNumber,
            healthNote: data["healthNote"] as? String ?? ""
        )
    }
}
