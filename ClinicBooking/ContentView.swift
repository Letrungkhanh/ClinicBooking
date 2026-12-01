
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                DoctorListView()
            }
            .tabItem {
                Label("Bác sĩ", systemImage: "stethoscope")
            }

            MyAppointmentsView()
                .tabItem {
                    Label("Lịch hẹn", systemImage: "calendar")
                }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppointmentStore())
        .environment(AuthViewModel())
}
