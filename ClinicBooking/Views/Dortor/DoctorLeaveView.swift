
import SwiftUI

struct DoctorLeaveView: View {

    let doctorName: String

    @State private var leaveDate = Date()
    @State private var selectedSession: DoctorLeaveSession = .fullDay
    @State private var reason = ""

    @State private var requests: [DoctorLeaveRequest] = []

    @State private var isSubmitting = false
    @State private var isLoading = false
    @State private var cancellingId: String?

    @State private var errorMessage: String?
    @State private var showSuccess = false
    @State private var requestToCancel: DoctorLeaveRequest?

    private let service = DoctorLeaveService()

    private let blue = Color(
        red: 0.02,
        green: 0.55,
        blue: 0.97
    )

    // MARK: - Múi giờ Việt Nam

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = TimeZone(
            identifier: "Asia/Ho_Chi_Minh"
        )!

        return calendar
    }

    private func formatDate(_ date: Date) -> String {

        let formatter = DateFormatter()

        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "dd/MM/yyyy"

        return formatter.string(from: date)
    }

    // MARK: - Phân loại ngày nghỉ

    private var activeRequests: [DoctorLeaveRequest] {
        requests.filter { $0.status == .active }
    }

    private var cancelledRequests: [DoctorLeaveRequest] {
        requests.filter { $0.status == .cancelled }
    }

    // MARK: - Giao diện chính

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                headerSection

                requestForm

                requestHistory
            }
            .padding(16)
        }
        .background(
            Color(uiColor: .systemGroupedBackground)
        )
        .navigationTitle("Ngày không nhận lịch")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadRequests()
        }
        .refreshable {
            await loadRequests()
        }
        .alert(
            "Đăng ký thành công",
            isPresented: $showSuccess
        ) {

            Button("Đóng", role: .cancel) {}

        } message: {

            Text(
                "Ngày không nhận lịch đã được lưu thành công."
            )
        }
        .alert(
            "Thông báo",
            isPresented: Binding(
                get: {
                    errorMessage != nil
                },
                set: {
                    if !$0 {
                        errorMessage = nil
                    }
                }
            )
        ) {

            Button("Đóng", role: .cancel) {
                errorMessage = nil
            }

        } message: {

            Text(errorMessage ?? "")
        }
        .confirmationDialog(
            "Hủy ngày không nhận lịch?",
            isPresented: Binding(
                get: {
                    requestToCancel != nil
                },
                set: {
                    if !$0 {
                        requestToCancel = nil
                    }
                }
            ),
            titleVisibility: .visible,
            presenting: requestToCancel
        ) { request in

            Button(
                "Xác nhận hủy",
                role: .destructive
            ) {

                Task {
                    await cancelRequest(request)
                }
            }

            Button("Đóng", role: .cancel) {
                requestToCancel = nil
            }

        } message: { _ in

            Text(
                "Bạn có chắc chắn muốn hủy ngày không nhận lịch này không?"
            )
        }
    }

    // MARK: - Header

    private var headerSection: some View {

        HStack(spacing: 14) {

            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 30))
                .foregroundStyle(blue)
                .frame(width: 58, height: 58)
                .background(blue.opacity(0.1))
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

            VStack(alignment: .leading, spacing: 5) {

                Text("Quản lý ngày không nhận lịch")
                    .font(.title3.bold())

                Text(
                    "Chủ động thiết lập thời gian không nhận lịch khám từ bệnh nhân."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(16)
        .background(.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Form đăng ký

    private var requestForm: some View {

        VStack(alignment: .leading, spacing: 18) {

            Text("Đăng ký ngày không nhận lịch")
                .font(.headline)

            DatePicker(
                "Chọn ngày",
                selection: $leaveDate,
                in: calendar.startOfDay(for: Date())...,
                displayedComponents: .date
            )
            .datePickerStyle(.compact)
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(
                \.locale,
                Locale(identifier: "vi_VN")
            )
            .disabled(isSubmitting)

            Divider()

            Text("Thời gian")
                .font(.subheadline.weight(.semibold))

            Picker(
                "Buổi nghỉ",
                selection: $selectedSession
            ) {

                ForEach(
                    DoctorLeaveSession.allCases,
                    id: \.self
                ) { session in

                    Text(session.label)
                        .tag(session)
                }
            }
            .pickerStyle(.segmented)
            .disabled(isSubmitting)

            Divider()

            Text("Lý do")
                .font(.subheadline.weight(.semibold))

            TextField(
                "Ví dụ: Việc cá nhân, nghỉ ngơi...",
                text: $reason,
                axis: .vertical
            )
            .lineLimit(3...5)
            .padding(12)
            .background(
                Color(uiColor: .systemGray6)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 12)
            )
            .disabled(isSubmitting)

            Button {

                Task {
                    await submitRequest()
                }

            } label: {

                HStack {

                    Spacer()

                    if isSubmitting {

                        ProgressView()
                            .tint(.white)

                    } else {

                        Image(
                            systemName: "calendar.badge.plus"
                        )

                        Text("Xác nhận không nhận lịch")
                    }

                    Spacer()
                }
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .padding(.vertical, 14)
                .background(
                    blue.opacity(
                        isSubmitDisabled ? 0.5 : 1
                    )
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
            }
            .disabled(isSubmitDisabled)
        }
        .padding(16)
        .background(.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Kiểm tra nút đăng ký

    private var isSubmitDisabled: Bool {

        isSubmitting ||

        isLoading ||

        cancellingId != nil ||

        reason.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    // MARK: - Danh sách ngày nghỉ

    private var requestHistory: some View {

        VStack(alignment: .leading, spacing: 14) {

            Text("Danh sách ngày không nhận lịch")
                .font(.headline)

            if isLoading && requests.isEmpty {

                ProgressView("Đang tải...")
                    .frame(maxWidth: .infinity)
                    .padding(30)

            } else if requests.isEmpty {

                ContentUnavailableView(
                    "Chưa có ngày nghỉ",
                    systemImage: "calendar",
                    description: Text(
                        "Những ngày bạn không nhận lịch sẽ xuất hiện tại đây."
                    )
                )

            } else {

                if !activeRequests.isEmpty {

                    Text("Đang áp dụng")
                        .font(.subheadline.bold())
                        .foregroundStyle(.secondary)

                    ForEach(activeRequests) { request in

                        requestCard(request)
                    }
                }

                if !cancelledRequests.isEmpty {

                    Text("Đã hủy")
                        .font(.subheadline.bold())
                        .foregroundStyle(.secondary)

                    ForEach(cancelledRequests) { request in

                        requestCard(request)
                    }
                }
            }
        }
    }

    // MARK: - Card ngày không nhận lịch

    private func requestCard(
        _ request: DoctorLeaveRequest
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack {

                Text(
                    formatDate(request.leaveDate)
                )
                .font(.headline)

                Spacer()

                Text(request.status.label)
                    .font(.caption.bold())
                    .foregroundStyle(
                        request.status == .active
                        ? Color.green
                        : Color.gray
                    )
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        (
                            request.status == .active
                            ? Color.green
                            : Color.gray
                        ).opacity(0.1)
                    )
                    .clipShape(Capsule())
            }

            Label(
                request.session.label,
                systemImage: "clock"
            )
            .font(.subheadline)

            if !request.reason.isEmpty {

                Text(request.reason)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if request.status == .active {

                Button {

                    requestToCancel = request

                } label: {

                    HStack {

                        if cancellingId == request.id {

                            ProgressView()

                        } else {

                            Image(
                                systemName: "xmark.circle"
                            )

                            Text(
                                "Hủy ngày không nhận lịch"
                            )
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.red)
                }
                .disabled(
                    cancellingId != nil ||
                    isSubmitting ||
                    isLoading
                )
            }
        }
        .padding(16)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - Tải danh sách ngày nghỉ

    @MainActor
    private func loadRequests() async {

        guard !isLoading else {
            return
        }

        isLoading = true

        defer {
            isLoading = false
        }

        do {

            requests = try await service.fetchMyRequests()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Đăng ký ngày không nhận lịch

    @MainActor
    private func submitRequest() async {

        guard !isSubmitting,
              !isLoading,
              cancellingId == nil else {
            return
        }

        errorMessage = nil

        isSubmitting = true

        defer {
            isSubmitting = false
        }

        do {

            try await service.submitLeaveRequest(
                doctorName: doctorName,
                leaveDate: leaveDate,
                session: selectedSession,
                reason: reason
            )

            reason = ""

            await loadRequests()

            if errorMessage == nil {

                showSuccess = true
            }

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Hủy ngày không nhận lịch

    @MainActor
    private func cancelRequest(
        _ request: DoctorLeaveRequest
    ) async {

        guard cancellingId == nil,
              !isSubmitting,
              !isLoading else {
            return
        }

        errorMessage = nil

        cancellingId = request.id

        defer {

            cancellingId = nil

            requestToCancel = nil
        }

        do {

            try await service.cancelLeaveRequest(
                requestId: request.id
            )

            await loadRequests()

        } catch {

            errorMessage = error.localizedDescription
        }
    }
}
