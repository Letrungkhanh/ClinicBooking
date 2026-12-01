
import SwiftUI
import FirebaseFirestore

struct DoctorResultsView: View {
    @State private var records: [MedicalRecord] = []
    @State private var appointments: [Appointment] = []

    @State private var selectedDate = Date()
    @State private var filterByDate = false
    @State private var searchText = ""

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var patientNames: [String: String] = [:]
    private let service = MedicalRecordService()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    private var appointmentLookup: [String: Appointment] {
        Dictionary(
            appointments.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private var filteredRecords: [MedicalRecord] {
        records.filter { record in
            guard let appointment = appointmentLookup[record.appointmentId]
            else {
                return false
            }

            let matchesDate = !filterByDate ||
                Calendar.current.isDate(
                    appointment.date,
                    inSameDayAs: selectedDate
                )

            let matchesSearch = searchText.isEmpty ||
                appointment.patientName.localizedCaseInsensitiveContains(
                    searchText
                )

            return matchesDate && matchesSearch
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                headerCard
                filterCard

                HStack {
                    Text("Danh sách kết quả khám")
                        .font(.headline)

                    Spacer()

                    Text("\(filteredRecords.count) hồ sơ")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if isLoading {
                    ProgressView("Đang tải kết quả khám...")
                        .frame(maxWidth: .infinity)
                        .padding(30)

                } else if filteredRecords.isEmpty {
                    ContentUnavailableView(
                        "Chưa có kết quả khám",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text(
                            "Không tìm thấy phiếu khám phù hợp."
                        )
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)

                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredRecords) { record in
                            if let appointment =
                                appointmentLookup[record.appointmentId] {

                                NavigationLink {
                                    DoctorResultDetailView(
                                        record: record,
                                        appointment: appointment,
                                        patientName: patientDisplayName(for: appointment)
                                    )
                                } label: {
                                    resultCard(
                                        record: record,
                                        appointment: appointment
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(background)
        .searchable(
            text: $searchText,
            prompt: "Tìm tên bệnh nhân"
        )
        .refreshable {
            await loadResults()
        }
        .task {
            await loadResults()
        }
        .alert(
            "Không thể tải kết quả",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: {
                    if !$0 { errorMessage = nil }
                }
            )
        ) {
            Button("Đóng", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Kết quả khám bệnh")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Hồ sơ khám đã hoàn thành")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }

                Spacer()

                Image(systemName: "doc.text.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(.white)
            }

            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")

                Text("\(records.count) phiếu khám đã lưu")
                    .font(.subheadline.bold())
            }
            .foregroundStyle(.white)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            LinearGradient(
                colors: [blue, .cyan],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var filterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle("Lọc theo ngày khám", isOn: $filterByDate)
                .font(.subheadline.bold())
                .tint(blue)

            if filterByDate {
                DatePicker(
                    "Ngày khám",
                    selection: $selectedDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .environment(
                    \.locale,
                    Locale(identifier: "vi_VN")
                )
            }
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    private func resultCard(
        record: MedicalRecord,
        appointment: Appointment
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(blue)

                VStack(alignment: .leading, spacing: 5) {
                    Text(patientDisplayName(for: appointment))
                        .font(.headline)

                    Text(
                        appointment.date.formatted(
                            date: .abbreviated,
                            time: .omitted
                        )
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Text(appointment.session.label)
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

            Text("Chẩn đoán")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(record.diagnosis)
                .font(.subheadline.bold())
                .lineLimit(2)

            HStack {
                Label(
                    "Đã hoàn thành",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.caption)
                .foregroundStyle(.green)

                Spacer()

                Text("Xem phiếu khám")
                    .font(.caption.bold())
                    .foregroundStyle(blue)

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(blue)
            }
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    @MainActor
    private func loadResults() async {
        guard !isLoading else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            async let fetchedRecords = service.fetchMedicalRecords()
            async let fetchedAppointments =
                service.fetchCompletedAppointments()

            let (newRecords, newAppointments) = try await (
                fetchedRecords,
                fetchedAppointments
            )

            records = newRecords
            appointments = newAppointments
            try await loadPatientNames(from: newAppointments)

        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func patientDisplayName(
        for appointment: Appointment
    ) -> String {
        if let name = patientNames[appointment.patientId],
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return name
        }

        if !appointment.patientName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty {
            return appointment.patientName
        }

        return "Chưa có tên bệnh nhân"
    }

    @MainActor
    private func loadPatientNames(
        from appointments: [Appointment]
    ) async throws {
        let db = Firestore.firestore()

        let patientIds = Set(
            appointments
                .map(\.patientId)
                .filter { !$0.isEmpty }
        )

        var names: [String: String] = [:]

        for patientId in patientIds {
            let snapshot = try await db
                .collection("users")
                .document(patientId)
                .getDocument()

            if let name = snapshot.data()?["name"] as? String,
               !name.trimmingCharacters(
                   in: .whitespacesAndNewlines
               ).isEmpty {
                names[patientId] = name
            }
        }

        patientNames = names
    }

}
