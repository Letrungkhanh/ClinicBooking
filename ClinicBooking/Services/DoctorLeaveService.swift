
import Foundation
import FirebaseAuth
import FirebaseFirestore

final class DoctorLeaveService {

    private let db = Firestore.firestore()

    private var collection: CollectionReference {
        db.collection("doctorLeaveRequests")
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )!
        return calendar
    }

    // MARK: - Thông tin bác sĩ đăng nhập

    private struct DoctorIdentity {
        let userId: String
        let doctorId: String
        let doctorName: String
    }

    private func currentDoctor() async throws -> DoctorIdentity {

        guard let uid = Auth.auth().currentUser?.uid else {
            throw leaveError(
                "Bạn cần đăng nhập để thực hiện thao tác."
            )
        }

        // Lấy tài khoản trong users

        let userSnapshot = try await db
            .collection("users")
            .document(uid)
            .getDocument(source: .server)

        guard let userData = userSnapshot.data() else {
            throw leaveError(
                "Không tìm thấy tài khoản."
            )
        }

        guard userData["role"] as? String == "doctor" else {
            throw leaveError(
                "Tài khoản không có quyền bác sĩ."
            )
        }

        // Lấy ID hồ sơ bác sĩ

        guard let doctorId = userData["doctorId"] as? String,
              !doctorId.isEmpty else {

            throw leaveError(
                "Tài khoản chưa liên kết với hồ sơ bác sĩ."
            )
        }

        // Lấy thông tin bác sĩ từ doctors

        let doctorSnapshot = try await db
            .collection("doctors")
            .document(doctorId)
            .getDocument(source: .server)

        guard let doctorData = doctorSnapshot.data() else {
            throw leaveError(
                "Không tìm thấy hồ sơ bác sĩ."
            )
        }

        // Kiểm tra liên kết hai chiều

        guard let linkedUserId = doctorData["userId"] as? String,
              linkedUserId == uid else {

            throw leaveError(
                "Liên kết tài khoản và hồ sơ bác sĩ không chính xác."
            )
        }

        guard let doctorName = doctorData["name"] as? String,
              !doctorName.isEmpty else {

            throw leaveError(
                "Hồ sơ bác sĩ chưa có họ tên."
            )
        }

        return DoctorIdentity(
            userId: uid,
            doctorId: doctorId,
            doctorName: doctorName
        )
    }

    // MARK: - Xử lý lỗi

    private func leaveError(_ message: String) -> NSError {

        NSError(
            domain: "DoctorLeave",
            code: 400,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }

    // MARK: - Tạo dateKey

    private func makeDateKey(_ date: Date) -> String {

        let formatter = DateFormatter()

        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyyMMdd"

        return formatter.string(from: date)
    }

    // MARK: - Kiểm tra trùng ca

    private func overlaps(
        _ first: DoctorLeaveSession,
        _ second: DoctorLeaveSession
    ) -> Bool {

        first == .fullDay ||
        second == .fullDay ||
        first == second
    }

    // MARK: - Kiểm tra lịch khám đã tồn tại

    private func checkExistingAppointments(
        doctorId: String,
        date: Date,
        session: DoctorLeaveSession
    ) async throws {

        let dateKey = makeDateKey(date)

        let snapshot = try await db
            .collection("appointments")
            .whereField("doctorId", isEqualTo: doctorId)
            .whereField("dateKey", isEqualTo: dateKey)
            .getDocuments(source: .server)

        let conflictingAppointments = snapshot.documents.filter {

            document in

            let data = document.data()

            let status = data["status"] as? String ?? ""

            // Lịch đã hủy không gây xung đột

            guard status != AppointmentStatus.cancelled.rawValue else {
                return false
            }

            // Nghỉ cả ngày: kiểm tra tất cả ca

            if session == .fullDay {
                return true
            }

            // Nghỉ theo buổi: kiểm tra đúng ca

            guard let appointmentSession =
                    data["session"] as? String else {
                return true
            }

            return appointmentSession == session.rawValue
        }

        guard conflictingAppointments.isEmpty else {

            throw leaveError(
                """
                Ca khám này đã có \(conflictingAppointments.count) lịch hẹn. \
                Vui lòng xử lý các lịch hẹn hiện có trước khi đăng ký không nhận lịch.
                """
            )
        }
    }

    // MARK: - Đăng ký ngày không nhận lịch

    func submitLeaveRequest(
        doctorName _: String,
        leaveDate: Date,
        session: DoctorLeaveSession,
        reason: String
    ) async throws {

        let doctor = try await currentDoctor()

        let selectedDate = calendar.startOfDay(
            for: leaveDate
        )

        let today = calendar.startOfDay(
            for: Date()
        )

        guard selectedDate >= today else {

            throw leaveError(
                "Không thể đăng ký ngày trong quá khứ."
            )
        }

        let trimmedReason = reason.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedReason.isEmpty else {

            throw leaveError(
                "Vui lòng nhập lý do không nhận lịch."
            )
        }

        // Kiểm tra các ngày đã đăng ký

        let existingRequests = try await fetchRequests(
            doctorId: doctor.doctorId
        )

        let hasConflict = existingRequests.contains {

            request in

            request.status == .active &&

            calendar.isDate(
                request.leaveDate,
                inSameDayAs: selectedDate
            ) &&

            overlaps(
                request.session,
                session
            )
        }

        guard !hasConflict else {

            throw leaveError(
                "Bạn đã đăng ký không nhận lịch trong khoảng thời gian này."
            )
        }

        // Kiểm tra lịch khám của bệnh nhân

        try await checkExistingAppointments(
            doctorId: doctor.doctorId,
            date: selectedDate,
            session: session
        )

        guard Auth.auth().currentUser?.uid == doctor.userId else {

            throw leaveError(
                "Phiên đăng nhập đã thay đổi."
            )
        }

        // Lưu ngày không nhận lịch

        let document = collection.document()

        try await document.setData([

            "doctorId": doctor.doctorId,

            "userId": doctor.userId,

            "doctorName": doctor.doctorName,

            "leaveDate": Timestamp(
                date: selectedDate
            ),

            "dateKey": makeDateKey(selectedDate),

            "session": session.rawValue,

            "reason": trimmedReason,

            "status": DoctorLeaveStatus.active.rawValue,

            "createdAt": FieldValue.serverTimestamp()
        ])
    }

    // MARK: - Lấy ngày không nhận lịch của tôi

    func fetchMyRequests() async throws -> [DoctorLeaveRequest] {

        let doctor = try await currentDoctor()

        return try await fetchRequests(
            doctorId: doctor.doctorId
        )
    }

    // MARK: - Truy vấn theo ID hồ sơ bác sĩ

    private func fetchRequests(
        doctorId: String
    ) async throws -> [DoctorLeaveRequest] {

        let snapshot = try await collection

            .whereField(
                "doctorId",
                isEqualTo: doctorId
            )

            .getDocuments(source: .server)

        return snapshot.documents.compactMap {

            document in

            let data = document.data()

            guard

                let doctorId = data["doctorId"] as? String,

                let timestamp = data["leaveDate"] as? Timestamp,

                let sessionRaw = data["session"] as? String,

                let session = DoctorLeaveSession(
                    rawValue: sessionRaw
                ),

                let statusRaw = data["status"] as? String,

                let status = DoctorLeaveStatus(
                    rawValue: statusRaw
                )

            else {
                return nil
            }

            return DoctorLeaveRequest(

                id: document.documentID,

                doctorId: doctorId,

                doctorName:
                    data["doctorName"] as? String ?? "",

                leaveDate: timestamp.dateValue(),

                session: session,

                reason:
                    data["reason"] as? String ?? "",

                status: status,

                createdAt: (
                    data["createdAt"] as? Timestamp
                )?.dateValue() ?? Date(),

                cancelledAt: (
                    data["cancelledAt"] as? Timestamp
                )?.dateValue(),

                userId:
                    data["userId"] as? String ?? "",

                dateKey:
                    data["dateKey"] as? String
                    ?? makeDateKey(timestamp.dateValue())
            )

        }.sorted {

            $0.leaveDate > $1.leaveDate
        }
    }

    // MARK: - Hủy ngày không nhận lịch

    func cancelLeaveRequest(
        requestId: String
    ) async throws {

        let doctor = try await currentDoctor()

        let document = collection.document(requestId)

        let snapshot = try await document.getDocument(
            source: .server
        )

        guard let data = snapshot.data(),

              let doctorId = data["doctorId"] as? String,

              doctorId == doctor.doctorId,

              let userId = data["userId"] as? String,

              userId == doctor.userId

        else {

            throw leaveError(
                "Bạn không có quyền hủy ngày nghỉ này."
            )
        }

        guard

            let status = data["status"] as? String,

            status == DoctorLeaveStatus.active.rawValue

        else {

            throw leaveError(
                "Ngày nghỉ này không còn hiệu lực."
            )
        }

        guard Auth.auth().currentUser?.uid == doctor.userId else {

            throw leaveError(
                "Phiên đăng nhập đã thay đổi."
            )
        }

        try await document.updateData([

            "status": DoctorLeaveStatus.cancelled.rawValue,

            "cancelledAt": FieldValue.serverTimestamp()
        ])
    }
}
