
import SwiftUI

struct AppointmentDetailView: View {

    @Environment(AppointmentStore.self) private var store

    let appointmentId: String

    @State private var showCancelConfirmation = false
    @State private var showReviewSheet = false

    private let blue = Color(
        red: 0.02,
        green: 0.51,
        blue: 0.98
    )

    // MARK: - Lấy lịch hẹn

    private var appointment: Appointment? {
        store.appointments.first {
            $0.id == appointmentId
        }
    }

    // MARK: - Giao diện chính

    var body: some View {
        ScrollView {
            if let appointment {
                VStack(spacing: 20) {

                    // Phiếu khám
                    ticketCard(appointment)

                    // Thông tin lịch khám
                    informationCard(appointment)

                    // MARK: - Đánh giá sau khi khám

                    if appointment.status == .completed {
                        Button {
                            showReviewSheet = true
                        } label: {
                            Label(
                                "Đánh giá bác sĩ và phòng khám",
                                systemImage: "star.fill"
                            )
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .foregroundStyle(.white)
                            .background(
                                blue,
                                in: RoundedRectangle(cornerRadius: 16)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    // MARK: - Hủy lịch khám

                    if appointment.status == .pending ||
                       appointment.status == .confirmed {

                        Button(role: .destructive) {
                            showCancelConfirmation = true
                        } label: {
                            Label(
                                "Hủy lịch khám",
                                systemImage: "xmark.circle"
                            )
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(
                                .white,
                                in: RoundedRectangle(cornerRadius: 16)
                            )
                        }
                    }
                }
                .padding(18)

            } else {
                ContentUnavailableView(
                    "Không tìm thấy lịch hẹn",
                    systemImage: "calendar.badge.exclamationmark"
                )
            }
        }
        .background(
            Color(red: 0.96, green: 0.98, blue: 1)
        )
        .navigationTitle("Chi tiết lịch hẹn")
        .navigationBarTitleDisplayMode(.inline)

        // MARK: - Xác nhận hủy lịch

        .confirmationDialog(
            "Xác nhận hủy lịch khám",
            isPresented: $showCancelConfirmation,
            titleVisibility: .visible
        ) {
            Button("Hủy lịch khám", role: .destructive) {
                if let appointment,
                   appointment.status == .pending ||
                   appointment.status == .confirmed {

                    store.cancel(appointment)
                }
            }

            Button("Giữ lịch khám", role: .cancel) {}

        } message: {
            Text(
                "Bạn có chắc chắn muốn hủy lịch khám này không?"
            )
        }

        // MARK: - Mở màn hình đánh giá

        .sheet(isPresented: $showReviewSheet) {
            if let appointment,
               appointment.status == .completed {

                ReviewView(appointment: appointment)
            }
        }
    }

    // MARK: - Phiếu đặt lịch khám

    private func ticketCard(
        _ appointment: Appointment
    ) -> some View {

        VStack(spacing: 12) {

            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 45))
                .foregroundStyle(blue)

            Text("PHIẾU ĐẶT LỊCH KHÁM")
                .font(.headline)

            Text("SỐ THỨ TỰ KHÁM")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            Text(appointment.queueNumberText)
                .font(
                    .system(size: 65, weight: .bold)
                )
                .foregroundStyle(blue)
                .monospacedDigit()

            Text("/ 20")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text(appointment.status.label)
                .font(.subheadline.bold())
                .foregroundStyle(
                    statusColor(appointment.status)
                )
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 22)
        )
    }

    // MARK: - Màu trạng thái lịch hẹn

    private func statusColor(
        _ status: AppointmentStatus
    ) -> Color {

        switch status {
        case .pending:
            return .orange

        case .confirmed:
            return .green

        case .completed:
            return .green

        case .cancelled:
            return .red
        }
    }

    // MARK: - Thông tin lịch khám

    private func informationCard(
        _ appointment: Appointment
    ) -> some View {

        VStack(alignment: .leading, spacing: 14) {

            Text("Thông tin lịch khám")
                .font(.headline)

            Divider()

            detailRow(
                "Bác sĩ",
                appointment.doctorName
            )

            detailRow(
                "Ngày khám",
                appointment.date.formatted(
                    .dateTime
                        .day()
                        .month()
                        .year()
                        .locale(Locale(identifier: "vi_VN"))
                )
            )

            detailRow(
                "Ca khám",
                appointment.session.label
            )

            detailRow(
                "Giờ làm việc",
                appointment.session.timeRange
            )

            detailRow(
                "Số điện thoại",
                appointment.phoneNumber.isEmpty
                    ? "Chưa cập nhật"
                    : appointment.phoneNumber
            )

            detailRow(
                "Trạng thái",
                appointment.status.label
            )

            if !appointment.note.isEmpty {
                detailRow(
                    "Ghi chú",
                    appointment.note
                )
            }

            Divider()

            if appointment.status == .completed {

                Label {
                    Text(
                        "Lịch khám đã hoàn thành. Bạn có thể đánh giá trải nghiệm khám bệnh."
                    )
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                .font(.caption)
                .foregroundStyle(.secondary)

            } else if appointment.status == .cancelled {

                Label {
                    Text(
                        "Lịch khám này đã được hủy."
                    )
                } icon: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.red)
                }
                .font(.caption)
                .foregroundStyle(.secondary)

            } else {

                Label {
                    Text(
                        "Vui lòng đến trước giờ bắt đầu ca khám 15 phút."
                    )
                } icon: {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(blue)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Một dòng thông tin

    private func detailRow(
        _ title: String,
        _ value: String
    ) -> some View {

        HStack(alignment: .top, spacing: 12) {

            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}
