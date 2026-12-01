//
//  VaccinationPaymentService.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/25/26.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

// MARK: - Thông tin thanh toán

struct VaccinationPaymentInfo {

    let clinicId: String
    let scheduleId: String

    let bankId: String
    let bankName: String
    let accountNumber: String
    let accountName: String

    let amount: Int
    let transferContent: String

    var qrURL: URL? {

        var components = URLComponents()

        components.scheme = "https"
        components.host = "img.vietqr.io"

        components.path =
            "/image/\(bankId)-\(accountNumber)-compact2.png"

        components.queryItems = [

            URLQueryItem(
                name: "amount",
                value: String(amount)
            ),

            URLQueryItem(
                name: "addInfo",
                value: transferContent
            ),

            URLQueryItem(
                name: "accountName",
                value: accountName
            )
        ]

        return components.url
    }

    var formattedAmount: String {

        let formatter = NumberFormatter()

        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "vi_VN")

        let value = formatter.string(
            from: NSNumber(value: amount)
        ) ?? String(amount)

        return "\(value) đ"
    }
}

// MARK: - Payment Service

final class VaccinationPaymentService {

    private let db = Firestore.firestore()

    // MARK: - Tải thông tin QR thử nghiệm

    func fetchPaymentPreview(
        scheduleId: String
    ) async throws -> VaccinationPaymentInfo {

        guard let uid = Auth.auth().currentUser?.uid else {
            throw paymentError(
                "Bạn chưa đăng nhập."
            )
        }

        guard !scheduleId.isEmpty,
              !scheduleId.contains("/") else {
            throw paymentError(
                "Mã lịch tiêm không hợp lệ."
            )
        }

        // Lấy thông tin lịch tiêm

        let scheduleSnapshot = try await db
            .collection("vaccinationSchedules")
            .document(scheduleId)
            .getDocument(source: .server)

        guard let schedule = scheduleSnapshot.data() else {
            throw paymentError(
                "Không tìm thấy lịch tiêm."
            )
        }

        guard schedule["status"] as? String == "published" else {
            throw paymentError(
                "Lịch tiêm chưa được mở đăng ký."
            )
        }

        guard let clinicId = schedule["clinicId"] as? String,
              !clinicId.isEmpty,
              !clinicId.contains("/") else {

            throw paymentError(
                "Không xác định được phòng khám."
            )
        }

        // Lấy giá từ lịch tiêm

        guard let amount = schedule["price"] as? Int,
              amount > 0 else {

            throw paymentError(
                "Lịch tiêm chưa được cấu hình giá."
            )
        }

        // Lấy tài khoản ngân hàng phòng khám

        let settingsSnapshot = try await db
            .collection("clinicPaymentSettings")
            .document(clinicId)
            .getDocument(source: .server)

        guard let settings = settingsSnapshot.data() else {

            throw paymentError(
                "Phòng khám chưa cấu hình thanh toán."
            )
        }

        guard settings["clinicId"] as? String == clinicId,

              let bankId = settings["bankId"] as? String,

              let bankName = settings["bankName"] as? String,

              let accountNumber =
                settings["accountNumber"] as? String,

              let accountName =
                settings["accountName"] as? String,

              !accountName.trimmingCharacters(
                in: .whitespacesAndNewlines
              ).isEmpty,

              bankId.range(
                of: "^[A-Z0-9]{2,12}$",
                options: .regularExpression
              ) != nil,

              accountNumber.range(
                of: "^[0-9]{4,19}$",
                options: .regularExpression
              ) != nil

        else {

            throw paymentError(
                "Thông tin ngân hàng không hợp lệ."
            )
        }

        guard Auth.auth().currentUser?.uid == uid else {

            throw paymentError(
                "Phiên đăng nhập đã thay đổi."
            )
        }

        // Nội dung chỉ dùng xem trước.
        // Chưa phải mã giao dịch chính thức.

        return VaccinationPaymentInfo(

            clinicId: clinicId,
            scheduleId: scheduleId,

            bankId: bankId,
            bankName: bankName,
            accountNumber: accountNumber,
            accountName: accountName,

            amount: amount,
            transferContent: "TEST QR"
        )
    }
    // MARK: - Lấy giao dịch đã đăng ký

    func fetchBookingPayment(
        scheduleId: String
    ) async throws -> VaccinationPaymentInfo {

        guard let uid = Auth.auth().currentUser?.uid else {

            throw paymentError("Bạn chưa đăng nhập.")
        }

        guard !scheduleId.isEmpty,
              !scheduleId.contains("/") else {

            throw paymentError("Mã lịch tiêm không hợp lệ.")
        }

        let bookingId = "\(uid)__\(scheduleId)"

        let snapshot = try await db
            .collection("vaccinationBookings")
            .document(bookingId)
            .getDocument(source: .server)

        guard let data = snapshot.data(),

              data["patientId"] as? String == uid,

              data["scheduleId"] as? String == scheduleId,

              data["status"] as? String == "pending",

              data["paymentStatus"] as? String == "unpaid",

              data["paymentTestMode"] as? Bool == true,

              let clinicId = data["clinicId"] as? String,

              let amount = data["amount"] as? Int,

              amount > 0,

              data["currency"] as? String == "VND",

              let bankId = data["paymentBankId"] as? String,

              let bankName = data["paymentBankName"] as? String,

              let accountNumber =
                data["paymentAccountNumber"] as? String,

              let accountName =
                data["paymentAccountName"] as? String,

              let paymentCode = data["paymentCode"] as? String,

              bankId.range(
                of: "^[A-Z0-9]{2,12}$",
                options: .regularExpression
              ) != nil,

              accountNumber.range(
                of: "^[0-9]{4,19}$",
                options: .regularExpression
              ) != nil,

              paymentCode.range(
                of: "^TC[A-F0-9]{20}$",
                options: .regularExpression
              ) != nil,

              let scheduledAt = data["scheduledAt"] as? Timestamp,

              scheduledAt.dateValue() > Date(),

              Auth.auth().currentUser?.uid == uid

        else {

            throw paymentError(
                "Không tìm thấy giao dịch đang chờ thanh toán hợp lệ."
            )
        }

        return VaccinationPaymentInfo(

            clinicId: clinicId,

            scheduleId: scheduleId,

            bankId: bankId,

            bankName: bankName,

            accountNumber: accountNumber,

            accountName: accountName,

            amount: amount,

            transferContent: paymentCode
        )
    }

    // MARK: - Gửi yêu cầu xác minh thử nghiệm

    func submitPayment(
        scheduleId: String,
        paymentCode: String
    ) async throws {

        guard let uid = Auth.auth().currentUser?.uid else {

            throw paymentError("Bạn chưa đăng nhập.")
        }

        guard !scheduleId.isEmpty,
              !scheduleId.contains("/") else {

            throw paymentError("Mã lịch tiêm không hợp lệ.")
        }

        let bookingId = "\(uid)__\(scheduleId)"

        let bookingRef = db
            .collection("vaccinationBookings")
            .document(bookingId)

        _ = try await db.runTransaction {
            transaction, errorPointer -> Any? in

            do {

                let snapshot = try transaction.getDocument(
                    bookingRef
                )

                guard let data = snapshot.data(),

                      Auth.auth().currentUser?.uid == uid,

                      data["patientId"] as? String == uid,

                      data["scheduleId"] as? String == scheduleId,

                      data["paymentCode"] as? String == paymentCode,

                      data["status"] as? String == "pending",

                      data["paymentStatus"] as? String == "unpaid",

                      data["paymentTestMode"] as? Bool == true,

                      let scheduledAt = data["scheduledAt"] as? Timestamp,

                      scheduledAt.dateValue() > Date()

                else {

                    throw self.paymentError(
                        "Giao dịch không hợp lệ hoặc đã được gửi xác minh."
                    )
                }

                transaction.updateData(

                    [

                        "paymentStatus": "pendingVerification",

                        "paymentSubmittedAt":
                            FieldValue.serverTimestamp(),

                        "updatedAt":
                            FieldValue.serverTimestamp()
                    ],

                    forDocument: bookingRef
                )

                return nil

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }
        }
    }

    // MARK: - Error

    private func paymentError(
        _ message: String
    ) -> NSError {

        NSError(
            domain: "VaccinationPayment",
            code: 400,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }
}
