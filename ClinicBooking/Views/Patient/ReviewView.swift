
import SwiftUI

struct ReviewView: View {

    let appointment: Appointment

    @Environment(\.dismiss) private var dismiss

    @State private var doctorRating = 0
    @State private var clinicRating = 0
    @State private var comment = ""

    @State private var step = 0
    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let reviewService = ReviewService()

    private let blue = Color(
        red: 0.02,
        green: 0.51,
        blue: 0.98
    )

    private let background = Color(
        red: 0.96,
        green: 0.98,
        blue: 1
    )

    private var canContinue: Bool {
        doctorRating > 0 && clinicRating > 0
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {

                        if step == 0 {
                            reviewContent
                        } else if step == 1 {
                            confirmationContent
                        } else {
                            successContent
                        }
                    }
                    .padding(18)
                }
                .scrollDismissesKeyboard(.interactively)

                bottomActions
            }
            .background(background)
            .navigationTitle(
                step == 1
                    ? "Xác nhận đánh giá"
                    : "Đánh giá lượt khám"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if step == 1 {
                        Button {
                            withAnimation {
                                step = 0
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                        }
                        .disabled(isSubmitting)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                    .disabled(isSubmitting)
                }
            }
            .alert(
                "Không thể gửi đánh giá",
                isPresented: $showError
            ) {
                Button("Đã hiểu", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Đã xảy ra lỗi.")
            }
        }
        .interactiveDismissDisabled(isSubmitting)
    }

    // MARK: - Bước 1: Đánh giá

    private var reviewContent: some View {
        VStack(spacing: 16) {

            VStack(spacing: 12) {
                Image(systemName: "star.square.on.square.fill")
                    .font(.system(size: 55))
                    .foregroundStyle(blue)
                    .frame(height: 80)

                Text("Chia sẻ trải nghiệm của bạn")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                Text(
                    "Đánh giá của bạn giúp nâng cao chất lượng khám chữa bệnh và hỗ trợ những bệnh nhân khác."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding(.vertical, 10)

            ratingCard(
                title: "Đánh giá bác sĩ",
                subtitle: appointment.doctorName,
                icon: "stethoscope",
                rating: $doctorRating
            )

            ratingCard(
                title: "Đánh giá phòng khám",
                subtitle: "Chất lượng dịch vụ và cơ sở vật chất",
                icon: "cross.case.fill",
                rating: $clinicRating
            )

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(
                        "Nhận xét của bạn",
                        systemImage: "text.bubble"
                    )
                    .font(.headline)

                    Spacer()

                    Text("Không bắt buộc")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                ZStack(alignment: .topLeading) {
                    if comment.isEmpty {
                        Text(
                            "Chia sẻ trải nghiệm khám bệnh của bạn..."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 12)
                        .padding(.top, 16)
                        .allowsHitTesting(false)
                    }

                    TextEditor(text: $comment)
                        .frame(height: 125)
                        .scrollContentBackground(.hidden)
                        .padding(6)
                        .opacity(comment.isEmpty ? 0.8 : 1)
                }
                .background(
                    background,
                    in: RoundedRectangle(cornerRadius: 14)
                )

                HStack {
                    Spacer()

                    Text("\(comment.count)/500")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(18)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 20)
            )
            .onChange(of: comment) { _, newValue in
                if newValue.count > 500 {
                    comment = String(newValue.prefix(500))
                }
            }

            Label(
                "Đánh giá của bạn giúp cải thiện chất lượng dịch vụ.",
                systemImage: "info.circle"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Bước 2: Xác nhận

    private var confirmationContent: some View {
        VStack(spacing: 18) {

            stepIndicator

            VStack(alignment: .leading, spacing: 16) {
                Text("Thông tin lượt khám")
                    .font(.headline)

                Divider()

                detailRow(
                    "Ngày khám",
                    appointment.date.formatted(
                        .dateTime.day().month().year()
                            .locale(Locale(identifier: "vi_VN"))
                    )
                )

                detailRow(
                    "Ca khám",
                    "\(appointment.session.label) (\(appointment.session.timeRange))"
                )

                detailRow(
                    "Bác sĩ",
                    appointment.doctorName
                )
            }
            .padding(18)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 20)
            )

            VStack(alignment: .leading, spacing: 18) {
                Text("Đánh giá của bạn")
                    .font(.headline)

                Divider()

                summaryRating(
                    title: "Đánh giá bác sĩ",
                    subtitle: appointment.doctorName,
                    icon: "stethoscope",
                    rating: doctorRating
                )

                Divider()

                summaryRating(
                    title: "Đánh giá phòng khám",
                    subtitle: "Chất lượng dịch vụ",
                    icon: "cross.case.fill",
                    rating: clinicRating
                )
            }
            .padding(18)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 20)
            )

            commentSummary
        }
    }

    // MARK: - Bước 3: Thành công

    private var successContent: some View {
        VStack(spacing: 20) {

            Spacer(minLength: 20)

            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 90))
                .foregroundStyle(.green)
                .symbolRenderingMode(.hierarchical)
                .padding(.vertical, 16)

            Text("Cảm ơn bạn\nđã gửi đánh giá!")
                .font(.system(size: 27, weight: .bold))
                .multilineTextAlignment(.center)

            Text(
                "Ý kiến của bạn giúp chúng tôi cải thiện chất lượng khám chữa bệnh và mang đến trải nghiệm tốt hơn cho những bệnh nhân khác."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)

            VStack(alignment: .leading, spacing: 18) {
                Text("Nội dung đánh giá của bạn")
                    .font(.headline)

                Divider()

                summaryRating(
                    title: "Đánh giá bác sĩ",
                    subtitle: appointment.doctorName,
                    icon: "stethoscope",
                    rating: doctorRating
                )

                Divider()

                summaryRating(
                    title: "Đánh giá phòng khám",
                    subtitle: "Chất lượng dịch vụ",
                    icon: "cross.case.fill",
                    rating: clinicRating
                )

                if !comment.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty {
                    Divider()

                    Label(
                        "Nhận xét của bạn",
                        systemImage: "text.bubble"
                    )
                    .font(.headline)

                    Text(comment)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(18)
            .background(
                .white,
                in: RoundedRectangle(cornerRadius: 20)
            )

            Spacer(minLength: 10)
        }
    }

    // MARK: - Thẻ đánh giá

    private func ratingCard(
        title: String,
        subtitle: String,
        icon: String,
        rating: Binding<Int>
    ) -> some View {
        VStack(spacing: 16) {

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 25))
                    .foregroundStyle(blue)
                    .frame(width: 54, height: 54)
                    .background(
                        blue.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 16)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.headline)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            Divider()

            HStack {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            rating.wrappedValue = star
                        }
                    } label: {
                        Image(
                            systemName: star <= rating.wrappedValue
                                ? "star.fill"
                                : "star"
                        )
                        .font(.system(size: 31))
                        .foregroundStyle(
                            star <= rating.wrappedValue
                                ? .orange
                                : .gray.opacity(0.4)
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(star) sao")
                }
            }

            if rating.wrappedValue > 0 {
                Text(ratingLabel(rating.wrappedValue))
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Color.green.opacity(0.09),
                        in: Capsule()
                    )
            } else {
                Text("Chạm vào sao để đánh giá")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func ratingLabel(_ rating: Int) -> String {
        switch rating {
        case 1: return "Rất không hài lòng · 1/5 sao"
        case 2: return "Chưa hài lòng · 2/5 sao"
        case 3: return "Bình thường · 3/5 sao"
        case 4: return "Hài lòng · 4/5 sao"
        case 5: return "Rất hài lòng · 5/5 sao"
        default: return ""
        }
    }

    // MARK: - Thành phần dùng chung

    private var stepIndicator: some View {
        HStack(spacing: 8) {
            stepCircle("checkmark", active: true)

            Rectangle()
                .fill(blue.opacity(0.4))
                .frame(height: 2)

            stepCircle("2", active: true)

            Rectangle()
                .fill(.gray.opacity(0.2))
                .frame(height: 2)

            stepCircle("3", active: false)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
    }

    private func stepCircle(
        _ value: String,
        active: Bool
    ) -> some View {
        Text(value == "checkmark" ? "✓" : value)
            .font(.subheadline.bold())
            .foregroundStyle(active ? .white : .secondary)
            .frame(width: 32, height: 32)
            .background(
                active ? blue : Color.gray.opacity(0.15),
                in: Circle()
            )
    }

    private func summaryRating(
        title: String,
        subtitle: String,
        icon: String,
        rating: Int
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(blue)
                .frame(width: 38, height: 38)
                .background(
                    blue.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 12)
                )

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.subheadline.bold())

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 5) {
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(
                            systemName: star <= rating
                                ? "star.fill"
                                : "star"
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(
                            star <= rating
                                ? .orange
                                : .gray.opacity(0.4)
                        )
                    }
                }

                Text("\(rating)/5")
                    .font(.caption.bold())
                    .foregroundStyle(blue)
            }
        }
    }

    private var commentSummary: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(
                "Nhận xét của bạn",
                systemImage: "text.bubble"
            )
            .font(.headline)

            Text(
                comment.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty
                    ? "Không có nhận xét."
                    : comment
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func detailRow(
        _ title: String,
        _ value: String
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    // MARK: - Nút dưới cùng

    private var bottomActions: some View {
        VStack(spacing: 10) {

            if step == 0 {
                primaryButton("Tiếp tục", icon: "arrow.right") {
                    withAnimation {
                        step = 1
                    }
                }
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.5)

            } else if step == 1 {
                primaryButton(
                    isSubmitting
                        ? "Đang gửi đánh giá..."
                        : "Xác nhận và gửi đánh giá",
                    icon: "paperplane.fill"
                ) {
                    Task {
                        await submitReview()
                    }
                }
                .disabled(isSubmitting)

                Button("Chỉnh sửa") {
                    withAnimation {
                        step = 0
                    }
                }
                .font(.headline)
                .foregroundStyle(blue)
                .frame(maxWidth: .infinity)
                .padding(14)
                .disabled(isSubmitting)

            } else {
                primaryButton(
                    "Quay về chi tiết lịch hẹn",
                    icon: "arrow.left"
                ) {
                    dismiss()
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(background)
    }

    private func primaryButton(
        _ title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isSubmitting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: icon)
                }

                Text(title)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(17)
            .background(
                blue,
                in: RoundedRectangle(cornerRadius: 16)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Gửi Firebase

    @MainActor
    private func submitReview() async {
        guard !isSubmitting, canContinue else { return }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await reviewService.submitReview(
                appointment: appointment,
                doctorRating: doctorRating,
                clinicRating: clinicRating,
                comment: comment
            )

            withAnimation(.easeInOut) {
                step = 2
            }

        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
