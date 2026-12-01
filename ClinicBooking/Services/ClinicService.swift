//
//  ClinicService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/17/26.
//

import Foundation
import FirebaseFirestore

final class ClinicService {

    private let db = Firestore.firestore()

    func fetchClinics() async throws -> [Clinic] {

        let snapshot = try await db
            .collection("clinics")
            .getDocuments()

        let clinics = snapshot.documents.compactMap { doc -> Clinic? in

            let data = doc.data()

            guard let name = data["name"] as? String,
                  let address = data["address"] as? String
            else {
                return nil
            }

            return Clinic(
                id: doc.documentID,
                name: name,
                address: address,
                description: data["description"] as? String ?? "",
                phone: data["phone"] as? String ?? "",
                imageURL: data["imageURL"] as? String ?? "",
                latitude: data["latitude"] as?Double ?? 0,
                longitude: data["longitude"] as?Double ?? 0
            )
        }

        return clinics.sorted {
            $0.name.localizedCompare($1.name) == .orderedAscending
        }
    }
}

