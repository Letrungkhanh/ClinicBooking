
import SwiftUI

struct DoctorResultDetailView: View {
    let record: MedicalRecord
    let appointment: Appointment
    let patientName: String

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                patientCard

                informationCard(
                    "Triệu chứng",
                    icon: "heart.text.square",
                    content: record.symptoms
                )

                informationCard(
                    "Chẩn đoán",
                    icon: "stethoscope",
                    content: record.diagnosis
                )

                informationCard(
                    "Hướng điều trị",
                    icon: "cross.case",
                    content: record.treatment
                )

                informationCard(
                    "Lời dặn của bác sĩ",
                    icon: "text.bubble",
                    content: record.doctorNotes.isEmpty
                        ? "Không có lời dặn bổ sung."
                        : record.doctorNotes
                )

                followUpCard
            }
            .padding(18)
        }
        .background(background)
        .navigationTitle("Phiếu kết quả khám")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var patientCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(
                "Thông tin bệnh nhân",
                systemImage: "person.text.rectangle"
            )
            .font(.headline)
            .foregroundStyle(blue)

            Divider()

            infoRow("Họ tên", patientName)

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

            infoRow("Ca khám", appointment.session.label)
            infoRow("Số thứ tự", appointment.queueNumberText)
            infoRow("Bác sĩ", appointment.doctorName)

            Label(
                "Đã hoàn thành",
                systemImage: "checkmark.circle.fill"
            )
            .font(.subheadline.bold())
            .foregroundStyle(.green)
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func informationCard(
        _ title: String,
        icon: String,
        content: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(blue)

            Divider()

            Text(content)
                .font(.subheadline)
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private var followUpCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(
                "Lịch tái khám",
                systemImage: "calendar.badge.clock"
            )
            .font(.headline)
            .foregroundStyle(blue)

            Divider()

            if record.needsFollowUp,
               let date = record.followUpDate {
                Text(
                    date.formatted(
                        .dateTime
                            .day()
                            .month()
                            .year()
                            .locale(Locale(identifier: "vi_VN"))
                    )
                )
                .font(.subheadline.bold())

            } else if record.needsFollowUp {
                Text("Cần tái khám, chưa có ngày cụ thể.")
                    .font(.subheadline)

            } else {
                Text("Không yêu cầu tái khám.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func infoRow(
        _ title: String,
        _ value: String
    ) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}
