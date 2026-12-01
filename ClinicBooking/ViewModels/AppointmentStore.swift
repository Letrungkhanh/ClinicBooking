
//
//  AppointmentStore.swift
//  ClinicBooking
//

import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore

// MARK: - Ca khám bác sĩ không nhận lịch

struct DoctorUnavailableSlot {

    let date: Date
    let session: DoctorLeaveSession
}

// MARK: - Appointment Store

@MainActor
@Observable
final class AppointmentStore {

    var appointments: [Appointment] = []
    var errorMessage: String?
    var isBooking = false

    @ObservationIgnored
    private var listener: ListenerRegistration?

    @ObservationIgnored
    private var listenerGeneration = UUID()

    @ObservationIgnored
    private var db: Firestore {
        Firestore.firestore()
    }

    @ObservationIgnored
    private let maxQueueNumber = 20

    // MARK: - Lắng nghe lịch hẹn của bệnh nhân

    func startListening(patientId: String) {

        stopListening()

        errorMessage = nil

        guard !patientId.isEmpty,
              Auth.auth().currentUser?.uid == patientId else {

            errorMessage = "Phiên đăng nhập không hợp lệ."
            return
        }

        let generation = UUID()
        listenerGeneration = generation

        listener = db.collection("appointments")
            .whereField("patientId", isEqualTo: patientId)
            .addSnapshotListener { [weak self] snapshot, error in

                Task { @MainActor in

                    guard let self,
                          self.listenerGeneration == generation,
                          Auth.auth().currentUser?.uid == patientId else {

                        return
                    }

                    if let error {

                        self.appointments = []
                        self.errorMessage = error.localizedDescription
                        return
                    }

                    self.appointments = (snapshot?.documents ?? [])
                        .compactMap { doc in

                            let data = doc.data()

                            guard
                                let doctorId = data["doctorId"] as? String,
                                let doctorName = data["doctorName"] as? String,
                                let date = data["date"] as? Timestamp,
                                let statusString = data["status"] as? String,
                                let status = AppointmentStatus(
                                    rawValue: statusString
                                ),
                                let savedPatientId = data["patientId"] as? String,
                                savedPatientId == patientId
                            else {
                                return nil
                            }

                            var item = Appointment(
                                id: doc.documentID,
                                doctorId: doctorId,
                                doctorName: doctorName,
                                date: date.dateValue(),
                                status: status
                            )

                            item.clinicId =
                                data["clinicId"] as? String ?? ""

                            item.departmentId =
                                data["departmentId"] as? String ?? ""

                            item.patientId = savedPatientId

                            item.patientName =
                                data["patientName"] as? String ?? ""

                            item.phoneNumber =
                                data["phoneNumber"] as? String ?? ""

                            item.queueNumber =
                                (data["queueNumber"] as? NSNumber)?
                                    .intValue ?? 0

                            item.session = AppointmentSession(
                                rawValue: data["session"] as? String ?? ""
                            ) ?? .morning

                            item.note =
                                data["note"] as? String ?? ""

                            item.consultationFee =
                                data["consultationFee"] as? Int

                            item.createdAt =
                                (data["createdAt"] as? Timestamp)?
                                    .dateValue() ?? date.dateValue()

                            return item
                        }
                        .sorted { $0.date < $1.date }

                    self.errorMessage = nil
                }
            }
    }

    // MARK: - Dừng lắng nghe lịch khám

    func stopListening() {

        listenerGeneration = UUID()

        listener?.remove()
        listener = nil

        appointments = []
        errorMessage = nil
    }

    // MARK: - Xác thực tài khoản bệnh nhân

    private func verifiedPatientName(
        patientId: String
    ) async throws -> String {

        guard let uid = Auth.auth().currentUser?.uid,
              uid == patientId else {

            throw BookingError.unauthorized
        }

        let snapshot = try await db
            .collection("users")
            .document(uid)
            .getDocument(source: .server)

        guard let data = snapshot.data(),
              data["role"] as? String == "patient",
              data["isActive"] as? Bool != false else {

            throw BookingError.unauthorized
        }

        guard let name = data["name"] as? String else {

            throw BookingError.invalidPatientProfile
        }

        let cleanName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanName.isEmpty else {

            throw BookingError.invalidPatientProfile
        }

        guard Auth.auth().currentUser?.uid == uid else {

            throw BookingError.unauthorized
        }

        return cleanName
    }

    // MARK: - Lấy danh sách ca bác sĩ không nhận lịch

    func fetchUnavailableSlots(
        doctorId: String
    ) async throws -> [DoctorUnavailableSlot] {

        let snapshot = try await db
            .collection("doctorLeaveRequests")
            .whereField("doctorId", isEqualTo: doctorId)
            .whereField("status", isEqualTo: "active")
            .getDocuments(source: .server)

        return try snapshot.documents.map { document in

            let data = document.data()

            guard
                let timestamp = data["leaveDate"] as? Timestamp,
                let sessionRaw = data["session"] as? String,
                let session = DoctorLeaveSession(
                    rawValue: sessionRaw
                )
            else {
                throw BookingError.unknown
            }

            return DoctorUnavailableSlot(
                date: timestamp.dateValue(),
                session: session
            )
        }
    }

    // MARK: - Kiểm tra ngày bác sĩ không nhận lịch

    func isDoctorUnavailable(
        doctorId: String,
        date: Date,
        session: AppointmentSession
    ) async throws -> Bool {

        let unavailableSlots = try await fetchUnavailableSlots(
            doctorId: doctorId
        )

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )!

        return unavailableSlots.contains { slot in

            calendar.isDate(
                slot.date,
                inSameDayAs: date
            ) && (
                slot.session == .fullDay ||
                slot.session.rawValue == session.rawValue
            )
        }
    }

    // MARK: - Đặt lịch và cấp số thứ tự

    func bookWithQueue(
        doctor: Doctor,
        date: Date,
        session: AppointmentSession,
        patientId: String,
        phoneNumber: String
    ) async throws -> Int {

        // Ngăn thực hiện nhiều yêu cầu cùng lúc.

        guard !isBooking else {

            throw BookingError.bookingInProgress
        }

        // Kiểm tra UID bệnh nhân.

        guard !patientId.isEmpty,
              Auth.auth().currentUser?.uid == patientId else {

            throw BookingError.unauthorized
        }

        // Kiểm tra số điện thoại.

        let phone = phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !phone.isEmpty else {

            throw BookingError.missingPhone
        }

        // Sử dụng múi giờ Việt Nam.

        guard let timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        ) else {

            throw BookingError.unknown
        }

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = timeZone

        // Kiểm tra thời gian bắt đầu ca khám.
        // Bệnh nhân phải đặt trước tối thiểu 30 phút.

        guard let sessionStart = calendar.date(
            bySettingHour: session.startHour,
            minute: 0,
            second: 0,
            of: date
        ),
        Date().addingTimeInterval(30 * 60) <= sessionStart
        else {

            throw BookingError.invalidDate
        }

        isBooking = true
        errorMessage = nil

        defer {

            isBooking = false
        }

        // Xác thực tài khoản và lấy tên bệnh nhân.

        let patientName = try await verifiedPatientName(
            patientId: patientId
        )

        // Kiểm tra lịch khám đã tồn tại trên thiết bị.

        guard !isBooked(
            doctor: doctor,
            date: date
        ) else {

            throw BookingError.alreadyBooked
        }

        // Kiểm tra ngày nghỉ của bác sĩ.

        let unavailable = try await isDoctorUnavailable(
            doctorId: doctor.id,
            date: date,
            session: session
        )

        guard !unavailable else {

            throw BookingError.doctorUnavailable
        }

        // Tạo khóa ngày theo định dạng yyyyMMdd.

        let formatter = DateFormatter()

        formatter.calendar = calendar
        formatter.locale = Locale(
            identifier: "en_US_POSIX"
        )
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyyMMdd"

        let dateKey = formatter.string(from: date)

        // ID bộ đếm theo bác sĩ, ngày và ca khám.

        let counterId =
            "\(doctor.id)_\(dateKey)_\(session.rawValue)"

        let counterRef = db
            .collection("appointmentCounters")
            .document(counterId)

        let appointmentRef = db
            .collection("appointments")
            .document()

        let maxNumber = maxQueueNumber

        let doctorRef = db.collection("doctors")
            .document(doctor.id)

        guard let expectedFee = doctor.consultationFee,
              expectedFee > 0,
              expectedFee <= 100_000_000 else {
            throw BookingError.invalidConsultationFee
        }

        // Kiểm tra lại phiên đăng nhập trước khi ghi.

        guard Auth.auth().currentUser?.uid == patientId else {

            throw BookingError.unauthorized
        }

        // Kiểm tra lại thời gian đặt lịch.

        guard Date().addingTimeInterval(30 * 60)
                <= sessionStart else {

            throw BookingError.invalidDate
        }

        // MARK: - Transaction cấp số thứ tự

        let queueNumber: Int =
            try await withCheckedThrowingContinuation {

                (continuation: CheckedContinuation<Int, Error>) in

                db.runTransaction({ transaction, errorPointer in

                    do {

                        // Kiểm tra phiên đăng nhập trong Transaction.

                        guard Auth.auth().currentUser?.uid == patientId else {

                            throw BookingError.unauthorized
                        }

                        let doctorSnapshot =
                            try transaction.getDocument(doctorRef)

                        guard let doctorData = doctorSnapshot.data(),
                              let consultationFee =
                                doctorData["consultationFee"] as? Int,
                              consultationFee > 0,
                              consultationFee <= 100_000_000 else {
                            throw BookingError.invalidConsultationFee
                        }

                        guard consultationFee == expectedFee else {
                            throw BookingError.consultationFeeChanged
                        }

                        // Đọc bộ đếm hiện tại.

                        let snapshot = try transaction.getDocument(
                            counterRef
                        )

                        let currentNumber: Int

                        if snapshot.exists {

                            guard
                                let number = snapshot.data()?["lastNumber"]
                                    as? Int,
                                number >= 0
                            else {

                                throw BookingError.unknown
                            }

                            currentNumber = number

                        } else {

                            currentNumber = 0
                        }

                        // Kiểm tra giới hạn số thứ tự.

                        guard currentNumber < maxNumber else {

                            throw BookingError.queueFull
                        }

                        let nextNumber = currentNumber + 1

                        // Cập nhật bộ đếm.

                        transaction.setData([

                            "doctorId": doctor.id,
                            "clinicId": doctor.clinicId,
                            "departmentId": doctor.departmentId,
                            "dateKey": dateKey,
                            "session": session.rawValue,
                            "lastNumber": nextNumber,
                            "maxNumber": maxNumber

                        ], forDocument: counterRef)

                        // Tạo lịch khám mới.

                        transaction.setData([

                            "patientId": patientId,
                            "patientName": patientName,
                            "phoneNumber": phone,

                            "doctorId": doctor.id,
                            "doctorName": doctor.name,
                            "consultationFee": consultationFee,

                            "clinicId": doctor.clinicId,
                            "departmentId": doctor.departmentId,

                            "date": Timestamp(
                                date: sessionStart
                            ),

                            "dateKey": dateKey,
                            "session": session.rawValue,

                            "queueNumber": nextNumber,

                            "status":
                                AppointmentStatus.pending.rawValue,

                            "createdAt":
                                FieldValue.serverTimestamp()

                        ], forDocument: appointmentRef)

                        return NSNumber(
                            value: nextNumber
                        )

                    } catch {

                        errorPointer?.pointee =
                            error as NSError

                        return nil
                    }

                }, completion: { result, error in

                    if let error {

                        continuation.resume(
                            throwing: error
                        )

                        return
                    }

                    guard let number = result as? NSNumber else {

                        continuation.resume(
                            throwing: BookingError.unknown
                        )

                        return
                    }

                    continuation.resume(
                        returning: number.intValue
                    )
                })
            }

        return queueNumber
    }

    // MARK: - Hủy lịch hẹn

    func cancel(_ appointment: Appointment) {

        guard let uid = Auth.auth().currentUser?.uid,
              appointment.patientId == uid else {

            errorMessage =
                BookingError.unauthorized.localizedDescription

            return
        }

        guard appointment.status == .pending ||
              appointment.status == .confirmed else {

            errorMessage =
                BookingError.invalidStatus.localizedDescription

            return
        }

        errorMessage = nil

        let appointmentRef = db
            .collection("appointments")
            .document(appointment.id)

        // Sử dụng Transaction để kiểm tra trạng thái
        // mới nhất trước khi hủy lịch.

        db.runTransaction({ transaction, errorPointer in

            do {

                guard Auth.auth().currentUser?.uid == uid else {

                    throw BookingError.unauthorized
                }

                let snapshot = try transaction.getDocument(
                    appointmentRef
                )

                guard let data = snapshot.data() else {

                    throw BookingError.unknown
                }

                guard data["patientId"] as? String == uid else {

                    throw BookingError.unauthorized
                }

                guard
                    let status = data["status"] as? String,
                    status == AppointmentStatus.pending.rawValue ||
                    status == AppointmentStatus.confirmed.rawValue
                else {

                    throw BookingError.invalidStatus
                }

                transaction.updateData([

                    "status":
                        AppointmentStatus.cancelled.rawValue

                ], forDocument: appointmentRef)

                return nil

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }

        }, completion: { [weak self] _, error in

            Task { @MainActor in

                guard let self,
                      Auth.auth().currentUser?.uid == uid else {

                    return
                }

                if let error {

                    self.errorMessage =
                        error.localizedDescription

                } else {

                    self.errorMessage = nil
                }
            }
        })
    }

    // MARK: - Kiểm tra đã đặt lịch

    func isBooked(
        doctor: Doctor,
        date: Date
    ) -> Bool {

        guard let uid = Auth.auth().currentUser?.uid else {

            return false
        }

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )!

        return appointments.contains {

            $0.patientId == uid &&

            $0.doctorId == doctor.id &&

            calendar.isDate(
                $0.date,
                inSameDayAs: date
            ) &&

            $0.status != .cancelled
        }
    }

    // MARK: - Giải phóng Listener

    deinit {

        listener?.remove()
    }
}

// MARK: - Lỗi đặt lịch

enum BookingError: LocalizedError {

    case queueFull
    case invalidDate
    case missingPhone
    case bookingInProgress
    case alreadyBooked
    case doctorUnavailable
    case unauthorized
    case invalidPatientProfile
    case invalidStatus
    case invalidConsultationFee
    case consultationFeeChanged
    case unknown

    var errorDescription: String? {

        switch self {

        case .queueFull:

            return "Ca khám đã đủ 20 số thứ tự."

        case .invalidDate:

            return "Thời gian đặt lịch không hợp lệ."

        case .missingPhone:

            return "Vui lòng nhập số điện thoại."

        case .bookingInProgress:

            return "Đang xử lý yêu cầu đặt lịch."

        case .alreadyBooked:

            return "Bạn đã có lịch khám với bác sĩ trong ngày này."

        case .doctorUnavailable:

            return "Bác sĩ không nhận lịch khám trong ngày hoặc ca này. Vui lòng chọn thời gian khác."

        case .unauthorized:

            return "Tài khoản không có quyền thực hiện thao tác này."

        case .invalidPatientProfile:

            return "Thông tin bệnh nhân chưa đầy đủ. Vui lòng cập nhật hồ sơ cá nhân."

        case .invalidStatus:

            return "Trạng thái lịch khám hiện tại không cho phép thực hiện thao tác này."

        case .invalidConsultationFee:
            return "Bác sĩ chưa có giá khám hợp lệ."

        case .consultationFeeChanged:
            return "Giá khám đã thay đổi. Vui lòng chọn lại bác sĩ để cập nhật giá mới."

        case .unknown:

            return "Không thể thực hiện yêu cầu. Vui lòng thử lại."
        }
    }
}
