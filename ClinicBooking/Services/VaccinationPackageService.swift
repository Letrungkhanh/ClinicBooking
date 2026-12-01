import Foundation
import FirebaseFirestore

struct VaccinationPackageListing: Identifiable {

    var id: String { package.id }

    let package: VaccinationPackage
    let clinicName: String
}

final class VaccinationPackageService {

    private let db = Firestore.firestore()

    func fetchActivePackages() async throws
        -> [VaccinationPackageListing] {

        let snapshot = try await db
            .collection("vaccinationPackages")
            .whereField("isActive", isEqualTo: true)
            .getDocuments(source: .server)

        var result: [VaccinationPackageListing] = []

        var clinicNames: [String: String] = [:]
        var inactiveClinics = Set<String>()

        for document in snapshot.documents {

            guard var package = try? document.data(
                as: VaccinationPackage.self
            ) else {
                continue
            }

            package.id = document.documentID

            guard package.isValid else {
                continue
            }

            if inactiveClinics.contains(package.clinicId) {
                continue
            }

            let clinicName: String

            if let cachedName = clinicNames[package.clinicId] {

                clinicName = cachedName

            } else {

                let clinic = try await db
                    .collection("clinics")
                    .document(package.clinicId)
                    .getDocument(source: .server)

                guard let data = clinic.data(),
                      data["isActive"] as? Bool == true,
                      let name = data["name"] as? String,
                      !name.isEmpty else {

                    inactiveClinics.insert(package.clinicId)
                    continue
                }

                clinicNames[package.clinicId] = name
                clinicName = name
            }

            result.append(
                VaccinationPackageListing(
                    package: package,
                    clinicName: clinicName
                )
            )
        }

        return result.sorted {
            $0.package.name.localizedStandardCompare(
                $1.package.name
            ) == .orderedAscending
        }
    }
}
