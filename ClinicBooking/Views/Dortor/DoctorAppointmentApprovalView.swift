
import SwiftUI

struct DoctorAppointmentApprovalView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var appointments: [Appointment] = []
    @State private var selectedDate = Date()
    @State private var isLoading = false
    @State private var processingId: String?
    @State private var errorMessage: String?
    @State private var appointmentToReject: Appointment?

    private let service = DoctorAppointmentService()
    private let blue = Color(red: 0.02, green: 0.51, blue: 0.98)
    private let background = Color(red: 0.96, green: 0.98, blue: 1)

    private var pendingAppointments: [Appointment] {
        appointments
            .filter {
                Calendar.current.isDate(
                    $0.date,
                    inSameDayAs: selectedDate
                ) && $0.status == .pending
            }
            .sorted {
                if $0.session != $1.session {
                    return $0.session == .morning
                }
                return $0.queueNumber < $1.queueNumber
            }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                dateCard

                HStack {
                    Text("Đơn chờ duyệt")
                        .font(.headline)

                    Spacer()

                    Text("\(pendingAppointments.count) đơn")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }

                if isLoading {
                    ProgressView("Đang tải lịch khám...")
                        .frame(maxWidth: .infinity)
                        .padding(30)
                } else if pendingAppointments.isEmpty {
                    ContentUnavailableView(
                        "Không có đơn chờ duyệt",
                        systemImage: "checkmark.circle",
                        description: Text(
                            "Không có lịch khám cần duyệt trong ngày này."
                        )
                    )
                } else {
                    ForEach(pendingAppointments) { appointment in
                        approvalCard(appointment)
                    }
                }
            }
            .padding(18)
        }
        .background(background)
        .navigationTitle("Duyệt lịch khám")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Đóng") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .topBarLeading) {
                Button {
                    Task { await loadAppointments() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .refreshable {
            await loadAppointments()
        }
        .task {
            await loadAppointments()
        }
        .confirmationDialog(
            "Từ chối lịch khám?",
            isPresented: Binding(
                get: { appointmentToReject != nil },
                set: {
                    if !$0 { appointmentToReject = nil }
                }
            ),
            titleVisibility: .visible
        ) {
            Button("Xác nhận từ chối", role: .destructive) {
                guard let appointment = appointmentToReject else { return }
                appointmentToReject = nil

                Task {
                    await updateStatus(appointment, to: .cancelled)
                }
            }

            Button("Quay lại", role: .cancel) {
                appointmentToReject = nil
            }
        } message: {
            Text("Lịch khám sẽ chuyển sang trạng thái đã hủy.")
        }
        .alert(
            "Không thể thực hiện",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("Đóng", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var dateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Chọn ngày khám")
                .font(.headline)

            DatePicker(
                "Ngày khám",
                selection: $selectedDate,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .tint(blue)
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func approvalCard(
        _ appointment: Appointment
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "person.fill")
                    .font(.title2)
                    .foregroundStyle(blue)
                    .frame(width: 46, height: 46)
                    .background(
                        blue.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 14)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    Text(
                        appointment.patientName.isEmpty
                        ? "Bệnh nhân"
                        : appointment.patientName
                    )
                    .font(.headline)

                    Text(appointment.session.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(appointment.session.timeRange)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(spacing: 3) {
                    Text("STT")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Text(appointment.queueNumberText)
                        .font(.title2.bold())
                        .foregroundStyle(blue)
                }
            }

            Divider()

            HStack(spacing: 10) {
                Button(role: .destructive) {
                    appointmentToReject = appointment
                } label: {
                    Text("Từ chối")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(processingId != nil)

                Button {
                    Task {
                        await updateStatus(
                            appointment,
                            to: .confirmed
                        )
                    }
                } label: {
                    HStack {
                        if processingId == appointment.id {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                        }

                        Text("Duyệt lịch")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(blue)
                .disabled(processingId != nil)
            }
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    @MainActor
    private func loadAppointments() async {
        isLoading = true
        defer { isLoading = false }

        do {
            appointments = try await service.fetchAppointments()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func updateStatus(
        _ appointment: Appointment,
        to status: AppointmentStatus
    ) async {
        guard processingId == nil else { return }

        processingId = appointment.id
        defer { processingId = nil }

        do {
            try await service.updateAppointmentStatus(
                appointmentId: appointment.id,
                newStatus: status
            )

            appointments.removeAll { $0.id == appointment.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
