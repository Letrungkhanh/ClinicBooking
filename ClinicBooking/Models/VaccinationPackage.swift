import Foundation

// MARK: - Vaccine trong gói tiêm

struct VaccinationPackageItem: Codable, Identifiable {

    var id: String { vaccineId }

    let vaccineId: String
    let vaccineName: String
    let manufacturer: String

    let doseCount: Int
    let firstDoseOffsetDays: Int
    let doseIntervalsDays: [Int]

    let unitPrice: Int
    let totalPrice: Int

    var isValid: Bool {

        !vaccineId.isEmpty &&
        !vaccineId.contains("/") &&
        !vaccineName.isEmpty &&
        (1...20).contains(doseCount) &&
        (0...3650).contains(firstDoseOffsetDays) &&
        doseIntervalsDays.count == doseCount - 1 &&
        doseIntervalsDays.allSatisfy {
            (1...3650).contains($0)
        }
    }
}

// MARK: - Mũi tiêm dự kiến

struct VaccinationPackageDose: Identifiable {

    var id: String {
        "\(vaccineId)_\(doseNumber)"
    }

    let vaccineId: String
    let vaccineName: String
    let doseNumber: Int
    let offsetDays: Int
}

// MARK: - Gói tiêm chủng

struct VaccinationPackage: Codable, Identifiable {

    var id: String = ""

    let clinicId: String

    let code: String
    let name: String
    let description: String
    let targetGroup: String

    let minAgeMonths: Int
    let maxAgeMonths: Int?

    let packagePrice: Int
    let originalPrice: Int

    let totalDoses: Int
    let durationDays: Int

    let items: [VaccinationPackageItem]

    let currency: String
    let isActive: Bool
    let revision: Int

    enum CodingKeys: String, CodingKey {
        case clinicId
        case code
        case name
        case description
        case targetGroup
        case minAgeMonths
        case maxAgeMonths
        case packagePrice
        case originalPrice
        case totalDoses
        case durationDays
        case items
        case currency
        case isActive
        case revision
    }

    var savings: Int {
        max(originalPrice - packagePrice, 0)
    }

    var ageDescription: String {

        if let maxAgeMonths {
            return "\(minAgeMonths) - \(maxAgeMonths) tháng tuổi"
        }

        return "Từ \(minAgeMonths) tháng tuổi"
    }

    var formattedPrice: String {
        Self.formatMoney(packagePrice)
    }

    var formattedOriginalPrice: String {
        Self.formatMoney(originalPrice)
    }

    static func formatMoney(_ amount: Int) -> String {

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "vi_VN")

        let value = formatter.string(
            from: NSNumber(value: amount)
        ) ?? String(amount)

        return "\(value) đ"
    }

    // MARK: - Tiến trình tiêm dự kiến

    var timeline: [VaccinationPackageDose] {

        var result: [VaccinationPackageDose] = []

        for item in items where item.isValid {

            var offset = item.firstDoseOffsetDays

            for dose in 1...item.doseCount {

                result.append(
                    VaccinationPackageDose(
                        vaccineId: item.vaccineId,
                        vaccineName: item.vaccineName,
                        doseNumber: dose,
                        offsetDays: offset
                    )
                )

                if dose < item.doseCount {
                    offset += item.doseIntervalsDays[dose - 1]
                }
            }
        }

        return result.sorted {

            if $0.offsetDays != $1.offsetDays {
                return $0.offsetDays < $1.offsetDays
            }

            if $0.vaccineName != $1.vaccineName {
                return $0.vaccineName < $1.vaccineName
            }

            if $0.vaccineId != $1.vaccineId {
                return $0.vaccineId < $1.vaccineId
            }

            return $0.doseNumber < $1.doseNumber
        }
    }

    var isValid: Bool {

        guard isActive,
              !clinicId.isEmpty,
              !clinicId.contains("/"),
              !name.isEmpty,
              currency == "VND",
              revision > 0,
              packagePrice > 0,
              originalPrice >= packagePrice,
              (0...1440).contains(minAgeMonths),
              (1...30).contains(items.count),
              items.allSatisfy({ $0.isValid }),
              Set(items.map { $0.vaccineId }).count == items.count
        else {
            return false
        }

        if let maxAgeMonths {

            guard maxAgeMonths >= minAgeMonths,
                  maxAgeMonths <= 1440 else {
                return false
            }
        }

        let doses = timeline

        return doses.count == totalDoses &&
            doses.last?.offsetDays == durationDays
    }
}
