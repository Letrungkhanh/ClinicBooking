
import SwiftUI

struct ClinicDetailView: View {

    let clinic: Clinic

    @State private var showInformation = false

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    ClinicImageView(
                        imageURL: clinic.imageURL,
                        height: 230
                    )
                    .clipShape(
                        UnevenRoundedRectangle(
                            bottomLeadingRadius: 24,
                            bottomTrailingRadius: 24
                        )
                    )

                    VStack(alignment: .leading, spacing: 22) {

                        VStack(alignment: .leading, spacing: 9) {
                            Text(clinic.name)
                                .font(.title2.bold())

                            Text("Thông tin cơ sở khám")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            ReviewRatingBadge(
                                           targetId: clinic.id,
                                           targetType: .clinic
                                       )
                        }

                        VStack(alignment: .leading, spacing: 17) {
                            Label {
                                Text(clinic.address)
                            } icon: {
                                Image(systemName: "mappin.circle.fill")
                                    .foregroundStyle(blue)
                            }

                            if !clinic.phone.isEmpty {
                                Label {
                                    Text(clinic.phone)
                                } icon: {
                                    Image(systemName: "phone.fill")
                                        .foregroundStyle(blue)
                                }
                            }
                        }
                        .font(.subheadline)

                        // MARK: - Menu chức năng

                        HStack(spacing: 12) {

                            Button {
                                withAnimation(.easeInOut) {
                                    proxy.scrollTo(
                                        "clinicInformation",
                                        anchor: .top
                                    )
                                }
                            } label: {
                                facilityFeature(
                                    "Thông tin",
                                    icon: "doc.text.fill"
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                DoctorListView(
                                    clinicId: clinic.id
                                )
                            } label: {
                                facilityFeature(
                                    "Bác sĩ",
                                    icon: "person.crop.circle"
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                DepartmentListView(
                                    clinic: clinic
                                )
                            } label: {
                                facilityFeature(
                                    "Chuyên khoa",
                                    icon: "cross.case.fill"
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        Divider()

                        // MARK: - Giới thiệu

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Giới thiệu")
                                .font(.headline)

                            Text(
                                clinic.description.isEmpty
                                ? "Cơ sở khám chưa cập nhật thông tin giới thiệu."
                                : clinic.description
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .id("clinicInformation")

                        // MARK: - Xem chuyên khoa

                        NavigationLink {
                            DepartmentListView(clinic: clinic)
                        } label: {
                            HStack(spacing: 10) {
                                Spacer()

                                Image(systemName: "stethoscope")

                                Text("Xem danh sách chuyên khoa")
                                    .fontWeight(.semibold)

                                Image(systemName: "arrow.right")

                                Spacer()
                            }
                            .foregroundStyle(.white)
                            .padding(17)
                            .background(
                                blue,
                                in: RoundedRectangle(cornerRadius: 15)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                }
            }
            .background(
                Color(red: 0.96, green: 0.98, blue: 1)
            )
            .navigationTitle("Thông tin cơ sở")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func facilityFeature(
        _ title: String,
        icon: String
    ) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 25))
                .foregroundStyle(blue)

            Text(title)
                .font(.caption)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 17)
        .background(
            Color.blue.opacity(0.07),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16))
    }
}
