import SwiftUI

struct VaccinationPackagesView: View {

    @State private var viewModel =
        VaccinationPackageViewModel()

    private let blue = Color(
        red: 0.02,
        green: 0.55,
        blue: 0.97
    )

    var body: some View {

        VStack(alignment: .leading, spacing: 18) {

            headerSection

            HStack {

                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField(
                    "Tìm gói tiêm, phòng khám...",
                    text: $viewModel.searchText
                )
            }
            .padding(14)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 12)
            )

            if viewModel.isLoading {

                ProgressView("Đang tải gói tiêm...")
                    .frame(maxWidth: .infinity)
                    .padding(30)

            } else if let error = viewModel.errorMessage {

                VStack(spacing: 12) {

                    Text(error)
                        .foregroundStyle(.red)
                        .font(.footnote)

                    Button("Tải lại") {
                        Task {
                            await viewModel.fetchPackages()
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(20)

            } else if viewModel.filteredPackages.isEmpty {

                ContentUnavailableView(
                    "Chưa có gói tiêm phù hợp",
                    systemImage: "syringe",
                    description: Text(
                        "Vui lòng thử lại hoặc tìm kiếm gói khác."
                    )
                )

            } else {

                HStack {

                    Text("Danh sách gói tiêm")
                        .font(.headline)

                    Spacer()

                    Text(
                        "\(viewModel.filteredPackages.count) gói"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                LazyVStack(spacing: 14) {

                    ForEach(viewModel.filteredPackages) { listing in

                        NavigationLink {

                            VaccinationPackageDetailView(
                                listing: listing
                            )

                        } label: {

                            packageCard(listing)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .task {
            await viewModel.fetchPackages()
        }
    }

    private var headerSection: some View {

        HStack(alignment: .top) {

            VStack(alignment: .leading, spacing: 8) {

                Text("Gói tiêm chủng")
                    .font(.title2.bold())

                Text("Chủ động chăm sóc sức khỏe cho cả gia đình")
                    .font(.subheadline)
            }

            Spacer()

            Image(systemName: "shield.checkered")
                .font(.system(size: 32))
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [blue, .cyan],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    private func packageCard(
        _ listing: VaccinationPackageListing
    ) -> some View {

        let package = listing.package

        return VStack(alignment: .leading, spacing: 14) {

            HStack(alignment: .top) {

                Image(systemName: "syringe.fill")
                    .font(.title2)
                    .foregroundStyle(blue)
                    .frame(width: 48, height: 48)
                    .background(blue.opacity(0.1))
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )

                VStack(alignment: .leading, spacing: 5) {

                    Text(package.name)
                        .font(.headline)

                    Text(listing.clinicName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            Divider()

            Label(
                package.targetGroup,
                systemImage: "person.2.fill"
            )

            Label(
                "\(package.items.count) loại vaccine - \(package.totalDoses) mũi",
                systemImage: "syringe"
            )

            Label(
                "Liệu trình dự kiến: \(package.durationDays) ngày",
                systemImage: "calendar"
            )

            Label(
                package.ageDescription,
                systemImage: "person.crop.circle"
            )

            Divider()

            HStack {

                VStack(alignment: .leading, spacing: 5) {

                    if package.savings > 0 {

                        Text(package.formattedOriginalPrice)
                            .font(.caption)
                            .strikethrough()
                            .foregroundStyle(.secondary)
                    }

                    Text(package.formattedPrice)
                        .font(.title2.bold())
                        .foregroundStyle(blue)
                }

                Spacer()

                if package.savings > 0 {

                    Text(
                        "Tiết kiệm " +
                        VaccinationPackage.formatMoney(
                            package.savings
                        )
                    )
                    .font(.caption.bold())
                    .foregroundStyle(.green)
                    .padding(8)
                    .background(.green.opacity(0.1))
                    .clipShape(
                        RoundedRectangle(cornerRadius: 8)
                    )
                }
            }

            Text("Xem chi tiết gói tiêm")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(13)
                .background(blue)
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
        }
        .font(.subheadline)
        .padding(16)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }
}
