//
//  MedicalRecordService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/25/26.
//


import Foundation
import FirebaseAuth
import FirebaseFirestore

enum MedicalRecordError: LocalizedError {
    case notLoggedIn
    case doctorNotLinked
    case unauthorized
    case invalidAppointment
    case alreadyCompleted
    case missingInformation

    var errorDescription: String? {
        switch self {
        case .notLoggedIn:
            return "Bạn cần đăng nhập để lưu kết quả khám."
        case .doctorNotLinked:
            return "Tài khoản chưa được liên kết với hồ sơ bác sĩ."
        case .unauthorized:
            return "Bạn không có quyền hoàn thành lịch khám này."
        case .invalidAppointment:
            return "Không tìm thấy lịch khám hoặc lịch khám không hợp lệ."
        case .alreadyCompleted:
            return "Lịch khám này đã có kết quả hoặc đã hoàn thành."
        case .missingInformation:
            return "Vui lòng nhập đầy đủ thông tin khám bệnh."
        }
    }
}

struct MedicalRecordService {
    private let db = Firestore.firestore()

    func completeExamination(
        appointment: Appointment,
        symptoms: String,
        diagnosis: String,
        treatment: String,
        doctorNotes: String,
        needsFollowUp: Bool,
        followUpDate: Date
    ) async throws {

        guard let uid = Auth.auth().currentUser?.uid else {
            throw MedicalRecordError.notLoggedIn
        }

        let cleanSymptoms = symptoms.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let cleanDiagnosis = diagnosis.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let cleanTreatment = treatment.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let cleanNotes = doctorNotes.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanSymptoms.isEmpty,
              !cleanDiagnosis.isEmpty,
              !cleanTreatment.isEmpty else {
            throw MedicalRecordError.missingInformation
        }

        guard !appointment.id.isEmpty else {
            throw MedicalRecordError.invalidAppointment
        }

        // Lấy doctorId từ tài khoản đã đăng nhập.
        let userSnapshot = try await db
            .collection("users")
            .document(uid)
            .getDocument()

        guard let doctorId = userSnapshot.data()?["doctorId"] as? String,
              !doctorId.isEmpty else {
            throw MedicalRecordError.doctorNotLinked
        }

        // Kiểm tra lịch hẹn trực tiếp trên Firestore.
        let appointmentRef = db
            .collection("appointments")
            .document(appointment.id)

        let appointmentSnapshot = try await appointmentRef.getDocument()

        guard let appointmentData = appointmentSnapshot.data(),
              let savedDoctorId = appointmentData["doctorId"] as? String,
              let patientId = appointmentData["patientId"] as? String,
              !patientId.isEmpty else {
            throw MedicalRecordError.invalidAppointment
        }

        guard savedDoctorId == doctorId else {
            throw MedicalRecordError.unauthorized
        }

        guard appointmentData["status"] as? String == "confirmed" else {
            throw MedicalRecordError.invalidAppointment
        }

        let recordRef = db
            .collection("medicalRecords")
            .document(appointment.id)

        let existingRecord = try await recordRef.getDocument()

        guard !existingRecord.exists else {
            throw MedicalRecordError.alreadyCompleted
        }

        var recordData: [String: Any] = [
            "appointmentId": appointment.id,
            "patientId": patientId,
            "doctorId": doctorId,
            "symptoms": cleanSymptoms,
            "diagnosis": cleanDiagnosis,
            "treatment": cleanTreatment,
            "doctorNotes": cleanNotes,
            "needsFollowUp": needsFollowUp,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        if needsFollowUp {
            recordData["followUpDate"] = Timestamp(date: followUpDate)
        }

        // Lưu hồ sơ và cập nhật lịch hẹn cùng một batch.
        let batch = db.batch()

        batch.setData(recordData, forDocument: recordRef)

        batch.updateData(
            ["status": AppointmentStatus.completed.rawValue],
            forDocument: appointmentRef
        )

        try await batch.commit()
    }
    
    func fetchMedicalRecords() async throws -> [MedicalRecord] {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw MedicalRecordError.notLoggedIn
        }

        let userSnapshot = try await db
            .collection("users")
            .document(uid)
            .getDocument()

        guard let doctorId = userSnapshot.data()?["doctorId"] as? String,
              !doctorId.isEmpty else {
            throw MedicalRecordError.doctorNotLinked
        }

        let snapshot = try await db
            .collection("medicalRecords")
            .whereField("doctorId", isEqualTo: doctorId)
            .getDocuments()

        return snapshot.documents.compactMap { document in
            let data = document.data()

            guard
                let appointmentId = data["appointmentId"] as? String,
                let patientId = data["patientId"] as? String,
                let recordDoctorId = data["doctorId"] as? String,
                let symptoms = data["symptoms"] as? String,
                let diagnosis = data["diagnosis"] as? String,
                let treatment = data["treatment"] as? String
            else {
                return nil
            }

            return MedicalRecord(
                id: document.documentID,
                appointmentId: appointmentId,
                patientId: patientId,
                doctorId: recordDoctorId,
                symptoms: symptoms,
                diagnosis: diagnosis,
                treatment: treatment,
                doctorNotes: data["doctorNotes"] as? String ?? "",
                needsFollowUp: data["needsFollowUp"] as? Bool ?? false,
                followUpDate:
                    (data["followUpDate"] as? Timestamp)?.dateValue(),
                createdAt:
                    (data["createdAt"] as? Timestamp)?.dateValue()
                    ?? Date.distantPast
            )
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    func fetchCompletedAppointments() async throws -> [Appointment] {
        let appointments = try await DoctorAppointmentService()
            .fetchAppointments()

        return appointments.filter { $0.status == .completed }
    }
    // MARK: - Lấy kết quả khám của bệnh nhân

    func fetchMyMedicalRecords() async throws -> [MedicalRecord] {

        guard let uid = Auth.auth().currentUser?.uid else {
            throw MedicalRecordError.notLoggedIn
        }

        let snapshot = try await db
            .collection("medicalRecords")
            .whereField("patientId", isEqualTo: uid)
            .getDocuments(source: .server)

        guard Auth.auth().currentUser?.uid == uid else {
            throw MedicalRecordError.unauthorized
        }

        return snapshot.documents.compactMap { document in

            let data = document.data()

            guard
                let appointmentId = data["appointmentId"] as? String,
                let patientId = data["patientId"] as? String,
                patientId == uid,
                let doctorId = data["doctorId"] as? String,
                let symptoms = data["symptoms"] as? String,
                let diagnosis = data["diagnosis"] as? String,
                let treatment = data["treatment"] as? String
            else {
                return nil
            }

            return MedicalRecord(
                id: document.documentID,
                appointmentId: appointmentId,
                patientId: patientId,
                doctorId: doctorId,
                symptoms: symptoms,
                diagnosis: diagnosis,
                treatment: treatment,
                doctorNotes: data["doctorNotes"] as? String ?? "",
                needsFollowUp: data["needsFollowUp"] as? Bool ?? false,
                followUpDate:
                    (data["followUpDate"] as? Timestamp)?.dateValue(),
                createdAt:
                    (data["createdAt"] as? Timestamp)?.dateValue()
                    ?? Date.distantPast
            )
        }
        .sorted {
            $0.createdAt > $1.createdAt
        }
    }

}
