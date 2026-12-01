import Foundation
import FirebaseAuth
import FirebaseFirestore
import CryptoKit

final class VaccinationPackageBookingService {

    private let db = Firestore.firestore()

    private func failure(_ message: String) -> NSError {

        NSError(
            domain: "VaccinationPackageBooking",
            code: 400,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }

    // MARK: - Kiểm tra độ tuổi

    static func ageInMonths(
        dateOfBirth: Date,
        at date: Date = Date()
    ) -> Int {

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone =
            TimeZone(identifier: "Asia/Ho_Chi_Minh")!

        let birthday = calendar.startOfDay(
            for: dateOfBirth
        )

        let today = calendar.startOfDay(for: date)

        guard birthday <= today else {
            return -1
        }

        return calendar.dateComponents(
            [.month],
            from: birthday,
            to: today
        ).month ?? -1
    }

    // MARK: - Đăng ký gói tiêm

    func register(
        listing: VaccinationPackageListing,
        recipient: VaccinationRecipient
    ) async throws -> String {

        guard let patientId = Auth.auth().currentUser?.uid else {

            throw failure("Bạn chưa đăng nhập.")
        }

        guard recipient.isValid else {

            throw failure(
                "Thông tin người được tiêm không hợp lệ."
            )
        }

        let selectedPackage = listing.package

        guard selectedPackage.isValid,
              !selectedPackage.id.isEmpty,
              !selectedPackage.id.contains("/") else {

            throw failure("Gói tiêm không hợp lệ.")
        }

        // Một tài khoản có một phiếu đăng ký
        // cho mỗi gói trong phiên bản hiện tại.

        let rawKey = "\(patientId)|\(selectedPackage.id)"

        let bookingId = SHA256.hash(
            data: Data(rawKey.utf8)
        ).map {
            String(format: "%02x", $0)
        }.joined()

        let bookingRef = db
            .collection("vaccinationPackageBookings")
            .document(bookingId)

        let packageRef = db
            .collection("vaccinationPackages")
            .document(selectedPackage.id)

        let userRef = db
            .collection("users")
            .document(patientId)

        let paymentCode = "GT" + UUID()
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .prefix(20)
            .uppercased()

        _ = try await db.runTransaction {
            transaction, errorPointer -> Any? in

            do {

                let userSnapshot = try transaction
                    .getDocument(userRef)

                let packageSnapshot = try transaction
                    .getDocument(packageRef)

                let bookingSnapshot = try transaction
                    .getDocument(bookingRef)

                guard Auth.auth().currentUser?.uid == patientId,
                      let user = userSnapshot.data(),
                      user["role"] as? String == "patient",
                      user["isActive"] as? Bool != false else {

                    throw self.failure(
                        "Tài khoản không có quyền đăng ký."
                    )
                }

                guard !bookingSnapshot.exists else {

                    throw self.failure(
                        "Bạn đã có phiếu đăng ký cho gói tiêm này."
                    )
                }

                guard packageSnapshot.exists else {

                    throw self.failure(
                        "Gói tiêm không còn tồn tại."
                    )
                }

                var package = try packageSnapshot.data(
                    as: VaccinationPackage.self
                )

                package.id = packageSnapshot.documentID

                guard package.isValid,
                      package.clinicId == selectedPackage.clinicId,
                      package.revision == selectedPackage.revision,
                      package.packagePrice ==
                        selectedPackage.packagePrice else {

                    throw self.failure(
                        "Gói tiêm đã thay đổi. Vui lòng tải lại."
                    )
                }

                // Kiểm tra độ tuổi hiện tại

                let age = Self.ageInMonths(
                    dateOfBirth: recipient.dateOfBirth
                )

                guard age >= package.minAgeMonths else {

                    throw self.failure(
                        "Người được tiêm chưa đủ độ tuổi của gói."
                    )
                }

                if let maxAge = package.maxAgeMonths,
                   age > maxAge {

                    throw self.failure(
                        "Người được tiêm vượt độ tuổi của gói."
                    )
                }

                // Kiểm tra phòng khám

                let clinicRef = self.db
                    .collection("clinics")
                    .document(package.clinicId)

                let clinicSnapshot = try transaction
                    .getDocument(clinicRef)

                guard let clinic = clinicSnapshot.data(),
                      clinic["isActive"] as? Bool == true,
                      let clinicName = clinic["name"] as? String,
                      !clinicName.isEmpty else {

                    throw self.failure(
                        "Phòng khám hiện không hoạt động."
                    )
                }

                // Kiểm tra các vaccine thành phần

                for item in package.items {

                    let vaccineRef = self.db
                        .collection("vaccines")
                        .document(item.vaccineId)

                    let vaccineSnapshot = try transaction
                        .getDocument(vaccineRef)

                    guard let vaccine = vaccineSnapshot.data(),
                          vaccine["clinicId"] as? String ==
                            package.clinicId,
                          vaccine["isActive"] as? Bool != false,
                          let price = vaccine["price"] as? Int,
                          price > 0 else {

                        throw self.failure(
                            "Vaccine \(item.vaccineName) hiện không khả dụng."
                        )
                    }
                }

                // Đọc cấu hình thanh toán

                let settingsRef = self.db
                    .collection("clinicPaymentSettings")
                    .document(package.clinicId)

                let settingsSnapshot = try transaction
                    .getDocument(settingsRef)

                guard let settings = settingsSnapshot.data(),

                      settings["clinicId"] as? String ==
                        package.clinicId,

                      let bankId = settings["bankId"] as? String,

                      let bankName = settings["bankName"] as? String,

                      let accountNumber =
                        settings["accountNumber"] as? String,

                      let accountName =
                        settings["accountName"] as? String,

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
                      ).isEmpty else {

                    throw self.failure(
                        "Phòng khám chưa cấu hình thanh toán hợp lệ."
                    )
                }

                // Tạo danh sách các mũi dự kiến

                let doses: [[String: Any]] =
                    package.timeline.map { dose in

                        [
                            "id": dose.id,
                            "vaccineId": dose.vaccineId,
                            "vaccineName": dose.vaccineName,
                            "doseNumber": dose.doseNumber,
                            "offsetDays": dose.offsetDays,
                            "status": "planned"
                        ]
                    }

                // Lưu thông tin vaccine tại thời điểm đăng ký

                let packageItems: [[String: Any]] =
                    package.items.map { item in

                        [
                            "vaccineId": item.vaccineId,
                            "vaccineName": item.vaccineName,
                            "manufacturer": item.manufacturer,
                            "doseCount": item.doseCount,
                            "firstDoseOffsetDays":
                                item.firstDoseOffsetDays,
                            "doseIntervalsDays":
                                item.doseIntervalsDays,
                            "unitPrice": item.unitPrice,
                            "totalPrice": item.totalPrice
                        ]
                    }

                let data: [String: Any] = [

                    "patientId": patientId,

                    "patientName": recipient.fullName,

                    "phoneNumber": recipient.phoneNumber,

                    "recipient": recipient.firestoreData,

                    "packageId": package.id,

                    "packageRevision": package.revision,

                    "packageName": package.name,

                    "packageCode": package.code,

                    "clinicId": package.clinicId,

                    "clinicName": clinicName,

                    "packageItems": packageItems,

                    "totalDoses": package.totalDoses,

                    "durationDays": package.durationDays,

                    "doses": doses,

                    "amount": package.packagePrice,

                    "originalPrice": package.originalPrice,

                    "currency": "VND",

                    "status": "pending",

                    "paymentStatus": "unpaid",

                    "paymentMethod": "vietqr",

                    "paymentCode": paymentCode,

                    "paymentTestMode": true,

                    "paymentBankId": bankId,

                    "paymentBankName": bankName,

                    "paymentAccountNumber": accountNumber,

                    "paymentAccountName": accountName,

                    "createdAt": FieldValue.serverTimestamp(),

                    "updatedAt": FieldValue.serverTimestamp()
                ]

                transaction.setData(
                    data,
                    forDocument: bookingRef
                )

                return nil

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }
        }

        return bookingId
    }
}
