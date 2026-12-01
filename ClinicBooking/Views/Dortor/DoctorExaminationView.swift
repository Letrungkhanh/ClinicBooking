
import SwiftUI

struct DoctorExaminationView: View {
    let appointment: Appointment

    @Environment(\.dismiss) private var dismiss

    @State private var symptoms = ""
    @State private var diagnosis = ""
    @State private var treatment = ""
    @State private var doctorNotes = ""
    @State private var showCompleteConfirmation = false
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""

    private let medicalRecordService = MedicalRecordService()
   
    @State private var needsFollowUp = false
    @State private var followUpDate = Date()
    private var canCompleteExamination: Bool {
        !symptoms.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !diagnosis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !treatment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    patientCard

                    formCard("Thông tin khám bệnh") {
                        field(
                            "Triệu chứng",
                            text: $symptoms,
                            placeholder: "Nhập triệu chứng..."
                        )

                        field(
                            "Chẩn đoán",
                            text: $diagnosis,
                            placeholder: "Nhập chẩn đoán..."
                        )

                        field(
                            "Hướng điều trị",
                            text: $treatment,
                            placeholder: "Nhập hướng điều trị..."
                        )

                        field(
                            "Lời dặn của bác sĩ",
                            text: $doctorNotes,
                            placeholder: "Nhập lời dặn..."
                        )
                    }

                    

                    formCard("Lịch tái khám") {
                        Toggle(
                            "Bệnh nhân cần tái khám",
                            isOn: $needsFollowUp
                        )
                        .tint(blue)

                        if needsFollowUp {
                            DatePicker(
                                "Ngày tái khám",
                                selection: $followUpDate,
                                in: Date()...,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.compact)
                        }
                    }

                    Button {
                        showCompleteConfirmation = true
                    } label: {
                        HStack(spacing: 10) {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "checkmark.circle.fill")
                            }

                            Text(isSaving ? "Đang lưu kết quả..." : "Hoàn thành khám")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(17)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(blue)
                    .disabled(!canCompleteExamination || isSaving)

                   
                }
                .padding(18)
            }
            .background(background)
            .navigationTitle("Phiếu kết quả khám")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Xác nhận hoàn thành khám?",
                isPresented: $showCompleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Xác nhận hoàn thành") {
                    Task {
                            await saveExamination()
                        }
                }

                Button("Tiếp tục chỉnh sửa", role: .cancel) {}
            } message: {
                Text(
                    "Vui lòng kiểm tra triệu chứng, chẩn đoán và hướng điều trị trước khi lưu."
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                }
            }
        }
    }
    @MainActor
    private func saveExamination() async {
        guard canCompleteExamination, !isSaving else {
            return
        }

        isSaving = true
        defer { isSaving = false }

        do {
            try await medicalRecordService.completeExamination(
                appointment: appointment,
                symptoms: symptoms,
                diagnosis: diagnosis,
                treatment: treatment,
                doctorNotes: doctorNotes,
                needsFollowUp: needsFollowUp,
                followUpDate: followUpDate
            )

            dismiss()

        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    private var patientCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 45))
                .foregroundStyle(blue)

            VStack(alignment: .leading, spacing: 5) {
                Text(
                    appointment.patientName.isEmpty
                        ? "Bệnh nhân"
                        : appointment.patientName
                )
                .font(.headline)

                Text("Số thứ tự: \(appointment.queueNumberText)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(
                    appointment.date.formatted(
                        .dateTime
                            .day()
                            .month()
                            .year()
                            .locale(Locale(identifier: "vi_VN"))
                    )
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func formCard<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)

            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func field(
        _ title: String,
        text: Binding<String>,
        placeholder: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.bold())

            TextField(
                placeholder,
                text: text,
                axis: .vertical
            )
            .lineLimit(3...6)
            .padding(12)
            .background(
                background,
                in: RoundedRectangle(cornerRadius: 12)
            )
        }
    }
}

