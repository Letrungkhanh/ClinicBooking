import SwiftUI

struct VaccinationPackageDetailView: View {

    let listing: VaccinationPackageListing

    private var package: VaccinationPackage {
        listing.package
    }

    var body: some View {

        List {

            Section("Thông tin gói tiêm") {

                Text(package.name)
                    .font(.title3.bold())

                LabeledContent(
                    "Phòng khám",
                    value: listing.clinicName
                )

                LabeledContent(
                    "Đối tượng",
                    value: package.targetGroup
                )

                LabeledContent(
                    "Độ tuổi",
                    value: package.ageDescription
                )

                LabeledContent(
                    "Tổng số mũi",
                    value: "\(package.totalDoses)"
                )

                LabeledContent(
                    "Liệu trình dự kiến",
                    value: "\(package.durationDays) ngày"
                )

                if !package.description.isEmpty {

                    Text(package.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Danh sách vaccine") {

                ForEach(package.items) { item in

                    VStack(alignment: .leading, spacing: 8) {

                        Text(item.vaccineName)
                            .font(.headline)

                        if !item.manufacturer.isEmpty {

                            Text(item.manufacturer)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        LabeledContent(
                            "Số mũi",
                            value: "\(item.doseCount)"
                        )

                        LabeledContent(
                            "Đơn giá",
                            value: VaccinationPackage.formatMoney(
                                item.unitPrice
                            )
                        )

                        LabeledContent(
                            "Thành tiền",
                            value: VaccinationPackage.formatMoney(
                                item.totalPrice
                            )
                        )
                    }
                    .padding(.vertical, 5)
                }
            }

            Section("Tiến trình tiêm dự kiến") {

                ForEach(package.timeline) { dose in

                    HStack(spacing: 12) {

                        Image(systemName: "syringe.fill")
                            .foregroundStyle(.blue)
                            .frame(width: 30)

                        VStack(alignment: .leading, spacing: 5) {

                            Text(dose.vaccineName)
                                .font(.subheadline.bold())

                            Text("Mũi \(dose.doseNumber)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(
                            dose.offsetDays == 0
                            ? "Ngày bắt đầu"
                            : "Sau \(dose.offsetDays) ngày"
                        )
                        .font(.caption.bold())
                        .foregroundStyle(.blue)
                    }
                    .padding(.vertical, 5)
                }

                Text(
                    "Tiến trình tính từ ngày bắt đầu liệu trình. " +
                    "Ngày tiêm thực tế sẽ do phòng khám xác nhận."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }

            Section("Chi phí gói tiêm") {

                LabeledContent(
                    "Tổng giá tiêm lẻ",
                    value: package.formattedOriginalPrice
                )

                LabeledContent("Tiết kiệm") {

                    Text(
                        VaccinationPackage.formatMoney(
                            package.savings
                        )
                    )
                    .foregroundStyle(.green)
                }

                LabeledContent("Giá gói") {

                    Text(package.formattedPrice)
                        .font(.title3.bold())
                        .foregroundStyle(.blue)
                }
            }

            Section {

                Button {

                } label: {

                    Text("Đăng ký gói tiêm")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .disabled(true)

                Text("Chức năng đăng ký gói đang được triển khai.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Chi tiết gói tiêm")
        .navigationBarTitleDisplayMode(.inline)
    }
}
