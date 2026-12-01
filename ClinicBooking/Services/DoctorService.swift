
import Foundation
import FirebaseFirestore

final class DoctorService {

    private let db = Firestore.firestore()

    // MARK: - Lấy danh sách bác sĩ

    func fetchDoctors(
        clinicId: String = "",
        departmentId: String = ""
    ) async throws -> [Doctor] {

        var query: Query = db.collection("doctors")

        if !clinicId.isEmpty {
            query = query.whereField(
                "clinicId",
                isEqualTo: clinicId
            )
        }

        if !departmentId.isEmpty {
            query = query.whereField(
                "departmentId",
                isEqualTo: departmentId
            )
        }

        let snapshot = try await query.getDocuments()

        return snapshot.documents.compactMap { doc in

            guard let doctor = mapDoctor(doc) else {
                return nil
            }

            return doctor.active ? doctor : nil
        }
    }

    // MARK: - Lấy hồ sơ bác sĩ theo UID tài khoản

    func fetchDoctorByUserId(
        userId: String
    ) async throws -> Doctor {

        guard !userId.isEmpty else {
            throw DoctorServiceError.invalidUserId
        }

        let snapshot = try await db
            .collection("doctors")
            .whereField("userId", isEqualTo: userId)
            .limit(to: 2)
            .getDocuments(source: .server)

        guard !snapshot.documents.isEmpty else {
            throw DoctorServiceError.doctorNotFound
        }

        guard snapshot.documents.count == 1 else {
            throw DoctorServiceError.duplicateProfile
        }

        guard
            let document = snapshot.documents.first,
            let doctor = mapDoctor(document)
        else {
            throw DoctorServiceError.invalidProfile
        }

        return doctor
    }

    // MARK: - Chuyển dữ liệu Firebase thành Doctor

    private func mapDoctor(
        _ document: QueryDocumentSnapshot
    ) -> Doctor? {

        let data = document.data()

        guard
            let name = data["name"] as? String,
            let specialty = data["specialty"] as? String
        else {
            return nil
        }

        return Doctor(
            id: document.documentID,
            name: name,
            specialty: specialty,
            userId: data["userId"] as? String ?? "",
            clinicId: data["clinicId"] as? String ?? "",
            departmentId: data["departmentId"] as? String ?? "",
            experienceYears: data["experienceYears"] as? Int ?? 0,
            qualification: data["qualification"] as? String ?? "",
            biography: data["biography"] as? String ?? "",
            imageURL: data["imageURL"] as? String ?? "",
            active: data["active"] as? Bool ?? false,
            consultationFee: data["consultationFee"] as? Int
        )
    }
}

// MARK: - Lỗi hồ sơ bác sĩ

enum DoctorServiceError: LocalizedError {

    case invalidUserId
    case doctorNotFound
    case duplicateProfile
    case invalidProfile

    var errorDescription: String? {
        switch self {

        case .invalidUserId:
            return "Không xác định được tài khoản bác sĩ."

        case .doctorNotFound:
            return "Tài khoản chưa được liên kết với hồ sơ bác sĩ."

        case .duplicateProfile:
            return "Tài khoản đang được liên kết với nhiều hồ sơ bác sĩ."

        case .invalidProfile:
            return "Dữ liệu hồ sơ bác sĩ không hợp lệ."
        }
    }
}
