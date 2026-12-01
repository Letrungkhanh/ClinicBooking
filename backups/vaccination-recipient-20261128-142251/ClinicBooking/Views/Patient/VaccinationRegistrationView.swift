import SwiftUI

struct VaccinationRegistrationView: View {

    let schedule: VaccinationSchedule

    let viewModel: VaccinationViewModel

    @State private var patientName = ""

    @State private var phoneNumber = ""

    @State private var note = ""

    @State private var showPayment = false

    @State private var showError = false

    @State private var paymentPreview: VaccinationPaymentInfo?

    @State private var isLoadingPrice = true

    @State private var priceError = ""

    private let paymentService = VaccinationPaymentService()

    private var existingBooking: VaccinationBooking? {

        viewModel.myBookings.first {
            $0.scheduleId == schedule.id &&
            $0.status == .pending &&
            $0.paymentStatus == .unpaid
        }
    }

    private var canRegister: Bool {

        !patientName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty &&

        !phoneNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty &&

        schedule.remainingSlots > 0 &&

        paymentPreview != nil &&

        !isLoadingPrice &&

        !viewModel.isRegistering
    }

    var body: some View {

        Form {

            // MARK: - Thông tin lịch tiêm

            Section("Thông tin lịch tiêm") {

                LabeledContent(
                    "Vắc-xin",
                    value: schedule.vaccineName
                )

                LabeledContent(
                    "Phòng khám",
                    value: schedule.clinicName
                )

                LabeledContent(
                    "Bác sĩ",
                    value: schedule.doctorName
                )

                LabeledContent(
                    "Ngày tiêm",
                    value: schedule.startAt.formatted(
                        date: .abbreviated,
                        time: .omitted
                    )
                )

                LabeledContent(
                    "Giờ bắt đầu",
                    value: schedule.startAt.formatted(
                        date: .omitted,
                        time: .shortened
                    )
                )

                LabeledContent(
                    "Số chỗ còn lại",
                    value: "\(schedule.remainingSlots)"
                )
            }

            // MARK: - Thông tin bệnh nhân

            Section("Thông tin người đăng ký") {

                TextField(
                    "Họ và tên",
                    text: $patientName
                )
                .textContentType(.name)

                TextField(
                    "Số điện thoại",
                    text: $phoneNumber
                )
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)

                TextField(
                    "Ghi chú (không bắt buộc)",
                    text: $note,
                    axis: .vertical
                )
                .lineLimit(2...4)
            }
            .disabled(
                viewModel.isRegistering ||
                existingBooking != nil
            )

            // MARK: - Thanh toán

            Section("Thông tin thanh toán") {

                if isLoadingPrice {

                    ProgressView("Đang tải chi phí...")

                } else if let info = paymentPreview {

                    LabeledContent("Phí tiêm chủng") {

                        Text(info.formattedAmount)
                            .fontWeight(.bold)
                            .foregroundStyle(.blue)
                    }

                    LabeledContent("Phương thức") {

                        Label(
                            "VietQR",
                            systemImage: "qrcode"
                        )
                        .foregroundStyle(.blue)
                    }

                } else {

                    Text(priceError)
                        .font(.footnote)
                        .foregroundStyle(.red)

                    Button("Tải lại") {

                        Task {
                            await loadPrice()
                        }
                    }
                }

                Label(
                    "Chế độ thanh toán thử nghiệm",
                    systemImage: "info.circle"
                )
                .font(.footnote)
                .foregroundStyle(.orange)
            }

            // MARK: - Nút đăng ký

            Section {

                Button {

                    if existingBooking != nil {

                        showPayment = true

                    } else {

                        Task {
                            await register()
                        }
                    }

                } label: {

                    HStack {

                        Spacer()

                        if viewModel.isRegistering {

                            ProgressView()

                        } else {

                            Image(systemName: "qrcode")

                            Text(
                                existingBooking != nil
                                ? "Tiếp tục thanh toán"
                                : "Đăng ký và thanh toán"
                            )
                            .fontWeight(.semibold)
                        }

                        Spacer()
                    }
                }
                .disabled(
                    viewModel.isRegistering ||
                    (existingBooking == nil && !canRegister)
                )
            }

            Section {

                Text(
                    "Hệ thống sẽ giữ một suất tiêm sau khi đăng ký. "
                    + "Lịch tiêm chỉ được xác nhận sau khi phòng khám "
                    + "kiểm tra thanh toán. Hiện tại không chuyển tiền thật."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Đăng ký tiêm chủng")
        .navigationBarTitleDisplayMode(.inline)

        .navigationDestination(
            isPresented: $showPayment
        ) {

            VaccinationPaymentView(
                scheduleId: schedule.id
            )
        }

        .task {

            await loadPrice()
        }

        .alert(
            "Không thể đăng ký",
            isPresented: $showError
        ) {

            Button("Đóng", role: .cancel) {

                viewModel.clearMessages()
            }

        } message: {

            Text(
                viewModel.errorMessage ??
                "Vui lòng thử lại sau."
            )
        }
    }

    // MARK: - Tải giá

    @MainActor
    private func loadPrice() async {

        isLoadingPrice = true

        priceError = ""

        paymentPreview = nil

        defer {
            isLoadingPrice = false
        }

        do {

            paymentPreview = try await paymentService
                .fetchPaymentPreview(
                    scheduleId: schedule.id
                )

        } catch {

            priceError = error.localizedDescription
        }
    }

    // MARK: - Đăng ký

    @MainActor
    private func register() async {

        guard canRegister else { return }

        let success = await viewModel.registerForVaccination(

            scheduleId: schedule.id,

            patientName: patientName,

            phoneNumber: phoneNumber,

            note: note
        )

        if success {

            showPayment = true

        } else {

            showError = true
        }
    }
}
