//
//  DepartmentListView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/18/26.
//


import SwiftUI

struct DepartmentListView: View {

    let clinic: Clinic

    @State private var departments: [Department] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let service = DepartmentService()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {

                clinicSummary

                if isLoading {
                    ProgressView("Đang tải chuyên khoa...")
                        .padding(.top, 50)

                } else if let errorMessage {
                    ContentUnavailableView {
                        Label(
                            "Không thể tải chuyên khoa",
                            systemImage: "wifi.exclamationmark"
                        )
                    } description: {
                        Text(errorMessage)
                    } actions: {
                        Button("Thử lại") {
                            Task { await loadDepartments() }
                        }
                    }

                } else if departments.isEmpty {
                    ContentUnavailableView(
                        "Chưa có chuyên khoa",
                        systemImage: "stethoscope",
                        description: Text(
                            "Cơ sở khám này chưa cập nhật danh sách chuyên khoa."
                        )
                    )

                } else {
                    
                    LazyVStack(spacing: 13) {
                        ForEach(departments) { department in
                            NavigationLink {
                                DoctorListView(
                                    clinicId: clinic.id,
                                    departmentId: department.id
                                )
                            } label: {
                                departmentCard(department)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                }
            }
            .padding(18)
        }
        .background(
            Color(red: 0.96, green: 0.98, blue: 1)
        )
        .navigationTitle("Chuyên khoa")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: clinic.id) {
            await loadDepartments()
        }
    }

    private var clinicSummary: some View {
        HStack(spacing: 14) {
            ClinicImageView(
                imageURL: clinic.imageURL,
                height: 78
            )
            .frame(width: 90)

            VStack(alignment: .leading, spacing: 7) {
                Text(clinic.name)
                    .font(.headline)

                Label(
                    clinic.address,
                    systemImage: "mappin.circle.fill"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(13)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    private func departmentCard(
        _ department: Department
    ) -> some View {
        HStack(spacing: 15) {
            Image(systemName: department.icon)
                .font(.system(size: 29))
                .foregroundStyle(blue)
                .frame(width: 75, height: 75)
                .background(
                    Color.blue.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 17)
                )

            VStack(alignment: .leading, spacing: 7) {
                Text(department.name)
                    .font(.headline)

                if !department.description.isEmpty {
                    Text(department.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.gray)
        }
        .padding(14)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 19)
        )
    }

    @MainActor
    private func loadDepartments() async {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            departments = try await service.fetchDepartments(
                clinicId: clinic.id
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
