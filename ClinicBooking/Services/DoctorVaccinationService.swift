
import Foundation
import FirebaseAuth
import FirebaseFirestore

enum DoctorVaccinationError: LocalizedError {
    case loginRequired
    case invalidDoctorAccount
    case scheduleNotFound
    case notAssigned
    case alreadyReviewed
    case invalidDate
    case invalidReason

    var errorDescription: String? {
        switch self {
        case .loginRequired:
            return "Vui lòng đăng nhập."
        case .invalidDoctorAccount:
            return "Tài khoản bác sĩ chưa có doctorId hợp lệ."
        case .scheduleNotFound:
            return "Không tìm thấy lịch tiêm."
        case .notAssigned:
            return "Bạn không được phân công lịch này."
        case .alreadyReviewed:
            return "Lịch tiêm không còn ở trạng thái chờ duyệt."
        case .invalidDate:
            return "Thời gian lịch tiêm không hợp lệ."
        case .invalidReason:
            return "Vui lòng nhập lý do từ chối."
        }
    }
}

final class DoctorVaccinationService {

    private let db = Firestore.firestore()

    // MARK: - Xác định bác sĩ đăng nhập

    private func doctorIdentity() async throws
        -> (uid: String, doctorId: String) {

        guard let user = Auth.auth().currentUser else {
            throw DoctorVaccinationError.loginRequired
        }

        let snapshot = try await db
            .collection("users")
            .document(user.uid)
            .getDocument()

        let data = snapshot.data() ?? [:]

        guard
            data["role"] as? String == "doctor",
            let doctorId = data["doctorId"] as? String,
            !doctorId.isEmpty
        else {
            throw DoctorVaccinationError.invalidDoctorAccount
        }

        return (user.uid, doctorId)
    }

    // MARK: - Lấy lịch tiêm được phân công

    func fetchSchedules() async throws
        -> [VaccinationSchedule] {

        let identity = try await doctorIdentity()

        let snapshot = try await db
            .collection("vaccinationSchedules")
            .whereField(
                "doctorId",
                isEqualTo: identity.doctorId
            )
            .getDocuments()

        return snapshot.documents.compactMap { document in
            let data = document.data()

            guard
                let vaccineId = data["vaccineId"] as? String,
                let vaccineName = data["vaccineName"] as? String,
                let clinicId = data["clinicId"] as? String,
                let clinicName = data["clinicName"] as? String,
                let doctorId = data["doctorId"] as? String,
                let doctorName = data["doctorName"] as? String,
                let start = data["startAt"] as? Timestamp,
                let end = data["endAt"] as? Timestamp,
                let capacity = data["capacity"] as? Int,
                let createdBy = data["createdBy"] as? String,
                let statusText = data["status"] as? String,
                let status = VaccinationScheduleStatus(
                    rawValue: statusText
                )
            else {
                return nil
            }

            return VaccinationSchedule(
                id: document.documentID,
                vaccineId: vaccineId,
                vaccineName: vaccineName,
                clinicId: clinicId,
                clinicName: clinicName,
                doctorId: doctorId,
                doctorName: doctorName,
                startAt: start.dateValue(),
                endAt: end.dateValue(),
                capacity: capacity,
                registeredCount:
                    data["registeredCount"] as? Int ?? 0,
                status: status,
                description:
                    data["description"] as? String ?? "",
                createdBy: createdBy,
                createdAt:
                    (data["createdAt"] as? Timestamp)?
                        .dateValue() ?? Date(),
                reviewedBy: data["reviewedBy"] as? String,
                reviewedAt:
                    (data["reviewedAt"] as? Timestamp)?
                        .dateValue(),
                rejectionReason:
                    data["rejectionReason"] as? String
            )
        }
        .sorted { $0.startAt < $1.startAt }
    }

    // MARK: - Phê duyệt hoặc từ chối

    func reviewSchedule(
        scheduleId: String,
        approve: Bool,
        reason: String = ""
    ) async throws {

        let identity = try await doctorIdentity()

        let trimmedReason = reason.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if !approve && trimmedReason.isEmpty {
            throw DoctorVaccinationError.invalidReason
        }

        let scheduleRef = db
            .collection("vaccinationSchedules")
            .document(scheduleId)

        _ = try await db.runTransaction {
            transaction, errorPointer -> Any? in

            do {
                let snapshot = try transaction
                    .getDocument(scheduleRef)

                guard let data = snapshot.data() else {
                    throw DoctorVaccinationError.scheduleNotFound
                }

                guard
                    data["doctorId"] as? String
                        == identity.doctorId
                else {
                    throw DoctorVaccinationError.notAssigned
                }

                guard
                    data["status"] as? String
                        == "pendingApproval"
                else {
                    throw DoctorVaccinationError.alreadyReviewed
                }

                guard
                    let start = data["startAt"] as? Timestamp,
                    let end = data["endAt"] as? Timestamp,
                    start.dateValue() > Date(),
                    end.dateValue() > start.dateValue()
                else {
                    throw DoctorVaccinationError.invalidDate
                }

                transaction.updateData([
                    "status": approve
                        ? "published"
                        : "rejected",
                    "reviewedBy": identity.uid,
                    "reviewedAt":
                        FieldValue.serverTimestamp(),
                    "rejectionReason": approve
                        ? NSNull()
                        : trimmedReason
                ], forDocument: scheduleRef)

                return nil

            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }
    
    func fetchBookings(
        scheduleId: String
    ) async throws -> [VaccinationBooking] {

        let identity = try await doctorIdentity()

        // Xác nhận lịch thuộc bác sĩ đang đăng nhập
        let scheduleSnapshot = try await db
            .collection("vaccinationSchedules")
            .document(scheduleId)
            .getDocument()

        guard let schedule = scheduleSnapshot.data() else {
            throw DoctorVaccinationError.scheduleNotFound
        }

        guard schedule["doctorId"] as? String == identity.doctorId else {
            throw DoctorVaccinationError.notAssigned
        }

        let snapshot = try await db
            .collection("vaccinationBookings")
            .whereField("scheduleId", isEqualTo: scheduleId)
            .getDocuments()

        return snapshot.documents.compactMap { document in
            let data = document.data()

            guard
                let vaccineId = data["vaccineId"] as? String,
                let vaccineName = data["vaccineName"] as? String,
                let clinicId = data["clinicId"] as? String,
                let clinicName = data["clinicName"] as? String,
                let patientId = data["patientId"] as? String,
                let patientName = data["patientName"] as? String,
                let phoneNumber = data["phoneNumber"] as? String,
                let scheduledAt = data["scheduledAt"] as? Timestamp,
                let statusText = data["status"] as? String,
                let status = VaccinationBookingStatus(
                    rawValue: statusText
                )
            else {
                return nil
            }

            return VaccinationBooking(
                id: document.documentID,
                scheduleId: scheduleId,
                vaccineId: vaccineId,
                vaccineName: vaccineName,
                clinicId: clinicId,
                clinicName: clinicName,
                patientId: patientId,
                patientName: patientName,
                phoneNumber: phoneNumber,
                scheduledAt: scheduledAt.dateValue(),
                status: status,
                note: data["note"] as? String ?? "",
                createdAt:
                    (data["createdAt"] as? Timestamp)?
                        .dateValue() ?? Date(),
                cancelledAt:
                    (data["cancelledAt"] as? Timestamp)?
                        .dateValue()
            )
        }
        .sorted { $0.createdAt < $1.createdAt }
    }

}
