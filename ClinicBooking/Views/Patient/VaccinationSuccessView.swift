import SwiftUI

struct VaccinationSuccessView: View {

    let info: VaccinationPaymentInfo
    let method: VaccinationPaymentMethod

    @Environment(PatientNavigation.self)
    private var patientNavigation

    var body: some View {

        ScrollView {

            VStack(spacing: 24) {

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 90))
                    .foregroundStyle(.green)
                    .padding(.top, 30)

                Text("Đăng ký thành công!")
                    .font(.title.bold())

                Text(
                    method == .vietqr
                    ? "Yêu cầu xác minh thanh toán đã được gửi đến phòng khám."
                    : "Bạn đã chọn thanh toán trực tiếp tại phòng khám."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 18) {

                    Text("Thông tin đăng ký")
                        .font(.headline)

                    Divider()

                    LabeledContent(
                        "Dịch vụ",
                        value: info.serviceName
                    )

                    LabeledContent(
                        "Người được tiêm",
                        value: info.patientName
                    )

                    LabeledContent(
                        "Phòng khám",
                        value: info.clinicName
                    )

                    LabeledContent("Tổng chi phí") {

                        Text(info.formattedAmount)
                            .fontWeight(.bold)
                            .foregroundStyle(.blue)
                    }

                    LabeledContent(
                        "Phương thức",
                        value: method.title
                    )

                    Divider()

                    Label(
                        method == .vietqr
                        ? "Chờ xác nhận thanh toán"
                        : "Chưa thanh toán",
                        systemImage: "clock.fill"
                    )
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                }
                .padding(20)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 20)
                )

                Label(
                    "Đây là giao dịch thử nghiệm.",
                    systemImage: "info.circle"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)

                Button {

                    patientNavigation.requestedTab = 0

                } label: {

                    Label(
                        "Về trang chủ",
                        systemImage: "house.fill"
                    )
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(.blue)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 14)
                    )
                }
            }
            .padding(20)
        }
        .background(
            Color(uiColor: .systemGroupedBackground)
        )
        .navigationTitle("Kết quả đăng ký")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.visible, for: .navigationBar)
    }
}
