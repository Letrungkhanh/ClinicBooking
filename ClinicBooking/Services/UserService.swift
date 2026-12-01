
import Foundation
import FirebaseAuth
import FirebaseFirestore

final class UserService {

    private var db: Firestore {
        Firestore.firestore()
    }

    // MARK: - Lấy thông tin người dùng

    func getUser(uid: String) async throws -> AppUser {

        let document = try await db.collection("users")
            .document(uid)
            .getDocument()

        guard let data = document.data() else {
            throw UserServiceError.userNotFound
        }

        let roleString = data["role"] as? String ?? "patient"

        var user = AppUser(
            id: document.documentID,
            name: data["name"] as? String ?? "",
            email: data["email"] as? String ?? "",
            role: UserRole(rawValue: roleString) ?? .patient
        )
        user.doctorId = data["doctorId"] as? String ?? ""
        user.phoneNumber = data["phoneNumber"] as? String ?? ""
        user.gender = data["gender"] as? String ?? ""
        user.address = data["address"] as? String ?? ""

        user.dateOfBirth =
            (data["dateOfBirth"] as? Timestamp)?.dateValue()

        user.avatarURL = data["avatarURL"] as? String ?? ""

        user.createdAt =
            (data["createdAt"] as? Timestamp)?.dateValue()

        user.updatedAt =
            (data["updatedAt"] as? Timestamp)?.dateValue()

        return user
    }

    // MARK: - Cập nhật hồ sơ người dùng

    func updateProfile(
        uid: String,
        name: String,
        phoneNumber: String,
        dateOfBirth: Date?,
        gender: String,
        address: String
    ) async throws {
        guard let currentUser = Auth.auth().currentUser,
              currentUser.uid == uid,
              let email = currentUser.email,
              !email.isEmpty else {
            throw UserServiceError.userNotFound
        }

        let userRef = db.collection("users").document(uid)

        // Lấy thông tin tài khoản

        let userSnapshot = try await userRef.getDocument(
            source: .server
        )

        guard let userData = userSnapshot.data() else {
            throw UserServiceError.userNotFound
        }

        let role = userData["role"] as? String ?? "patient"
        let doctorId = userData["doctorId"] as? String ?? ""

        let cleanName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let cleanPhone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanName.isEmpty else {
            throw UserServiceError.invalidName
        }

        // Dữ liệu cập nhật trong users

        var userUpdate: [String: Any] = [
            "name": cleanName,
            "email": email,
            "phoneNumber": cleanPhone,
            "gender": gender,
            "address": address,
            "updatedAt": FieldValue.serverTimestamp()
        ]

        if let dateOfBirth {
            userUpdate["dateOfBirth"] = Timestamp(
                date: dateOfBirth
            )
        } else {
            userUpdate["dateOfBirth"] = FieldValue.delete()
        }

        // Tạo WriteBatch

        let batch = db.batch()

        batch.updateData(
            userUpdate,
            forDocument: userRef
        )

        // MARK: - Đồng bộ thông tin bác sĩ

        if role == "doctor" {

            guard !doctorId.isEmpty else {
                throw UserServiceError.doctorNotLinked
            }

            let doctorRef = db.collection("doctors")
                .document(doctorId)

            let doctorSnapshot = try await doctorRef.getDocument(
                source: .server
            )

            guard let doctorData = doctorSnapshot.data() else {
                throw UserServiceError.doctorNotFound
            }

            // Kiểm tra hồ sơ có thuộc đúng tài khoản không

            guard
                let linkedUserId = doctorData["userId"] as? String,
                linkedUserId == uid
            else {
                throw UserServiceError.invalidDoctorLink
            }

            // Đồng bộ tên và số điện thoại

            // Đồng bộ tên, email và số điện thoại
            batch.updateData([
                "name": cleanName,
                "email": email,
                "phone": cleanPhone,
                "updatedAt": FieldValue.serverTimestamp()
            ], forDocument: doctorRef)
        }

        // Ghi đồng thời các thay đổi

        try await batch.commit()
    }
}

// MARK: - Xử lý lỗi UserService

enum UserServiceError: LocalizedError {

    case userNotFound
    case doctorNotLinked
    case doctorNotFound
    case invalidDoctorLink
    case invalidName

    var errorDescription: String? {

        switch self {

        case .userNotFound:
            return "Không tìm thấy hồ sơ người dùng."

        case .doctorNotLinked:
            return "Tài khoản bác sĩ chưa được liên kết với hồ sơ bác sĩ."

        case .doctorNotFound:
            return "Không tìm thấy hồ sơ bác sĩ trong Firebase."

        case .invalidDoctorLink:
            return "Liên kết giữa tài khoản và hồ sơ bác sĩ không chính xác."

        case .invalidName:
            return "Vui lòng nhập họ và tên."
        }
    }
}
