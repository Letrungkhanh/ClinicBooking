
import Foundation
import FirebaseAuth
import FirebaseFirestore

final class ReviewService {

    private let db = Firestore.firestore()

    func submitReview(
        appointment: Appointment,
        doctorRating: Int,
        clinicRating: Int,
        comment: String
    ) async throws {

        guard let userId = Auth.auth().currentUser?.uid else {
            throw ReviewError.notLoggedIn
        }

        guard appointment.status == .completed else {
            throw ReviewError.appointmentNotCompleted
        }

        guard appointment.patientId == userId else {
            throw ReviewError.notAppointmentOwner
        }

        guard !appointment.clinicId.isEmpty else {
            throw ReviewError.missingClinic
        }

        guard (1...5).contains(doctorRating),
              (1...5).contains(clinicRating) else {
            throw ReviewError.invalidRating
        }

        let reviewRef = db.collection("reviews")
            .document(appointment.id)

        let data: [String: Any] = [
            "appointmentId": appointment.id,
            "patientId": userId,
            "doctorId": appointment.doctorId,
            "doctorName": appointment.doctorName,
            "clinicId": appointment.clinicId,
            "departmentId": appointment.departmentId,
            "doctorRating": doctorRating,
            "clinicRating": clinicRating,
            "comment": comment.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            "createdAt": FieldValue.serverTimestamp()
        ]

        // Chặn gửi trùng cùng một lịch hẹn.
        // Firestore Rules vẫn cần kiểm tra quyền ở server.
        _ = try await db.runTransaction { transaction, errorPointer in

            do {
                let existing = try transaction.getDocument(reviewRef)

                if existing.exists {
                    errorPointer?.pointee = NSError(
                        domain: "ReviewService",
                        code: 409,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Lịch khám này đã được đánh giá."
                        ]
                    )
                    return nil
                }

                transaction.setData(data, forDocument: reviewRef)
                return nil

            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }
}

enum ReviewError: LocalizedError {
    case notLoggedIn
    case appointmentNotCompleted
    case notAppointmentOwner
    case missingClinic
    case invalidRating

    var errorDescription: String? {
        switch self {
        case .notLoggedIn:
            return "Vui lòng đăng nhập để gửi đánh giá."
        case .appointmentNotCompleted:
            return "Chỉ có thể đánh giá lịch khám đã hoàn thành."
        case .notAppointmentOwner:
            return "Bạn không có quyền đánh giá lịch khám này."
        case .missingClinic:
            return "Lịch khám chưa có thông tin phòng khám."
        case .invalidRating:
            return "Vui lòng chọn từ 1 đến 5 sao."
        }
    }
}
//
//  ReviewService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/21/26.
//

