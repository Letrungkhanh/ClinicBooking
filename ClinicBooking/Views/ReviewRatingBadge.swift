
import SwiftUI

struct ReviewRatingBadge: View {

    let targetId: String
    let targetType: TargetType

    enum TargetType {
        case doctor
        case clinic
    }

    @State private var statistics = ReviewStatistics.empty
    @State private var isLoading = true

    private let service = ReviewStatisticsService()

    var body: some View {
        HStack(spacing: 6) {
            if isLoading {
                ProgressView()
                    .controlSize(.mini)
            } else if statistics.reviewCount == 0 {
                Image(systemName: "star")
                    .foregroundStyle(.secondary)

                Text("Chưa có đánh giá")
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "star.fill")
                    .foregroundStyle(.orange)

                Text(statistics.ratingText)
                    .fontWeight(.bold)

                Text("(\(statistics.reviewCount) đánh giá)")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .task(id: targetId) {
            await loadRating()
        }
    }

    @MainActor
    private func loadRating() async {
        isLoading = true
        defer { isLoading = false }

        do {
            switch targetType {
            case .doctor:
                statistics = try await service.fetchDoctorRating(
                    doctorId: targetId
                )

            case .clinic:
                statistics = try await service.fetchClinicRating(
                    clinicId: targetId
                )
            }
        } catch {
            print("Lỗi tải đánh giá:", error.localizedDescription)
            statistics = .empty
        }
    }
}
