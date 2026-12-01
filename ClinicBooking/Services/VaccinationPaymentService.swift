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


enum VaccinationPaymentTarget: Hashable {

    case single(scheduleId: String)
    case package(bookingId: String)

    var identifier: String {
        switch self {
        case .single(let scheduleId):
            return scheduleId
        case .package(let bookingId):
            return bookingId
        }
    }

    var collectionName: String {
        switch self {
        case .single:
            return "vaccinationBookings"
        case .package:
            return "vaccinationPackageBookings"
        }
    }

    var isPackage: Bool {
        switch self {
        case .single:
            return false
        case .package:
            return true
        }
    }

    func documentId(uid: String) -> String {
        switch self {
        case .single(let scheduleId):
            return "\(uid)__\(scheduleId)"
        case .package(let bookingId):
            return bookingId
        }
    }
}

enum VaccinationPaymentMethod: String, CaseIterable, Identifiable {

    case vietqr
    case cash

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vietqr:
            return "Chuyển khoản VietQR"
        case .cash:
            return "Thanh toán tại phòng khám"
        }
    }
}

struct VaccinationPaymentInfo {

    let clinicId: String
    let scheduleId: String

    let bankId: String
    let bankName: String
    let accountNumber: String
    let accountName: String

    let amount: Int
    let transferContent: String

    var serviceName: String = ""
    var patientName: String = ""
    var clinicName: String = ""
    var paymentMethod: String = "vietqr"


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

    // MARK: - Xác định phiếu thanh toán

    private func bookingReference(
        target: VaccinationPaymentTarget,
        uid: String
    ) throws -> DocumentReference {

        guard !target.identifier.isEmpty,
              !target.identifier.contains("/") else {

            throw paymentError(
                "Mã đăng ký không hợp lệ."
            )
        }

        return db
            .collection(target.collectionName)
            .document(target.documentId(uid: uid))
    }

    // MARK: - Kiểm tra phiếu đăng ký

    private func validateBooking(
        _ data: [String: Any],
        target: VaccinationPaymentTarget,
        uid: String
    ) throws {

        guard Auth.auth().currentUser?.uid == uid,

              data["patientId"] as? String == uid,

              data["status"] as? String == "pending",

              data["paymentStatus"] as? String == "unpaid",

              data["paymentTestMode"] as? Bool == true,

              data["currency"] as? String == "VND",

              let amount = data["amount"] as? Int,

              amount > 0 else {

            throw paymentError(
                "Phiếu không còn ở trạng thái chờ thanh toán."
            )
        }

        if case .single(let scheduleId) = target {

            guard data["scheduleId"] as? String == scheduleId,

                  let scheduledAt =
                    data["scheduledAt"] as? Timestamp,

                  scheduledAt.dateValue() > Date() else {

                throw paymentError(
                    "Lịch tiêm không còn hợp lệ."
                )
            }

        } else {

            guard let packageId =
                    data["packageId"] as? String,

                  !packageId.isEmpty else {

                throw paymentError(
                    "Thông tin gói tiêm không hợp lệ."
                )
            }
        }
    }

    // MARK: - Đọc thông tin thanh toán

    func fetchBookingPayment(
        target: VaccinationPaymentTarget
    ) async throws -> VaccinationPaymentInfo {

        guard let uid = Auth.auth().currentUser?.uid else {

            throw paymentError("Bạn chưa đăng nhập.")
        }

        let ref = try bookingReference(
            target: target,
            uid: uid
        )

        let snapshot = try await ref.getDocument(
            source: .server
        )

        guard let data = snapshot.data() else {

            throw paymentError(
                "Không tìm thấy phiếu đăng ký."
            )
        }

        try validateBooking(
            data,
            target: target,
            uid: uid
        )

        let pattern = target.isPackage
            ? "^GT[A-F0-9]{20}$"
            : "^TC[A-F0-9]{20}$"

        guard let clinicId =
                data["clinicId"] as? String,

              let amount =
                data["amount"] as? Int,

              let bankId =
                data["paymentBankId"] as? String,

              let bankName =
                data["paymentBankName"] as? String,

              let accountNumber =
                data["paymentAccountNumber"] as? String,

              let accountName =
                data["paymentAccountName"] as? String,

              let paymentCode =
                data["paymentCode"] as? String,

              bankId.range(
                of: "^[A-Z0-9]{2,12}$",
                options: .regularExpression
              ) != nil,

              accountNumber.range(
                of: "^[0-9]{4,19}$",
                options: .regularExpression
              ) != nil,

              paymentCode.range(
                of: pattern,
                options: .regularExpression
              ) != nil,

              !accountName.isEmpty else {

            throw paymentError(
                "Thông tin thanh toán không hợp lệ."
            )
        }

        return VaccinationPaymentInfo(

            clinicId: clinicId,

            scheduleId: target.identifier,

            bankId: bankId,

            bankName: bankName,

            accountNumber: accountNumber,

            accountName: accountName,

            amount: amount,

            transferContent: paymentCode,

            serviceName:
                data[
                    target.isPackage
                    ? "packageName"
                    : "vaccineName"
                ] as? String ?? "Tiêm chủng",

            patientName:
                data["patientName"] as? String ?? "",

            clinicName:
                data["clinicName"] as? String ?? "",

            paymentMethod:
                data["paymentMethod"] as? String ?? "vietqr"
        )
    }

    // MARK: - Gửi xác nhận thanh toán

    func submitPayment(
        target: VaccinationPaymentTarget,
        paymentCode: String,
        method: VaccinationPaymentMethod
    ) async throws {

        guard let uid = Auth.auth().currentUser?.uid else {

            throw paymentError("Bạn chưa đăng nhập.")
        }

        let ref = try bookingReference(
            target: target,
            uid: uid
        )

        _ = try await db.runTransaction {
            transaction, errorPointer -> Any? in

            do {

                let snapshot = try transaction
                    .getDocument(ref)

                guard let data = snapshot.data() else {

                    throw self.paymentError(
                        "Không tìm thấy phiếu đăng ký."
                    )
                }

                try self.validateBooking(
                    data,
                    target: target,
                    uid: uid
                )

                guard data["paymentCode"] as? String
                        == paymentCode else {

                    throw self.paymentError(
                        "Mã thanh toán không hợp lệ."
                    )
                }

                var updates: [String: Any] = [

                    "paymentMethod": method.rawValue,

                    "updatedAt":
                        FieldValue.serverTimestamp()
                ]

                if method == .vietqr {

                    updates["paymentStatus"] =
                        "pendingVerification"

                    updates["paymentSubmittedAt"] =
                        FieldValue.serverTimestamp()

                } else {

                    updates["paymentStatus"] = "unpaid"

                    updates["paymentSubmittedAt"] =
                        FieldValue.delete()
                }

                transaction.updateData(
                    updates,
                    forDocument: ref
                )

                return nil

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }
        }
    }

    // MARK: - Tương thích với màn hình cũ

    func fetchBookingPayment(
        scheduleId: String
    ) async throws -> VaccinationPaymentInfo {

        try await fetchBookingPayment(
            target: .single(scheduleId: scheduleId)
        )
    }

    func submitPayment(
        scheduleId: String,
        paymentCode: String
    ) async throws {

        try await submitPayment(
            target: .single(scheduleId: scheduleId),
            paymentCode: paymentCode,
            method: .vietqr
        )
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
