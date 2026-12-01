import SwiftUI

struct VaccinationPackageRegistrationView: View {

    let listing: VaccinationPackageListing

    @State private var viewModel =
        VaccinationPackageBookingViewModel()

    @State private var recipientId = UUID().uuidString

    @State private var relationship:
        VaccinationRelationship = .myself

    @State private var fullName = ""

    @State private var dateOfBirth = Date()

    @State private var gender = ""

    @State private var phoneNumber = ""

    @State private var healthNote = ""

    @State private var birthdayConfirmed = false

    @State private var authorized = false

    @State private var showError = false
    @State private var showPayment = false

    private var package: VaccinationPackage {

        listing.package
    }

    private var recipient: VaccinationRecipient {

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone =
            TimeZone(identifier: "Asia/Ho_Chi_Minh")!

        return VaccinationRecipient(
            id: recipientId,
            fullName: fullName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            dateOfBirth: calendar.startOfDay(
                for: dateOfBirth
            ),
            gender: gender,
            relationship: relationship,
            phoneNumber: phoneNumber.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            healthNote: healthNote
        )
    }

    private var ageInMonths: Int {

        VaccinationPackageBookingService.ageInMonths(
            dateOfBirth: recipient.dateOfBirth
        )
    }

    private var isAgeEligible: Bool {

        guard ageInMonths >= package.minAgeMonths else {
            return false
        }

        if let maxAge = package.maxAgeMonths {
            return ageInMonths <= maxAge
        }

        return true
    }

    private var canRegister: Bool {

        recipient.isValid &&
        birthdayConfirmed &&
        isAgeEligible &&
        (relationship == .myself || authorized) &&
        !viewModel.isRegistering &&
        viewModel.bookingId == nil
    }

    var body: some View {

        Form {

            Section("Thông tin gói tiêm") {

                Text(package.name)
                    .font(.headline)

                LabeledContent(
                    "Phòng khám",
                    value: listing.clinicName
                )

                LabeledContent(
                    "Đối tượng",
                    value: package.targetGroup
                )

                LabeledContent(
                    "Độ tuổi",
                    value: package.ageDescription
                )

                LabeledContent(
                    "Số mũi",
                    value: "\(package.totalDoses)"
                )

                LabeledContent(
                    "Liệu trình dự kiến",
                    value: "\(package.durationDays) ngày"
                )
            }

            VaccinationRecipientForm(
                relationship: $relationship,
                fullName: $fullName,
                dateOfBirth: $dateOfBirth,
                gender: $gender,
                phoneNumber: $phoneNumber,
                healthNote: $healthNote,
                birthdayConfirmed: $birthdayConfirmed,
                authorized: $authorized
            )
            .disabled(
                viewModel.isRegistering ||
                viewModel.bookingId != nil
            )
            .onChange(of: relationship) { _, _ in

                fullName = ""
                phoneNumber = ""
                gender = ""
                healthNote = ""
                dateOfBirth = Date()
                birthdayConfirmed = false
                authorized = false
                recipientId = UUID().uuidString
            }

            if birthdayConfirmed {

                Section("Kiểm tra độ tuổi") {

                    Label(
                        isAgeEligible
                            ? "Phù hợp độ tuổi của gói"
                            : "Không phù hợp độ tuổi của gói",
                        systemImage: isAgeEligible
                            ? "checkmark.circle.fill"
                            : "exclamationmark.circle.fill"
                    )
                    .foregroundStyle(
                        isAgeEligible ? Color.green : Color.red
                    )

                    Text(
                        "Độ tuổi hiện tại: \(ageInMonths) tháng"
                    )
                    .font(.footnote)

                    Text(
                        "Phòng khám sẽ đánh giá điều kiện " +
                        "tiêm chủng trước khi thực hiện."
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }

            Section("Chi phí đăng ký") {

                LabeledContent("Tổng thanh toán") {

                    Text(package.formattedPrice)
                        .font(.title3.bold())
                        .foregroundStyle(.blue)
                }

                Label(
                    "Thanh toán thử nghiệm",
                    systemImage: "info.circle"
                )
                .foregroundStyle(.orange)
                .font(.footnote)
            }

            Section {

                Text(
                    "Đăng ký gói chưa đồng nghĩa với việc " +
                    "đã đặt lịch từng mũi. Phòng khám sẽ " +
                    "xác nhận và bố trí lịch tiêm phù hợp."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }

            if let bookingId = viewModel.bookingId {

                Section {

                    Label(
                        "Đăng ký thành công",
                        systemImage: "checkmark.circle.fill"
                    )
                    .font(.headline)
                    .foregroundStyle(.green)

                    LabeledContent(
                        "Trạng thái",
                        value: "Chờ xác nhận"
                    )

                    LabeledContent(
                        "Thanh toán",
                        value: "Chưa thanh toán"
                    )

                    Button("Tiếp tục thanh toán") {
                        showPayment = true
                    }

                    Text("Mã phiếu: \(bookingId)")
                        .font(.caption2)
                        .textSelection(.enabled)

                    Text(
                        "Phiếu đăng ký đã được lưu. " +
                        "Chưa thực hiện chuyển tiền."
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }

            } else {

                Section {

                    Button {

                        Task {

                            let success =
                                await viewModel.register(
                                    listing: listing,
                                    recipient: recipient
                                )

                            if success {
                                showPayment = true
                            } else {
                                showError = true
                            }
                        }

                    } label: {

                        HStack {

                            Spacer()

                            if viewModel.isRegistering {

                                ProgressView()

                            } else {

                                Label(
                                    "Xác nhận đăng ký gói",
                                    systemImage:
                                        "checkmark.circle"
                                )
                                .font(.headline)
                            }

                            Spacer()
                        }
                    }
                    .disabled(!canRegister)
                }
            }
        }
        .navigationTitle("Đăng ký gói tiêm")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(
            isPresented: $showPayment
        ) {
            if let bookingId = viewModel.bookingId {

                VaccinationPaymentView(
                    target: .package(
                        bookingId: bookingId
                    )
                )
            }
        }
        .alert(
            "Không thể đăng ký",
            isPresented: $showError
        ) {

            Button("Đóng", role: .cancel) {
                viewModel.errorMessage = nil
            }

        } message: {

            Text(
                viewModel.errorMessage ??
                "Vui lòng thử lại."
            )
        }
    }
}
