
import SwiftUI

struct MyAppointmentsView: View {
    
    @Environment(AppointmentStore.self) private var store
    
    @State private var appointmentToCancel: Appointment?
    @State private var showCancelConfirmation = false
    
    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )
    
    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )
    
    private var sortedAppointments: [Appointment] {
        store.appointments.sorted {
            $0.date > $1.date
        }
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if sortedAppointments.isEmpty {
                    ContentUnavailableView(
                        "Chưa có lịch hẹn",
                        systemImage: "calendar.badge.clock",
                        description: Text(
                            "Các lịch khám bạn đặt sẽ xuất hiện tại đây."
                        )
                    )
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 16) {
                            ForEach(sortedAppointments) { appointment in
                                appointmentCard(appointment)
                            }
                        }
                        .padding(18)
                    }
                }
            }
            .background(background)
            .navigationTitle("Lịch hẹn của tôi")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Xác nhận hủy lịch khám",
                isPresented: $showCancelConfirmation,
                titleVisibility: .visible
            ) {
                Button("Hủy lịch khám", role: .destructive) {
                    if let appointmentToCancel,
                       appointmentToCancel.status == .pending ||
                       appointmentToCancel.status == .confirmed {

                        store.cancel(appointmentToCancel)
                    }

                    appointmentToCancel = nil
                }
                
                Button("Giữ lịch khám", role: .cancel) {
                    appointmentToCancel = nil
                }
            } message: {
                Text("Bạn có chắc chắn muốn hủy lịch khám này không?")
            }
        }
    }
    
    private func appointmentCard(
        _ appointment: Appointment
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(appointment.doctorName)
                        .font(.headline)
                    
                    Label(
                        "Lịch khám bệnh",
                        systemImage: "cross.case"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                
                Spacer(minLength: 8)
                
                statusBadge(appointment.status)
            }
            
            Divider()
            
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 10) {
                    Label {
                        Text(
                            appointment.date,
                            format: .dateTime
                                .day()
                                .month()
                                .year()
                        )
                    } icon: {
                        Image(systemName: "calendar")
                            .foregroundStyle(blue)
                    }
                    
                    Label {
                        Text(appointment.session.label)
                    } icon: {
                        Image(systemName: "sun.max")
                            .foregroundStyle(blue)
                    }
                    
                    Text(appointment.session.timeRange)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 25)
                }
                .font(.subheadline)
                
                Spacer()
                
                VStack(spacing: 5) {
                    Text("SỐ THỨ TỰ")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                    
                    Text(appointment.queueNumberText)
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(blue)
                        .monospacedDigit()
                    
                    Text("/ 20")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 95, height: 105)
                .background(
                    blue.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 16)
                )
            }
            
            HStack(spacing: 10) {
                
                NavigationLink {
                    AppointmentDetailView(
                        appointmentId: appointment.id
                    )
                } label: {
                    Text("Xem chi tiết")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            blue.opacity(0.1),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                }
                
                
                if appointment.status == .pending ||
                   appointment.status == .confirmed {

                    Button {
                        appointmentToCancel = appointment
                        showCancelConfirmation = true
                    } label: {
                        Text("Hủy lịch")
                            .font(.subheadline.bold())
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                Color.red.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    }
                }

            }
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }
    
    
    private func statusBadge(
        _ status: AppointmentStatus
    ) -> some View {
        
        let color: Color = {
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
        }()
        
        return Text(status.label)
            .font(.caption.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                color.opacity(0.1),
                in: Capsule()
            )
    }
}

#Preview {
    MyAppointmentsView()
        .environment(AppointmentStore())
}
