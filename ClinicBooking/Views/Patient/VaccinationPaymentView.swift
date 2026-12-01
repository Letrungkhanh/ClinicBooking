import SwiftUI
import UIKit

struct VaccinationPaymentView: View {

    let target: VaccinationPaymentTarget

    init(scheduleId: String) {
        self.target = .single(scheduleId: scheduleId)
    }

    init(target: VaccinationPaymentTarget) {
        self.target = target
    }

    @Environment(\.dismiss) private var dismiss

    @State private var paymentInfo: VaccinationPaymentInfo?
    @State private var selectedMethod: VaccinationPaymentMethod = .vietqr

    @State private var isLoading = true
    @State private var isSubmitting = false
    @State private var isSubmitted = false

    @State private var errorMessage = ""
    @State private var submitError = ""
    @State private var copiedMessage = ""

    private let service = VaccinationPaymentService()

    private let blue = Color(
        red: 0.08,
        green: 0.46,
        blue: 0.95
    )

    var body: some View {

        Group {

            if isSubmitted, let info = paymentInfo {

                VaccinationSuccessView(
                    info: info,
                    method: selectedMethod
                )

            } else {

                paymentContent
            }
        }
        .navigationTitle(
            isSubmitted
            ? "Kết quả đăng ký"
            : "Thanh toán tiêm chủng"
        )
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(
            isSubmitted || isSubmitting
        )
        .toolbar(.visible, for: .navigationBar)
        .task(id: target) {
            if !isSubmitted {
                await loadPayment()
            }
        }
        .alert(
            "Đã sao chép",
            isPresented: Binding(
                get: { !copiedMessage.isEmpty },
                set: {
                    if !$0 {
                        copiedMessage = ""
                    }
                }
            )
        ) {
            Button("Đóng", role: .cancel) {
                copiedMessage = ""
            }
        } message: {
            Text(copiedMessage)
        }
    }

    // MARK: - Nội dung thanh toán

    private var paymentContent: some View {

        ScrollView {

            VStack(spacing: 18) {

                if isLoading {

                    ProgressView("Đang tải thanh toán...")
                        .padding(40)

                } else if let info = paymentInfo {

                    amountSection(info)

                    methodSection

                    if selectedMethod == .vietqr {

                        qrSection(info)

                        bankSection(info)

                    } else {

                        cashSection
                    }

                    instructionSection

                    if !submitError.isEmpty {

                        Text(submitError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    submitButton(info)

                    Button("Thanh toán sau") {
                        dismiss()
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(blue)
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(
                        Color(uiColor: .secondarySystemGroupedBackground)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 14)
                    )
                    .disabled(isSubmitting)

                } else {

                    errorSection
                }
            }
            .padding(16)
        }
        .background(
            Color(uiColor: .systemGroupedBackground)
        )
    }

    // MARK: - Thông tin đăng ký

    private func amountSection(
        _ info: VaccinationPaymentInfo
    ) -> some View {

        VStack(spacing: 14) {

            Image(systemName: "creditcard.fill")
                .font(.system(size: 32))
                .foregroundStyle(blue)

            Text(info.serviceName)
                .font(.headline)
                .multilineTextAlignment(.center)

            Text("Tổng thanh toán")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(info.formattedAmount)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(blue)

            Divider()

            LabeledContent(
                "Người được tiêm",
                value: info.patientName
            )

            LabeledContent(
                "Phòng khám",
                value: info.clinicName
            )

            Label(
                "Giao dịch thử nghiệm",
                systemImage: "info.circle"
            )
            .font(.caption.bold())
            .foregroundStyle(.orange)
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Phương thức thanh toán

    private var methodSection: some View {

        VStack(alignment: .leading, spacing: 14) {

            Text("Phương thức thanh toán")
                .font(.headline)

            ForEach(
                VaccinationPaymentMethod.allCases
            ) { method in

                Button {

                    selectedMethod = method
                    submitError = ""

                } label: {

                    HStack(spacing: 12) {

                        Image(
                            systemName: method == .vietqr
                            ? "qrcode"
                            : "banknote.fill"
                        )
                        .font(.title2)
                        .foregroundStyle(blue)
                        .frame(width: 36)

                        VStack(
                            alignment: .leading,
                            spacing: 5
                        ) {

                            Text(method.title)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)

                            Text(
                                method == .vietqr
                                ? "Chuyển khoản ngân hàng"
                                : "Thanh toán trực tiếp khi đến"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(
                            systemName:
                                selectedMethod == method
                                ? "checkmark.circle.fill"
                                : "circle"
                        )
                        .foregroundStyle(
                            selectedMethod == method
                            ? blue
                            : Color.gray
                        )
                    }
                    .padding(14)
                    .background(
                        selectedMethod == method
                        ? blue.opacity(0.08)
                        : Color(uiColor: .systemBackground)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
                    .overlay {

                        RoundedRectangle(cornerRadius: 12)
                            .stroke(
                                selectedMethod == method
                                ? blue
                                : Color.gray.opacity(0.2),
                                lineWidth: 1
                            )
                    }
                }
                .buttonStyle(.plain)
                .disabled(isSubmitting)
            }
        }
        .padding(18)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - VietQR

    private func qrSection(
        _ info: VaccinationPaymentInfo
    ) -> some View {

        VStack(spacing: 14) {

            Text("Mã VietQR")
                .font(.headline)

            AsyncImage(url: info.qrURL) { phase in

                switch phase {

                case .empty:

                    ProgressView()
                        .frame(height: 260)

                case .success(let image):

                    image
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 280)

                case .failure:

                    VStack(spacing: 12) {

                        Image(systemName: "qrcode")
                            .font(.system(size: 50))
                            .foregroundStyle(.gray)

                        Text("Không tải được mã QR")
                            .font(.subheadline)
                    }
                    .frame(height: 200)

                @unknown default:

                    EmptyView()
                }
            }

            Text("QR xem trước – Không chuyển tiền thật")
                .font(.caption.bold())
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Thông tin ngân hàng

    private func bankSection(
        _ info: VaccinationPaymentInfo
    ) -> some View {

        VStack(alignment: .leading, spacing: 16) {

            Label(
                "Thông tin chuyển khoản",
                systemImage: "building.columns.fill"
            )
            .font(.headline)
            .foregroundStyle(blue)

            Divider()

            informationRow(
                title: "Ngân hàng",
                value: info.bankName
            )

            Divider()

            informationRow(
                title: "Số tài khoản",
                value: info.accountNumber
            )

            Divider()

            informationRow(
                title: "Chủ tài khoản",
                value: info.accountName
            )

            Divider()

            informationRow(
                title: "Số tiền",
                value: info.formattedAmount
            )

            Divider()

            informationRow(
                title: "Nội dung chuyển khoản",
                value: info.transferContent
            )
        }
        .padding(20)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    private func informationRow(
        title: String,
        value: String
    ) -> some View {

        HStack(spacing: 12) {

            VStack(alignment: .leading, spacing: 6) {

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(value)
                    .font(.subheadline.bold())
                    .textSelection(.enabled)
            }

            Spacer()

            Button {

                UIPasteboard.general.string = value
                copiedMessage = value

            } label: {

                Image(systemName: "doc.on.doc")
                    .foregroundStyle(blue)
                    .padding(10)
                    .background(blue.opacity(0.08))
                    .clipShape(
                        RoundedRectangle(cornerRadius: 10)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Thanh toán trực tiếp

    private var cashSection: some View {

        VStack(spacing: 14) {

            Image(systemName: "banknote.fill")
                .font(.system(size: 42))
                .foregroundStyle(blue)

            Text("Thanh toán tại phòng khám")
                .font(.headline)

            Text(
                "Bạn có thể thanh toán trực tiếp tại phòng khám. Phiếu đăng ký vẫn ở trạng thái chưa thanh toán."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Lưu ý

    private var instructionSection: some View {

        HStack(alignment: .top, spacing: 12) {

            Image(systemName: "info.circle.fill")
                .foregroundStyle(blue)

            VStack(alignment: .leading, spacing: 8) {

                Text("Lưu ý")
                    .font(.subheadline.bold())

                Text(
                    target.isPackage
                    ? "Phòng khám sẽ xác nhận và bố trí lịch tiêm từng mũi sau khi xử lý đăng ký."
                    : "Lịch tiêm sẽ được phòng khám xác nhận sau khi xử lý đăng ký."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)

                Text("Không thực hiện chuyển tiền thật.")
                    .font(.footnote.bold())
                    .foregroundStyle(.orange)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(blue.opacity(0.08))
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - Xác nhận

    private func submitButton(
        _ info: VaccinationPaymentInfo
    ) -> some View {

        Button {

            Task {
                await submitPayment(info)
            }

        } label: {

            HStack(spacing: 10) {

                if isSubmitting {

                    ProgressView()
                        .tint(.white)

                } else {

                    Image(systemName: "checkmark.circle")

                    Text(
                        selectedMethod == .vietqr
                        ? "Mô phỏng đã chuyển khoản"
                        : "Xác nhận thanh toán tại phòng khám"
                    )
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(blue)
            .clipShape(
                RoundedRectangle(cornerRadius: 14)
            )
        }
        .disabled(isSubmitting)
    }

    // MARK: - Lỗi

    private var errorSection: some View {

        VStack(spacing: 16) {

            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 45))
                .foregroundStyle(.orange)

            Text("Không thể tải thanh toán")
                .font(.headline)

            Text(errorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Thử lại") {

                Task {
                    await loadPayment()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(25)
    }

    // MARK: - Firebase

    @MainActor
    private func loadPayment() async {

        isLoading = true
        errorMessage = ""
        submitError = ""
        paymentInfo = nil

        defer {
            isLoading = false
        }

        do {

            let info = try await service.fetchBookingPayment(
                target: target
            )

            paymentInfo = info

            selectedMethod = VaccinationPaymentMethod(
                rawValue: info.paymentMethod
            ) ?? .vietqr

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func submitPayment(
        _ info: VaccinationPaymentInfo
    ) async {

        guard !isSubmitting, !isSubmitted else {
            return
        }

        isSubmitting = true
        submitError = ""

        defer {
            isSubmitting = false
        }

        do {

            try await service.submitPayment(
                target: target,
                paymentCode: info.transferContent,
                method: selectedMethod
            )

            isSubmitted = true

        } catch {

            submitError = error.localizedDescription
        }
    }
}
