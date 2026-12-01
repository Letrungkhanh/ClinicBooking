import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct MyVaccinationPackageBookingsView: View {

    private struct BookingRow: Identifiable {

        let id: String
        let name: String
        let patientName: String
        let clinicName: String
        let amount: Int
        let status: String
        let paymentStatus: String
        let totalDoses: Int
        let completedDoses: Int
        let createdAt: Date
    }

    @State private var bookings: [BookingRow] = []
    @State private var isLoading = true
    @State private var errorMessage = ""

    var body: some View {

        VStack(spacing: 16) {

            if isLoading {

                ProgressView("Đang tải gói tiêm...")

            } else if !errorMessage.isEmpty {

                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.subheadline)

                Button("Tải lại") {
                    Task {
                        await loadBookings()
                    }
                }

            } else if bookings.isEmpty {

                ContentUnavailableView(
                    "Chưa đăng ký gói tiêm",
                    systemImage: "syringe"
                )

            } else {

                ForEach(bookings) { booking in

                    bookingCard(booking)
                }
            }
        }
        .task {
            await loadBookings()
        }
    }

    private func bookingCard(
        _ booking: BookingRow
    ) -> some View {

        VStack(alignment: .leading, spacing: 14) {

            Text(booking.name)
                .font(.headline)

            Label(
                booking.clinicName,
                systemImage: "cross.case.fill"
            )

            Label(
                booking.patientName,
                systemImage: "person.fill"
            )

            Divider()

            LabeledContent(
                "Trạng thái",
                value:
                    VaccinationPackageBookingStatus(
                        rawValue: booking.status
                    )?.label ?? booking.status
            )

            LabeledContent(
                "Thanh toán",
                value:
                    VaccinationPaymentStatus(
                        rawValue: booking.paymentStatus
                    )?.label ?? booking.paymentStatus
            )

            LabeledContent(
                "Tổng chi phí",
                value: VaccinationPackage.formatMoney(
                    booking.amount
                )
            )

            Divider()

            Text(
                "Tiến độ: \(booking.completedDoses)/\(booking.totalDoses) mũi"
            )
            .font(.subheadline.bold())

            ProgressView(
                value: Double(booking.completedDoses),
                total: Double(max(booking.totalDoses, 1))
            )
            .tint(.blue)

            NavigationLink {

                VaccinationPackageProgressView(
                    bookingId: booking.id
                )

            } label: {

                HStack(spacing: 10) {

                    Image(systemName: "chart.bar.xaxis")

                    Text("Theo dõi liệu trình")

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                }
                .font(.subheadline.bold())
                .foregroundStyle(.blue)
                .padding(14)
                .background(
                    Color.blue.opacity(0.08)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
            }
            .buttonStyle(.plain)

            if booking.status == "pending" &&
                booking.paymentStatus == "unpaid" {

                NavigationLink {

                    VaccinationPaymentView(
                        target: .package(
                            bookingId: booking.id
                        )
                    )

                } label: {

                    Text("Tiếp tục thanh toán")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(.blue)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 12)
                        )
                }
            }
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

    @MainActor
    private func loadBookings() async {

        guard let uid = Auth.auth().currentUser?.uid else {

            bookings = []
            errorMessage = "Bạn chưa đăng nhập."
            isLoading = false
            return
        }

        isLoading = true
        errorMessage = ""

        defer {
            isLoading = false
        }

        do {

            let snapshot = try await Firestore.firestore()
                .collection("vaccinationPackageBookings")
                .whereField("patientId", isEqualTo: uid)
                .getDocuments(source: .server)

            guard Auth.auth().currentUser?.uid == uid else {

                bookings = []
                return
            }

            bookings = snapshot.documents.compactMap { doc in

                let data = doc.data()

                guard let name = data["packageName"] as? String,
                      let amount = data["amount"] as? Int,
                      amount > 0,
                      let status = data["status"] as? String,
                      let paymentStatus =
                        data["paymentStatus"] as? String,
                      let totalDoses = data["totalDoses"] as? Int,
                      totalDoses > 0,
                      let doses =
                        data["doses"] as? [[String: Any]],
                      doses.count == totalDoses,
                      let createdAt =
                        data["createdAt"] as? Timestamp else {

                    return nil
                }

                return BookingRow(
                    id: doc.documentID,
                    name: name,
                    patientName:
                        data["patientName"] as? String ?? "",
                    clinicName:
                        data["clinicName"] as? String ?? "",
                    amount: amount,
                    status: status,
                    paymentStatus: paymentStatus,
                    totalDoses: totalDoses,
                    completedDoses: doses.filter {
                        $0["status"] as? String == "completed"
                    }.count,
                    createdAt: createdAt.dateValue()
                )
            }
            .sorted {
                $0.createdAt > $1.createdAt
            }

        } catch {

            bookings = []
            errorMessage = error.localizedDescription
        }
    }
}
