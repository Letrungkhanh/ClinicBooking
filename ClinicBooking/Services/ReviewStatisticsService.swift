
import Foundation
import FirebaseFirestore

struct ReviewStatistics {
    let averageRating: Double
    let reviewCount: Int

    static let empty = ReviewStatistics(
        averageRating: 0,
        reviewCount: 0
    )

    var ratingText: String {
        String(format: "%.1f", averageRating)
    }
}

final class ReviewStatisticsService {

    private let db = Firestore.firestore()

    func fetchClinicRating(
        clinicId: String
    ) async throws -> ReviewStatistics {

        let snapshot = try await db.collection("reviews")
            .whereField("clinicId", isEqualTo: clinicId)
            .getDocuments()

        let ratings = snapshot.documents.compactMap {
            ($0.data()["clinicRating"] as? NSNumber)?.doubleValue
        }

        return calculate(ratings)
    }

    func fetchDoctorRating(
        doctorId: String
    ) async throws -> ReviewStatistics {

        let snapshot = try await db.collection("reviews")
            .whereField("doctorId", isEqualTo: doctorId)
            .getDocuments()

        let ratings = snapshot.documents.compactMap {
            ($0.data()["doctorRating"] as? NSNumber)?.doubleValue
        }

        return calculate(ratings)
    }

    private func calculate(
        _ ratings: [Double]
    ) -> ReviewStatistics {

        guard !ratings.isEmpty else {
            return .empty
        }

        let average = ratings.reduce(0, +)
            / Double(ratings.count)

        return ReviewStatistics(
            averageRating: average,
            reviewCount: ratings.count
        )
    }
}
