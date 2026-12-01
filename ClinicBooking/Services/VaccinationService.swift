//
//  VaccinationService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/16/26.
//


import Foundation
import FirebaseAuth
import FirebaseFirestore

// MARK: - Lỗi tiêm chủng

enum VaccinationServiceError: LocalizedError {

    case loginRequired
    case invalidPatientInformation
    case scheduleNotFound
    case scheduleNotPublished
    case scheduleAlreadyStarted
    case scheduleFull
    case alreadyRegistered
    case bookingNotFound
    case cannotCancelBooking
    case invalidScheduleData

    var errorDescription: String? {
        switch self {
        case .loginRequired:
            return "Bạn chưa đăng nhập."

        case .invalidPatientInformation:
            return "Thông tin bệnh nhân không hợp lệ."

        case .scheduleNotFound:
            return "Không tìm thấy lịch tiêm chủng."

        case .scheduleNotPublished:
            return "Lịch tiêm này chưa được công khai."

        case .scheduleAlreadyStarted:
            return "Lịch tiêm đã bắt đầu hoặc đã kết thúc."

        case .scheduleFull:
            return "Lịch tiêm đã hết chỗ đăng ký."

        case .alreadyRegistered:
            return "Bạn đã đăng ký lịch tiêm này rồi."

        case .bookingNotFound:
            return "Không tìm thấy phiếu đăng ký tiêm."

        case .cannotCancelBooking:
            return "Không thể hủy phiếu đăng ký này."

        case .invalidScheduleData:
            return "Dữ liệu lịch tiêm không hợp lệ."
        }
    }
}

// MARK: - Vaccination Service

final class VaccinationService {

    private let db = Firestore.firestore()

    // MARK: 1. Lấy danh sách lịch tiêm đã công khai

    func fetchPublishedSchedules() async throws -> [VaccinationSchedule] {

        let snapshot = try await self.db
            .collection("vaccinationSchedules")
            .whereField("status", isEqualTo: "published")
            .getDocuments()

        let now = Date()

        return snapshot.documents
            .compactMap { document in
                makeSchedule(from: document)
            }
            .filter { schedule in
                schedule.startAt > now
            }
            .sorted { first, second in
                first.startAt < second.startAt
            }
    }

    // MARK: 2. Đăng ký lịch tiêm

    func registerForVaccination(
        scheduleId: String,
        patientName: String,
        phoneNumber: String,
        note: String = "",
        recipient: VaccinationRecipient
    ) async throws {

        guard let patientId = Auth.auth().currentUser?.uid else {
            throw VaccinationServiceError.loginRequired
        }

        let name = patientName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let phone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard recipient.isValid,
              name == recipient.fullName.trimmingCharacters(
                in: .whitespacesAndNewlines
              ),
              phone == recipient.phoneNumber.trimmingCharacters(
                in: .whitespacesAndNewlines
              ),
              !name.isEmpty,
              !phone.isEmpty,
              !scheduleId.isEmpty,
              !scheduleId.contains("/") else {

            throw VaccinationServiceError.invalidPatientInformation
        }

        let scheduleRef = db
            .collection("vaccinationSchedules")
            .document(scheduleId)

        let bookingId = "\(patientId)__\(scheduleId)"

        let bookingRef = db
            .collection("vaccinationBookings")
            .document(bookingId)

        let userRef = db
            .collection("users")
            .document(patientId)

        // Mỗi lần đăng ký có một mã thanh toán riêng

        let paymentCode = "TC" + UUID()
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .prefix(20)
            .uppercased()

        _ = try await db.runTransaction {
            transaction, errorPointer -> Any? in

            do {

                // MARK: - Đọc dữ liệu

                let userSnapshot = try transaction.getDocument(
                    userRef
                )

                let scheduleSnapshot = try transaction.getDocument(
                    scheduleRef
                )

                let bookingSnapshot = try transaction.getDocument(
                    bookingRef
                )

                guard Auth.auth().currentUser?.uid == patientId,

                      let userData = userSnapshot.data(),

                      userData["role"] as? String == "patient",

                      userData["isActive"] as? Bool != false else {

                    throw VaccinationServiceError.loginRequired
                }

                guard let scheduleData = scheduleSnapshot.data() else {

                    throw VaccinationServiceError.scheduleNotFound
                }

                // MARK: - Kiểm tra đăng ký trùng

                if bookingSnapshot.exists {

                    let oldData = bookingSnapshot.data() ?? [:]

                    guard oldData["patientId"] as? String == patientId,

                          oldData["status"] as? String ==
                            VaccinationBookingStatus.cancelled.rawValue,

                          oldData["paymentStatus"] == nil ||
                          oldData["paymentStatus"] as? String == "unpaid"
                    else {

                        throw VaccinationServiceError.alreadyRegistered
                    }
                }

                // MARK: - Kiểm tra lịch tiêm

                guard scheduleData["status"] as? String == "published" else {

                    throw VaccinationServiceError.scheduleNotPublished
                }

                guard
                    let vaccineId = scheduleData["vaccineId"] as? String,

                    let vaccineName = scheduleData["vaccineName"] as? String,

                    let clinicId = scheduleData["clinicId"] as? String,

                    !clinicId.isEmpty,

                    !clinicId.contains("/"),

                    let clinicName = scheduleData["clinicName"] as? String,

                    let doctorId = scheduleData["doctorId"] as? String,

                    let doctorName = scheduleData["doctorName"] as? String,

                    let startTimestamp = scheduleData["startAt"] as? Timestamp,

                    let capacity = scheduleData["capacity"] as? Int,

                    let registeredCount =
                        scheduleData["registeredCount"] as? Int

                else {

                    throw VaccinationServiceError.invalidScheduleData
                }

                guard startTimestamp.dateValue() > Date() else {

                    throw VaccinationServiceError.scheduleAlreadyStarted
                }

                guard capacity > 0,

                      registeredCount >= 0,

                      registeredCount < capacity else {

                    throw VaccinationServiceError.scheduleFull
                }

                // MARK: - Kiểm tra giá vắc-xin

                guard let amount = scheduleData["price"] as? Int,

                      amount > 0,

                      scheduleData["currency"] as? String == "VND"
                else {

                    throw NSError(
                        domain: "VaccinationPayment",
                        code: 400,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Lịch tiêm chưa được cấu hình giá hợp lệ."
                        ]
                    )
                }

                // MARK: - Đọc thông tin phòng khám

                let clinicRef = self.db
                    .collection("clinics")
                    .document(clinicId)

                let settingsRef = self.db
                    .collection("clinicPaymentSettings")
                    .document(clinicId)

                let clinicSnapshot = try transaction.getDocument(
                    clinicRef
                )

                let settingsSnapshot = try transaction.getDocument(
                    settingsRef
                )

                guard clinicSnapshot.data()?["isActive"] as? Bool == true else {

                    throw VaccinationServiceError.invalidScheduleData
                }

                guard let settings = settingsSnapshot.data(),

                      settings["clinicId"] as? String == clinicId,

                      let bankId = settings["bankId"] as? String,

                      let bankName = settings["bankName"] as? String,

                      let accountNumber = settings["accountNumber"] as? String,

                      let accountName = settings["accountName"] as? String,

                      bankId.range(
                        of: "^[A-Z0-9]{2,12}$",
                        options: .regularExpression
                      ) != nil,

                      accountNumber.range(
                        of: "^[0-9]{4,19}$",
                        options: .regularExpression
                      ) != nil,

                      !accountName.trimmingCharacters(
                        in: .whitespacesAndNewlines
                      ).isEmpty

                else {

                    throw NSError(
                        domain: "VaccinationPayment",
                        code: 400,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Phòng khám chưa cấu hình tài khoản ngân hàng hợp lệ."
                        ]
                    )
                }

                // MARK: - Tạo đăng ký chờ thanh toán

                let bookingData: [String: Any] = [

                    "scheduleId": scheduleId,

                    "vaccineId": vaccineId,
                    "vaccineName": vaccineName,

                    "clinicId": clinicId,
                    "clinicName": clinicName,

                    "doctorId": doctorId,
                    "doctorName": doctorName,

                    "patientId": patientId,
                    "patientName": name,
                    "phoneNumber": phone,
                    "recipient": recipient.firestoreData,

                    "scheduledAt": startTimestamp,

                    "status": VaccinationBookingStatus.pending.rawValue,

                    "note": note,

                    // Thông tin thanh toán

                    "amount": amount,

                    "currency": "VND",

                    "paymentMethod": "vietqr",

                    "paymentStatus": "unpaid",

                    "paymentCode": paymentCode,

                    "paymentTestMode": true,

                    // Lưu cố định tài khoản nhận tiền

                    "paymentBankId": bankId,

                    "paymentBankName": bankName,

                    "paymentAccountNumber": accountNumber,

                    "paymentAccountName": accountName,

                    "createdAt": FieldValue.serverTimestamp(),

                    "updatedAt": FieldValue.serverTimestamp()
                ]

                transaction.setData(
                    bookingData,
                    forDocument: bookingRef
                )

                // Giữ một suất tiêm

                transaction.updateData(
                    [
                        "registeredCount": registeredCount + 1
                    ],
                    forDocument: scheduleRef
                )

                return nil

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }
        }
    }

    // MARK: 3. Lấy danh sách đăng ký của bệnh nhân

    func fetchMyBookings() async throws -> [VaccinationBooking] {

        guard let patientId = Auth.auth().currentUser?.uid else {
            throw VaccinationServiceError.loginRequired
        }

        let snapshot = try await self.db
            .collection("vaccinationBookings")
            .whereField("patientId", isEqualTo: patientId)
            .getDocuments()

        return snapshot.documents
            .compactMap { document in
                makeBooking(from: document)
            }
            .sorted { first, second in
                first.scheduledAt < second.scheduledAt
            }
    }

    // MARK: 4. Hủy đăng ký tiêm

    func cancelBooking(bookingId: String) async throws {

        guard let patientId = Auth.auth().currentUser?.uid else {
            throw VaccinationServiceError.loginRequired
        }

        let bookingRef = self.db
            .collection("vaccinationBookings")
            .document(bookingId)

        _ = try await self.db.runTransaction {
            transaction, errorPointer -> Any? in

            do {

                // Đọc phiếu đăng ký

                let bookingSnapshot = try transaction.getDocument(
                    bookingRef
                )

                guard let bookingData = bookingSnapshot.data() else {
                    throw VaccinationServiceError.bookingNotFound
                }

                // Kiểm tra quyền sở hữu

                guard bookingData["patientId"] as? String == patientId else {
                    throw VaccinationServiceError.cannotCancelBooking
                }

                // Chỉ cho phép hủy phiếu chưa hoàn thành

                let statusString = bookingData["status"] as? String ?? ""
                // Không tự hủy giao dịch đã gửi xác minh hoặc đã thanh toán

                if let paymentStatus = bookingData["paymentStatus"] as? String {

                    guard paymentStatus == "unpaid" else {

                        throw NSError(
                            domain: "VaccinationPayment",
                            code: 400,
                            userInfo: [
                                NSLocalizedDescriptionKey:
                                    "Vui lòng liên hệ phòng khám để xử lý hủy lịch và thanh toán."
                            ]
                        )
                    }
                }

                guard
                    statusString == VaccinationBookingStatus.pending.rawValue ||
                    statusString == VaccinationBookingStatus.confirmed.rawValue
                else {
                    throw VaccinationServiceError.cannotCancelBooking
                }

                // Kiểm tra thời gian tiêm

                guard
                    let scheduledTimestamp = bookingData["scheduledAt"] as? Timestamp,
                    scheduledTimestamp.dateValue() > Date(),
                    let scheduleId = bookingData["scheduleId"] as? String
                else {
                    throw VaccinationServiceError.cannotCancelBooking
                }

                let scheduleRef = self.db
                    .collection("vaccinationSchedules")
                    .document(scheduleId)

                // Đọc lịch tiêm

                let scheduleSnapshot = try transaction.getDocument(
                    scheduleRef
                )

                guard let scheduleData = scheduleSnapshot.data() else {
                    throw VaccinationServiceError.scheduleNotFound
                }

                let registeredCount = scheduleData["registeredCount"] as? Int ?? 0

                // Cập nhật phiếu đăng ký

                transaction.updateData(
                    [
                        "status": VaccinationBookingStatus.cancelled.rawValue,
                        "cancelledAt": FieldValue.serverTimestamp()
                    ],
                    forDocument: bookingRef
                )

                // Trả lại một suất đăng ký

                transaction.updateData(
                    [
                        "registeredCount": max(registeredCount - 1, 0)
                    ],
                    forDocument: scheduleRef
                )

                return nil

            } catch {

                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

    // MARK: - Chuyển Firestore thành VaccinationSchedule

    private func makeSchedule(
        from document: QueryDocumentSnapshot
    ) -> VaccinationSchedule? {

        let data = document.data()

        guard
            let vaccineId = data["vaccineId"] as? String,
            let vaccineName = data["vaccineName"] as? String,
            let clinicId = data["clinicId"] as? String,
            let clinicName = data["clinicName"] as? String,
            let doctorId = data["doctorId"] as? String,
            let doctorName = data["doctorName"] as? String,
            let startTimestamp = data["startAt"] as? Timestamp,
            let endTimestamp = data["endAt"] as? Timestamp,
            let capacity = data["capacity"] as? Int,
            let createdBy = data["createdBy"] as? String,
            let statusString = data["status"] as? String,
            let status = VaccinationScheduleStatus(rawValue: statusString)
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

            startAt: startTimestamp.dateValue(),
            endAt: endTimestamp.dateValue(),

            capacity: capacity,
            registeredCount: data["registeredCount"] as? Int ?? 0,

            status: status,

            description: data["description"] as? String ?? "",

            createdBy: createdBy,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),

            reviewedBy: data["reviewedBy"] as? String,
            reviewedAt: (data["reviewedAt"] as? Timestamp)?.dateValue(),
            rejectionReason: data["rejectionReason"] as? String
        )
    }

    
    // MARK: - Chuyển Firestore thành VaccinationBooking

    private func makeBooking(
        from document: QueryDocumentSnapshot
    ) -> VaccinationBooking? {

        let data = document.data()

        guard
            let scheduleId = data["scheduleId"] as? String,

            let vaccineId = data["vaccineId"] as? String,
            let vaccineName = data["vaccineName"] as? String,

            let clinicId = data["clinicId"] as? String,
            let clinicName = data["clinicName"] as? String,

            let patientId = data["patientId"] as? String,
            let patientName = data["patientName"] as? String,
            let phoneNumber = data["phoneNumber"] as? String,

            let scheduledTimestamp = data["scheduledAt"] as? Timestamp,

            let statusString = data["status"] as? String,
            let status = VaccinationBookingStatus(rawValue: statusString)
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
            recipient: VaccinationRecipient.fromFirestore(
                data["recipient"] as? [String: Any]
            ),

            scheduledAt: scheduledTimestamp.dateValue(),

            status: status,

            note: data["note"] as? String ?? "",

            createdAt:
                (data["createdAt"] as? Timestamp)?.dateValue()
                ?? Date(),

            cancelledAt:
                (data["cancelledAt"] as? Timestamp)?.dateValue(),

            amount: data["amount"] as? Int,

            currency: data["currency"] as? String ?? "VND",

            paymentStatus: (
                data["paymentStatus"] as? String
            ).flatMap {
                VaccinationPaymentStatus(rawValue: $0)
            },

            paymentMethod:
                data["paymentMethod"] as? String,

            paymentCode:
                data["paymentCode"] as? String,

            paymentSubmittedAt:
                (data["paymentSubmittedAt"] as? Timestamp)?.dateValue(),

            paidAt:
                (data["paidAt"] as? Timestamp)?.dateValue(),

            paymentTestMode:
                data["paymentTestMode"] as? Bool ?? true
        )
    }
}

