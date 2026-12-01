import Foundation
import Observation

@MainActor
@Observable
final class VaccinationPackageViewModel {

    private let service = VaccinationPackageService()

    var packages: [VaccinationPackageListing] = []

    var isLoading = false
    var errorMessage: String?

    var searchText = ""

    var filteredPackages: [VaccinationPackageListing] {

        let keyword = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !keyword.isEmpty else {
            return packages
        }

        return packages.filter {

            $0.package.name.localizedCaseInsensitiveContains(keyword) ||
            $0.clinicName.localizedCaseInsensitiveContains(keyword) ||
            $0.package.targetGroup.localizedCaseInsensitiveContains(keyword)
        }
    }

    func fetchPackages() async {

        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {

            packages = try await service.fetchActivePackages()

        } catch {

            packages = []
            errorMessage = error.localizedDescription
        }
    }
}
