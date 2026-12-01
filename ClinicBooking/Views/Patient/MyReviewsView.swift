//
//  MyReviewsView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/24/26.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct MyReviewsView: View {

    @Environment(AppointmentStore.self) private var store

    @State private var selectedTab = 0
    @State private var reviews: [String: [String: Any]] = [:]
    @State private var selectedAppointment: Appointment?
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let db = Firestore.firestore()

    private let blue = Color(
        red: 0.02, green: 0.51, blue: 0.98
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    // MARK: - Danh sách lịch khám

    private var completedAppointments: [Appointment] {

        guard let userId = Auth.auth().currentUser?.uid else {
            return []
        }

        return store.appointments
            .filter {
                $0.status == .completed &&
                $0.patientId == userId
            }
            .sorted {
                $0.date > $1.date
            }
    }

    private var pendingAppointments: [Appointment] {
        completedAppointments.filter {
            reviews[$0.id] == nil
        }
    }

    private var reviewedAppointments: [Appointment] {
        completedAppointments.filter {
            reviews[$0.id] != nil
        }
    }

    private var displayedAppointments: [Appointment] {
        selectedTab == 0
            ? pendingAppointments
            : reviewedAppointments
    }

    // MARK: - Main View

    var body: some View {

        VStack(spacing: 16) {

            if isLoading {

                Spacer()

                ProgressView("Đang tải đánh giá...")

                Spacer()

            } else if let errorMessage {

                Spacer()

                ContentUnavailableView {
                    Label(
                        "Không thể tải đánh giá",
                        systemImage: "exclamationmark.triangle"
                    )
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Thử lại") {
                        Task {
                            await loadReviews()
                        }
                    }
                }

                Spacer()

            } else {

                statisticsSection

                Picker("Trạng thái", selection: $selectedTab) {

                    Text("Chờ đánh giá")
                        .tag(0)

                    Text("Đã đánh giá")
                        .tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 18)

                if displayedAppointments.isEmpty {

                    Spacer()

                    ContentUnavailableView(
                        selectedTab == 0
                            ? "Không có lịch chờ đánh giá"
                            : "Chưa có đánh giá",
                        systemImage: "star.bubble",
                        description: Text(
                            selectedTab == 0
                                ? "Các lịch khám đã hoàn thành và chưa đánh giá sẽ xuất hiện tại đây."
                                : "Những đánh giá bạn đã gửi sẽ xuất hiện tại đây."
                        )
                    )

                    Spacer()

                } else {

                    ScrollView(showsIndicators: false) {

                        LazyVStack(spacing: 16) {

                            ForEach(displayedAppointments) {
                                appointment in

                                appointmentCard(appointment)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 20)
                    }
                    .refreshable {
                        await loadReviews()
                    }
                }
            }
        }
        .padding(.top, 16)
        .background(background)
        .navigationTitle("Đánh giá của tôi")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task {
            await loadReviews()
        }
        .sheet(
            item: $selectedAppointment,
            onDismiss: {
                Task {
                    await loadReviews()
                }
            }
        ) { appointment in

            ReviewView(appointment: appointment)
        }
    }

    // MARK: - Thống kê

    private var statisticsSection: some View {

        HStack(spacing: 12) {

            statisticCard(
                title: "Chờ đánh giá",
                count: pendingAppointments.count,
                icon: "star",
                color: .orange
            )

            statisticCard(
                title: "Đã đánh giá",
                count: reviewedAppointments.count,
                icon: "checkmark.seal.fill",
                color: blue
            )
        }
        .padding(.horizontal, 18)
    }

    private func statisticCard(
        title: String,
        count: Int,
        icon: String,
        color: Color
    ) -> some View {

        VStack(spacing: 10) {

            Image(systemName: icon)
                .font(.system(size: 25))

            Text("\(count)")
                .font(.system(size: 30, weight: .bold))

            Text(title)
                .font(.caption.bold())
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            color.opacity(0.09),
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Thẻ lịch khám

    private func appointmentCard(
        _ appointment: Appointment
    ) -> some View {

        VStack(alignment: .leading, spacing: 16) {

            HStack(spacing: 12) {

                Image(systemName: "stethoscope")
                    .font(.system(size: 26))
                    .foregroundStyle(blue)
                    .frame(width: 55, height: 55)
                    .background(
                        blue.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 15)
                    )

                VStack(alignment: .leading, spacing: 5) {

                    Text(appointment.doctorName)
                        .font(.headline)

                    Text("Lịch khám bệnh")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 5)

                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }

            Divider()

            Label {

                Text(
                    appointment.date.formatted(
                        .dateTime
                            .day()
                            .month()
                            .year()
                            .locale(Locale(identifier: "vi_VN"))
                    )
                )

            } icon: {

                Image(systemName: "calendar")
                    .foregroundStyle(blue)
            }
            .font(.subheadline)

            Label(
                appointment.session.label,
                systemImage: "clock"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            if let review = reviews[appointment.id] {

                Divider()

                ratingRow(
                    title: "Bác sĩ",
                    rating: review["doctorRating"] as? Int ?? 0
                )

                ratingRow(
                    title: "Phòng khám",
                    rating: review["clinicRating"] as? Int ?? 0
                )

                if let comment = review["comment"] as? String,
                   !comment.isEmpty {

                    VStack(alignment: .leading, spacing: 8) {

                        Text("Nhận xét của bạn")
                            .font(.subheadline.bold())

                        Text(comment)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .padding(12)
                    .background(
                        background,
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }

                Label(
                    "Đã gửi đánh giá",
                    systemImage: "checkmark.seal.fill"
                )
                .font(.caption.bold())
                .foregroundStyle(.green)

            } else {

                Button {

                    selectedAppointment = appointment

                } label: {

                    Label(
                        "Đánh giá ngay",
                        systemImage: "star.fill"
                    )
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        blue,
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Hiển thị số sao

    private func ratingRow(
        title: String,
        rating: Int
    ) -> some View {

        HStack {

            Text(title)
                .font(.subheadline.bold())

            Spacer()

            HStack(spacing: 3) {

                ForEach(1...5, id: \.self) { star in

                    Image(
                        systemName: star <= rating
                            ? "star.fill"
                            : "star"
                    )
                    .font(.system(size: 15))
                    .foregroundStyle(
                        star <= rating
                            ? Color.orange
                            : Color.gray.opacity(0.4)
                    )
                }
            }

            Text("\(rating)/5")
                .font(.caption.bold())
                .foregroundStyle(blue)
        }
    }

    // MARK: - Tải đánh giá từ Firebase

    @MainActor
    private func loadReviews() async {

        isLoading = true
        errorMessage = nil
        reviews = [:]

        defer {
            isLoading = false
        }

        guard let userId = Auth.auth().currentUser?.uid else {

            errorMessage = "Vui lòng đăng nhập để xem đánh giá."
            return
        }

        do {

            let snapshot = try await db
                .collection("reviews")
                .whereField("patientId", isEqualTo: userId)
                .getDocuments(source: .server)

            guard Auth.auth().currentUser?.uid == userId else {
                return
            }

            var result: [String: [String: Any]] = [:]

            for document in snapshot.documents {

                result[document.documentID] = document.data()
            }

            reviews = result

        } catch {

            errorMessage = error.localizedDescription
        }
    }
}
