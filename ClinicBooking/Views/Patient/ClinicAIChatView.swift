
import SwiftUI

struct ClinicAIChatView: View {

    @State private var service = ClinicAIService()

    @State private var messages: [ChatMessage] = [
        ChatMessage(
            text: """
            Xin chào! Mình là Clinic AI.

            Mình có thể giúp bạn tìm hiểu kiến thức sức khỏe,
            giải đáp thắc mắc và hướng dẫn sử dụng ClinicBooking.

            Bạn muốn tìm hiểu vấn đề gì hôm nay?
            """,
            isUser: false
        )
    ]

    @State private var inputMessage = ""
    @State private var isLoading = false

    private let suggestions = [
        "Tôi bị đau đầu thường xuyên",
        "Cách đặt lịch khám",
        "Tôi muốn đăng ký tiêm chủng"
    ]

    var body: some View {
        VStack(spacing: 0) {

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 14) {

                        ForEach(messages) { message in
                            messageBubble(message)
                                .id(message.id)
                        }

                        if isLoading {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Clinic AI đang trả lời...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Spacer()
                            }
                            .padding(.horizontal)
                            .id("loading")
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) {
                    withAnimation(.easeOut(duration: 0.25)) {
                        if let last = messages.last {
                            proxy.scrollTo(
                                last.id,
                                anchor: .bottom
                            )
                        }
                    }
                }
                .onChange(of: isLoading) {
                    if isLoading {
                        withAnimation {
                            proxy.scrollTo(
                                "loading",
                                anchor: .bottom
                            )
                        }
                    }
                }
            }

            if messages.count == 1 {
                suggestionsView
            }

            Divider()

            inputArea
        }
        .navigationTitle("Clinic AI")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func messageBubble(
        _ message: ChatMessage
    ) -> some View {

        HStack(alignment: .bottom, spacing: 8) {

            if message.isUser {
                Spacer(minLength: 48)
            } else {
                Image(systemName: "cross.case.fill")
                    .foregroundStyle(.blue)
                    .frame(width: 28, height: 28)
            }

            Text(message.text)
                .font(.subheadline)
                .padding(12)
                .background(
                    message.isUser
                    ? Color.blue
                    : Color(.secondarySystemBackground)
                )
                .foregroundStyle(
                    message.isUser ? .white : .primary
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

            if !message.isUser {
                Spacer(minLength: 48)
            }
        }
    }

    private var suggestionsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        inputMessage = suggestion
                        Task {
                            await sendMessage()
                        }
                    } label: {
                        Text(suggestion)
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                Color.blue.opacity(0.08)
                            )
                            .clipShape(Capsule())
                    }
                    .disabled(isLoading)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
    }

    private var inputArea: some View {
        HStack(spacing: 10) {

            TextField(
                "Nhập câu hỏi...",
                text: $inputMessage,
                axis: .vertical
            )
            .lineLimit(1...4)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Color(.secondarySystemBackground)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 20)
            )

            Button {
                Task {
                    await sendMessage()
                }
            } label: {
                Image(systemName: "paperplane.fill")
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.blue)
                    .clipShape(Circle())
            }
            .disabled(
                inputMessage.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty || isLoading
            )
            .opacity(isLoading ? 0.5 : 1)
        }
        .padding()
    }

    @MainActor
    private func sendMessage() async {

        let question = inputMessage.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !question.isEmpty, !isLoading else {
            return
        }

        let history = messages.dropFirst().map {
            ClinicAIMessage(
                text: $0.text,
                isUser: $0.isUser
            )
        }

        messages.append(
            ChatMessage(
                text: question,
                isUser: true
            )
        )

        inputMessage = ""
        isLoading = true

        defer {
            isLoading = false
        }

        do {
            let answer = try await service.sendMessage(
                question,
                history: history
            )

            messages.append(
                ChatMessage(
                    text: answer,
                    isUser: false
                )
            )

        } catch {
            let errorDetail = String(describing: error)

            print("========== CLINIC AI ERROR ==========")
            print(errorDetail)
            print("=====================================")

            #if DEBUG
            let message = "Lỗi Gemini: \(errorDetail)"
            #else
            let message = "Clinic AI tạm thời không khả dụng. Vui lòng thử lại sau."
            #endif

            messages.append(
                ChatMessage(
                    text: message,
                    isUser: false
                )
            )
        }
    }
}

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}
