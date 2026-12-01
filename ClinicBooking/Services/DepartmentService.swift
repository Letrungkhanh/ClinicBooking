//
//  DepartmentService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/18/26.
//


import Foundation
import FirebaseFirestore

final class DepartmentService {

    private let db = Firestore.firestore()

    func fetchDepartments(
        clinicId: String
    ) async throws -> [Department] {

        let snapshot = try await db
            .collection("departments")
            .whereField("clinicId", isEqualTo: clinicId)
            .getDocuments()

        return snapshot.documents.compactMap { doc in
            let data = doc.data()

            guard
                let name = data["name"] as? String
            else {
                return nil
            }

            let active = data["active"] as? Bool ?? true

            guard active else {
                return nil
            }

            return Department(
                id: doc.documentID,
                clinicId: clinicId,
                name: name,
                description: data["description"] as? String ?? "",
                icon: data["icon"] as? String ?? "cross.case",
                active: active
            )
        }
        .sorted {
            $0.name.localizedCompare($1.name) == .orderedAscending
        }
    }
}
