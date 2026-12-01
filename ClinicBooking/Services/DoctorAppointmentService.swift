import Foundation
import FirebaseAuth
import FirebaseFirestore

final class DoctorAppointmentService {

    private let db = Firestore.firestore()

    // Lấy doctorId từ tài khoản đang đăng nhập
    
    func fetchCurrentDoctorId() async throws -> String {

        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(
                domain: "DoctorAppointment",
                code: 401,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Bạn chưa đăng nhập."
                ]
            )
        }

        // Lấy tài khoản trực tiếp từ Firestore.

        let userSnapshot = try await db
            .collection("users")
            .document(uid)
            .getDocument(source: .server)

        guard let userData = userSnapshot.data() else {
            throw NSError(
                domain: "DoctorAppointment",
                code: 404,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Không tìm thấy tài khoản."
                ]
            )
        }

        // Kiểm tra quyền bác sĩ.

        guard userData["role"] as? String == "doctor",
              userData["isActive"] as? Bool != false else {

            throw NSError(
                domain: "DoctorAppointment",
                code: 403,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Tài khoản không có quyền bác sĩ hoặc đã bị khóa."
                ]
            )
        }

        // Lấy ID hồ sơ bác sĩ.

        guard let doctorId = userData["doctorId"] as? String,
              !doctorId.isEmpty,
              !doctorId.contains("/") else {

            throw NSError(
                domain: "DoctorAppointment",
                code: 404,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Tài khoản chưa liên kết với hồ sơ bác sĩ."
                ]
            )
        }

        // Kiểm tra hồ sơ bác sĩ.

        let doctorSnapshot = try await db
            .collection("doctors")
            .document(doctorId)
            .getDocument(source: .server)

        guard let doctorData = doctorSnapshot.data(),
              doctorData["userId"] as? String == uid else {

            throw NSError(
                domain: "DoctorAppointment",
                code: 403,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Liên kết tài khoản bác sĩ không hợp lệ."
                ]
            )
        }

        // Ưu tiên isActive, hỗ trợ dữ liệu cũ dùng active.

        let isActive =
            doctorData["isActive"] as? Bool
            ?? doctorData["active"] as? Bool
            ?? true

        guard isActive else {
            throw NSError(
                domain: "DoctorAppointment",
                code: 403,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Hồ sơ bác sĩ đã ngừng hoạt động."
                ]
            )
        }

        // Kiểm tra liên kết phòng khám.

        guard let clinicId = doctorData["clinicId"] as? String,
              !clinicId.isEmpty,
              !clinicId.contains("/") else {

            throw NSError(
                domain: "DoctorAppointment",
                code: 403,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Bác sĩ chưa được liên kết với phòng khám."
                ]
            )
        }

        if let accountClinicId = userData["clinicId"] as? String,
           !accountClinicId.isEmpty,
           accountClinicId != clinicId {

            throw NSError(
                domain: "DoctorAppointment",
                code: 403,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Liên kết phòng khám không hợp lệ."
                ]
            )
        }

        // Kiểm tra phòng khám đang hoạt động.

        let clinicSnapshot = try await db
            .collection("clinics")
            .document(clinicId)
            .getDocument(source: .server)

        guard clinicSnapshot.data()?["isActive"] as? Bool == true else {
            throw NSError(
                domain: "DoctorAppointment",
                code: 403,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Phòng khám hiện không hoạt động."
                ]
            )
        }

        // Đảm bảo phiên đăng nhập không thay đổi.

        guard Auth.auth().currentUser?.uid == uid else {
            throw NSError(
                domain: "DoctorAppointment",
                code: 401,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Phiên đăng nhập đã thay đổi."
                ]
            )
        }

        return doctorId
    }

    // Lấy các lịch khám của bác sĩ
    func fetchAppointments() async throws -> [Appointment] {

        let doctorId = try await fetchCurrentDoctorId()

        let snapshot = try await db
            .collection("appointments")
            .whereField("doctorId", isEqualTo: doctorId)
            .getDocuments()

        return snapshot.documents.compactMap { document in

            let data = document.data()

            guard let doctorId = data["doctorId"] as? String,
                  let doctorName = data["doctorName"] as? String,
                  let timestamp = data["date"] as? Timestamp else {
                return nil
            }

            let statusString = data["status"] as? String ?? "pending"
            let status = AppointmentStatus(rawValue: statusString) ?? .pending

            let sessionString = data["session"] as? String ?? "morning"
            let session = AppointmentSession(rawValue: sessionString) ?? .morning

            return Appointment(
                id: document.documentID,
                doctorId: doctorId,
                doctorName: doctorName,
                date: timestamp.dateValue(),
                status: status,
                clinicId: data["clinicId"] as? String ?? "",
                departmentId: data["departmentId"] as? String ?? "",
                patientId: data["patientId"] as? String ?? "",
                patientName: data["patientName"] as? String ?? "",
                phoneNumber: data["phoneNumber"] as? String ?? "",
                queueNumber: data["queueNumber"] as? Int ?? 0,
                session: session,
                note: data["note"] as? String ?? "",
                createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            )
        }
        .sorted { $0.date > $1.date }
    }
    
    func updateAppointmentStatus(
        appointmentId: String,
        newStatus: AppointmentStatus
    ) async throws {
        guard newStatus == .confirmed || newStatus == .cancelled else {
            throw NSError(
                domain: "DoctorAppointment",
                code: 400,
                userInfo: [
                    NSLocalizedDescriptionKey: "Trạng thái cập nhật không hợp lệ."
                ]
            )
        }

        let doctorId = try await fetchCurrentDoctorId()

        let appointmentRef = db
            .collection("appointments")
            .document(appointmentId)

        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                let snapshot = try transaction.getDocument(appointmentRef)

                guard let data = snapshot.data() else {
                    throw NSError(
                        domain: "DoctorAppointment",
                        code: 404,
                        userInfo: [
                            NSLocalizedDescriptionKey: "Không tìm thấy lịch khám."
                        ]
                    )
                }

                guard data["doctorId"] as? String == doctorId else {
                    throw NSError(
                        domain: "DoctorAppointment",
                        code: 403,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Bạn không có quyền duyệt lịch khám này."
                        ]
                    )
                }

                guard data["status"] as? String == "pending" else {
                    throw NSError(
                        domain: "DoctorAppointment",
                        code: 409,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Lịch khám đã được xử lý trước đó."
                        ]
                    )
                }

                transaction.updateData(
                    ["status": newStatus.rawValue],
                    forDocument: appointmentRef
                )

                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

}//
//  DoctorAppointmentService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/23/26.
//

