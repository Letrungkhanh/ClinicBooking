import Foundation
import Observation

@MainActor
@Observable
final class VaccinationPackageBookingViewModel {

    private let service =
        VaccinationPackageBookingService()

    var isRegistering = false

    var errorMessage: String?

    var bookingId: String?

    func register(
        listing: VaccinationPackageListing,
        recipient: VaccinationRecipient
    ) async -> Bool {

        guard !isRegistering,
              bookingId == nil else {
            return false
        }

        isRegistering = true
        errorMessage = nil

        defer {
            isRegistering = false
        }

        do {

            bookingId = try await service.register(
                listing: listing,
                recipient: recipient
            )

            return true

        } catch {

            errorMessage = error.localizedDescription

            return false
        }
    }
}
