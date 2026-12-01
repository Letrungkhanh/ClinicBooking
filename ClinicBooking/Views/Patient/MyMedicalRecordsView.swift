//
//  MyMedicalRecordsView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/24/26.
//
import SwiftUI

struct MyMedicalRecordsView: View {

    @Environment(AppointmentStore.self) private var store

    @State private var records: [MedicalRecord] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let service = MedicalRecordService()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    // MARK: - Main View

    var body: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 20) {

                if isLoading {

                    ProgressView("Đang tải kết quả khám...")
                        .frame(maxWidth: .infinity)
                        .padding(40)

                } else if let errorMessage {

                    ContentUnavailableView {

                        Label(
                            "Không thể tải kết quả",
                            systemImage: "exclamationmark.triangle"
                        )

                    } description: {

                        Text(errorMessage)

                    } actions: {

                        Button("Thử lại") {
                            Task {
                                await loadRecords()
                            }
                        }
                    }

                } else {

                    headerSection

                    if records.isEmpty {

                        ContentUnavailableView(
                            "Chưa có kết quả khám",
                            systemImage: "doc.text.magnifyingglass",
                            description: Text(
                                "Kết quả khám sẽ xuất hiện sau khi bác sĩ hoàn thành lượt khám của bạn."
                            )
                        )
                        .padding(.vertical, 30)

                    } else {

                        HStack {

                            Text("Lịch sử kết quả khám")
                                .font(.headline)

                            Spacer()

                            Text("\(records.count) kết quả")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        LazyVStack(spacing: 16) {

                            ForEach(records) { record in

                                recordCard(record)
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(background)
        .navigationTitle("Kết quả khám bệnh")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task {
            await loadRecords()
        }
        .refreshable {
            await loadRecords()
        }
    }

    // MARK: - Header

    private var headerSection: some View {

        VStack(alignment: .leading, spacing: 16) {

            HStack(spacing: 14) {

                VStack(alignment: .leading, spacing: 6) {

                    Text("Hồ sơ khám bệnh")
                        .font(.title2.bold())

                    Text("Theo dõi kết quả các lần thăm khám")
                        .font(.subheadline)
                        .opacity(0.9)
                }

                Spacer()

                Image(systemName: "doc.text.fill")
                    .font(.system(size: 38))
            }

            Divider()
                .overlay(.white.opacity(0.3))

            HStack(alignment: .firstTextBaseline, spacing: 8) {

                Text("\(records.count)")
                    .font(.system(size: 36, weight: .bold))

                Text("Kết quả khám")
                    .font(.subheadline)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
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

    // MARK: - Lấy thông tin lịch khám

    private func appointment(
        for record: MedicalRecord
    ) -> Appointment? {

        store.appointments.first {

            $0.id == record.appointmentId &&
            $0.patientId == record.patientId
        }
    }

    // MARK: - Thẻ kết quả khám

    private func recordCard(
        _ record: MedicalRecord
    ) -> some View {

        let relatedAppointment = appointment(for: record)

        return VStack(alignment: .leading, spacing: 16) {

            HStack(alignment: .top, spacing: 12) {

                Image(systemName: "doc.text.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(blue)
                    .frame(width: 54, height: 54)
                    .background(
                        blue.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 15)
                    )

                VStack(alignment: .leading, spacing: 6) {

                    Text(
                        relatedAppointment?.doctorName
                        ?? "Kết quả khám bệnh"
                    )
                    .font(.headline)

                    Text("Phiếu kết quả khám")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 4)

                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            }

            Divider()

            Label {

                Text(
                    relatedAppointment == nil
                        ? "Ngày lập kết quả"
                        : "Ngày khám"
                )
                + Text(": ")
                + Text(
                    relatedAppointment?.date ?? record.createdAt,
                    format: .dateTime
                        .day()
                        .month()
                        .year()
                        .locale(Locale(identifier: "vi_VN"))
                )

            } icon: {

                Image(systemName: "calendar")
                    .foregroundStyle(blue)
            }
            .font(.subheadline)

            if record.needsFollowUp {

                Label(
                    "Có chỉ định tái khám",
                    systemImage: "calendar.badge.clock"
                )
                .font(.caption.bold())
                .foregroundStyle(.orange)
            }

            NavigationLink {

                MedicalRecordDetailView(
                    record: record,
                    appointment: relatedAppointment
                )

            } label: {

                HStack {

                    Spacer()

                    Text("Xem kết quả khám")

                    Image(systemName: "chevron.right")

                    Spacer()
                }
                .font(.subheadline.bold())
                .foregroundStyle(blue)
                .padding(.vertical, 14)
                .background(
                    blue.opacity(0.09),
                    in: RoundedRectangle(cornerRadius: 12)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Firebase

    @MainActor
    private func loadRecords() async {

        isLoading = true
        errorMessage = nil
        records = []

        defer {
            isLoading = false
        }

        do {

            records = try await service.fetchMyMedicalRecords()

        } catch {

            errorMessage = error.localizedDescription
        }
    }
}
