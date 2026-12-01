//
//  MedicalRecordDetailView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/24/26.
//

import SwiftUI

struct MedicalRecordDetailView: View {

    let record: MedicalRecord
    let appointment: Appointment?

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    var body: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 18) {

                headerSection

                informationSection

                resultCard(
                    title: "Triệu chứng",
                    icon: "waveform.path.ecg",
                    content: record.symptoms,
                    color: .orange
                )

                resultCard(
                    title: "Chẩn đoán",
                    icon: "stethoscope",
                    content: record.diagnosis,
                    color: blue
                )

                resultCard(
                    title: "Phương pháp điều trị",
                    icon: "cross.case.fill",
                    content: record.treatment,
                    color: .green
                )

                resultCard(
                    title: "Lời dặn của bác sĩ",
                    icon: "text.bubble.fill",
                    content: record.doctorNotes,
                    color: .purple
                )

                followUpSection

                Label(
                    "Kết quả được ghi nhận bởi bác sĩ thực hiện lượt khám.",
                    systemImage: "info.circle"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
            }
            .padding(18)
        }
        .background(background)
        .navigationTitle("Chi tiết kết quả")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    // MARK: - Header

    private var headerSection: some View {

        VStack(spacing: 12) {

            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 50))

            Text("PHIẾU KẾT QUẢ KHÁM")
                .font(.headline)

            Text("ClinicBooking")
                .font(.subheadline)
                .opacity(0.9)

            Text(
                record.createdAt.formatted(
                    .dateTime
                        .day()
                        .month()
                        .year()
                        .locale(Locale(identifier: "vi_VN"))
                )
            )
            .font(.caption)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(26)
        .background {

            LinearGradient(
                colors: [
                    blue,
                    Color(red: 0, green: 0.72, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    // MARK: - Thông tin lượt khám

    private var informationSection: some View {

        VStack(alignment: .leading, spacing: 15) {

            Label(
                "Thông tin lượt khám",
                systemImage: "person.text.rectangle"
            )
            .font(.headline)
            .foregroundStyle(blue)

            Divider()

            detailRow(
                "Bác sĩ",
                appointment?.doctorName ?? "Chưa có thông tin"
            )

            if let appointment {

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
            }

            detailRow(
                "Ngày lập kết quả",
                record.createdAt.formatted(
                    .dateTime
                        .day()
                        .month()
                        .year()
                        .locale(Locale(identifier: "vi_VN"))
                )
            )

            detailRow(
                "Mã lịch khám",
                record.appointmentId
            )
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Nội dung kết quả

    private func resultCard(
        title: String,
        icon: String,
        content: String,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 14) {

            HStack(spacing: 12) {

                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundStyle(color)
                    .frame(width: 44, height: 44)
                    .background(
                        color.opacity(0.09),
                        in: RoundedRectangle(cornerRadius: 12)
                    )

                Text(title)
                    .font(.headline)

                Spacer()
            }

            Divider()

            Text(
                content.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty
                    ? "Không có ghi chú."
                    : content
            )
            .font(.subheadline)
            .foregroundStyle(.primary)
            .lineSpacing(5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Tái khám

    private var followUpSection: some View {

        VStack(alignment: .leading, spacing: 14) {

            Label(
                "Thông tin tái khám",
                systemImage: "calendar.badge.clock"
            )
            .font(.headline)
            .foregroundStyle(blue)

            Divider()

            if record.needsFollowUp {

                Label(
                    "Bác sĩ có chỉ định tái khám",
                    systemImage: "exclamationmark.circle.fill"
                )
                .font(.subheadline.bold())
                .foregroundStyle(.orange)

                if let followUpDate = record.followUpDate {

                    detailRow(
                        "Ngày tái khám",
                        followUpDate.formatted(
                            .dateTime
                                .day()
                                .month()
                                .year()
                                .locale(Locale(identifier: "vi_VN"))
                        )
                    )

                } else {

                    Text("Chưa xác định ngày tái khám.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text(
                    "Vui lòng đặt lịch tái khám theo hướng dẫn của bác sĩ."
                )
                .font(.caption)
                .foregroundStyle(.secondary)

            } else {

                Label(
                    "Không có chỉ định tái khám",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.subheadline)
                .foregroundStyle(.green)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Helper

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
