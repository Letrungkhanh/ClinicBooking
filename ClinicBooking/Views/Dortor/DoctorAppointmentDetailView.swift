
import SwiftUI

struct DoctorAppointmentDetailView: View {
    let appointment: Appointment

    @Environment(\.dismiss) private var dismiss
    @State private var showExamination = false

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    ticketCard
                    informationCard
                }
                .padding(18)
            }

            if appointment.status == .confirmed {
                Button {
                    showExamination = true
                } label: {
                    Label(
                        "Bắt đầu khám",
                        systemImage: "stethoscope"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(17)
                    .foregroundStyle(.white)
                    .background(
                        blue,
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                }
                .buttonStyle(.plain)
                .padding(18)
                .background(.white)
            }
        }
        .background(background)
        .navigationTitle("Chi tiết lượt khám")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showExamination) {
            DoctorExaminationView(appointment: appointment)
        }
    }

    private var ticketCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "cross.case.fill")
                .font(.system(size: 42))
                .foregroundStyle(blue)
                .padding(.top, 12)

            Text("PHIẾU KHÁM BỆNH")
                .font(.headline)

            Text("SỐ THỨ TỰ KHÁM")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(appointment.queueNumberText)
                .font(.system(size: 66, weight: .bold))
                .foregroundStyle(blue)
                .monospacedDigit()

            Text("/ 20")
                .foregroundStyle(.secondary)

            Text(appointment.status.label)
                .font(.subheadline.bold())
                .foregroundStyle(
                    appointment.status == .completed
                    ? .green : .orange
                )
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 22)
        )
    }

    private var informationCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Thông tin lượt khám")
                .font(.headline)

            Divider()

            infoRow(
                "Bệnh nhân",
                appointment.patientName.isEmpty
                    ? "Chưa cập nhật"
                    : appointment.patientName
            )

            infoRow(
                "Bác sĩ",
                appointment.doctorName
            )

            infoRow(
                "Ngày khám",
                appointment.date.formatted(
                    .dateTime
                        .day()
                        .month()
                        .year()
                        .locale(Locale(identifier: "vi_VN"))
                )
            )

            infoRow(
                "Ca khám",
                appointment.session.label
            )

            infoRow(
                "Giờ làm việc",
                appointment.session.timeRange
            )

            infoRow(
                "Số điện thoại",
                appointment.phoneNumber
            )

            infoRow(
                "Trạng thái",
                appointment.status.label
            )

            Divider()

            Label {
                Text("Thông tin khám bệnh sẽ được lưu sau khi bác sĩ hoàn thành phiếu khám.")
            } icon: {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(blue)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 22)
        )
    }

    private func infoRow(
        _ title: String,
        _ value: String
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer(minLength: 8)

            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}
