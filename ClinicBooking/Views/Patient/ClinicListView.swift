//
//  ClinicListView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/17/26.
//

import SwiftUI

struct ClinicListView: View {

    @State private var clinics: [Clinic] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let service = ClinicService()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    private var filteredClinics: [Clinic] {
        guard !searchText.isEmpty else { return clinics }

        return clinics.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.address.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                header

                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("\(filteredClinics.count) cơ sở khám")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Spacer()

                        Text("Danh sách cơ sở")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(blue)
                    }

                    clinicContent
                }
                .padding(18)
            }
        }
        .background(background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(blue, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationTitle("Chọn cơ sở khám")
        .task {
            await loadClinics()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Tìm bệnh viện, phòng khám")
                    .font(.title2.bold())

                Text("Lựa chọn cơ sở y tế phù hợp với bạn")
                    .font(.subheadline)
                    .opacity(0.9)
            }
            .foregroundStyle(.white)

            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.gray)

                TextField(
                    "Tìm tên hoặc địa chỉ phòng khám...",
                    text: $searchText
                )
                .font(.subheadline)
                .foregroundStyle(.primary)
                .autocorrectionDisabled()

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.gray)
                    }
                }
            }
            .padding(16)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 17)
            )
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
    }

    @ViewBuilder
    private var clinicContent: some View {
        if isLoading {
            ProgressView("Đang tải phòng khám...")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)

        } else if let errorMessage {
            ContentUnavailableView {
                Label(
                    "Không thể tải dữ liệu",
                    systemImage: "wifi.exclamationmark"
                )
            } description: {
                Text(errorMessage)
            } actions: {
                Button("Thử lại") {
                    Task { await loadClinics() }
                }
            }

        } else if filteredClinics.isEmpty {
            ContentUnavailableView(
                "Không tìm thấy cơ sở khám",
                systemImage: "cross.case",
                description: Text(
                    searchText.isEmpty
                    ? "Hiện chưa có phòng khám trong hệ thống."
                    : "Hãy thử một từ khóa khác."
                )
            )

        } else {
            LazyVStack(spacing: 14) {
                ForEach(filteredClinics) { clinic in
                    NavigationLink {
                        ClinicDetailView(clinic: clinic)
                    } label: {
                        clinicCard(clinic)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func clinicCard(_ clinic: Clinic) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ClinicImageView(
                imageURL: clinic.imageURL,
                height: 118
            )
            .frame(width: 112)

            VStack(alignment: .leading, spacing: 9) {
                Text(clinic.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                ReviewRatingBadge(
                               targetId: clinic.id,
                               targetType: .clinic
                           )

                Label {
                    Text(clinic.address)
                        .lineLimit(2)
                } icon: {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundStyle(blue)
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if !clinic.description.isEmpty {
                    Text(clinic.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 5) {
                    Text("Xem chi tiết")
                        .font(.caption.bold())

                    Image(systemName: "arrow.right")
                        .font(.caption)
                }
                .foregroundStyle(blue)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 19)
        )
        .shadow(
            color: .black.opacity(0.05),
            radius: 8,
            y: 3
        )
    }

    @MainActor
    private func loadClinics() async {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            clinics = try await service.fetchClinics()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct ClinicImageView: View {

    let imageURL: String
    let height: CGFloat

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.blue.opacity(0.09)

                // 1. Ảnh được lưu trong Assets
                if UIImage(named: imageURL) != nil {

                    Image(imageURL)
                        .resizable()
                        .scaledToFill()
                        .frame(
                            width: geometry.size.width,
                            height: geometry.size.height
                        )
                        .clipped()

                // 2. Ảnh được tải từ Internet
                } else if let url = URL(string: imageURL),
                          let scheme = url.scheme?.lowercased(),
                          ["http", "https"].contains(scheme) {

                    AsyncImage(url: url) { phase in
                        switch phase {

                        case .empty:
                            ProgressView()

                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(
                                    width: geometry.size.width,
                                    height: geometry.size.height
                                )
                                .clipped()

                        case .failure:
                            placeholder

                        @unknown default:
                            placeholder
                        }
                    }

                // 3. Chưa có ảnh
                } else {
                    placeholder
                }
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 14)
            )
        }
        .frame(height: height)
    }

    private var placeholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "cross.case.fill")
                .font(.system(size: 35))
                .foregroundStyle(.blue)

            Text("Chưa có ảnh")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
