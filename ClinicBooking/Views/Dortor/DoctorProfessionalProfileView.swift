
import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct DoctorProfessionalProfileView: View {

    @State private var doctor: Doctor?
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let blue = Color(
        red: 0.04, green: 0.49, blue: 0.96
    )

    private let background = Color(
        red: 0.96, green: 0.98, blue: 1
    )

    var body: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 18) {

                if isLoading {

                    ProgressView("Đang tải hồ sơ bác sĩ...")
                        .padding(30)

                } else if let errorMessage {

                    errorContent(errorMessage)

                } else if let doctor {

                    profileCard(doctor)

                    professionalCard(doctor)

                    biographyCard(doctor)

                    Label(
                        "Thông tin chuyên môn được quản lý bởi đơn vị có thẩm quyền.",
                        systemImage: "info.circle"
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
            }
            .padding(18)
        }
        .background(background)
        .navigationTitle("Hồ sơ chuyên môn")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadDoctorProfile()
        }
        .refreshable {
            await loadDoctorProfile()
        }
    }

    // MARK: - Thông tin bác sĩ

    private func profileCard(
        _ doctor: Doctor
    ) -> some View {

        VStack(spacing: 12) {

            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(blue)

            Text(doctor.name)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text("Chuyên khoa \(doctor.specialty)")
                .font(.subheadline)
                .foregroundStyle(blue)

            Label(
                "Hồ sơ đã liên kết",
                systemImage: "checkmark.seal.fill"
            )
            .font(.caption.bold())
            .foregroundStyle(.green)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Color.green.opacity(0.1),
                in: Capsule()
            )
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Thông tin chuyên môn

    private func professionalCard(
        _ doctor: Doctor
    ) -> some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("THÔNG TIN CHUYÊN MÔN")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            infoRow(
                title: "Chuyên khoa",
                value: doctor.specialty,
                icon: "stethoscope"
            )

            Divider()

            infoRow(
                title: "Bằng cấp",
                value: doctor.qualification,
                icon: "graduationcap.fill"
            )

            Divider()

            infoRow(
                title: "Kinh nghiệm",
                value: "\(doctor.experienceYears) năm",
                icon: "briefcase.fill"
            )

            Divider()

            infoRow(
                title: "Mã hồ sơ bác sĩ",
                value: doctor.id,
                icon: "person.text.rectangle"
            )

            Divider()

            infoRow(
                title: "Trạng thái hồ sơ",
                value: doctor.active
                    ? "Đang hoạt động"
                    : "Ngừng hoạt động",
                icon: "checkmark.shield"
            )
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Giới thiệu bác sĩ

    private func biographyCard(
        _ doctor: Doctor
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("GIỚI THIỆU BÁC SĨ")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            Text(
                doctor.biography.isEmpty
                    ? "Chưa cập nhật thông tin giới thiệu."
                    : doctor.biography
            )
            .font(.subheadline)
            .lineSpacing(5)
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Dòng thông tin

    private func infoRow(
        title: String,
        value: String,
        icon: String
    ) -> some View {

        HStack(spacing: 14) {

            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(blue)
                .frame(width: 44, height: 44)
                .background(
                    blue.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 12)
                )

            VStack(alignment: .leading, spacing: 5) {

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(
                    value.isEmpty
                        ? "Chưa cập nhật"
                        : value
                )
                .font(.subheadline.weight(.semibold))
            }

            Spacer()
        }
    }

    // MARK: - Hiển thị lỗi

    private func errorContent(
        _ message: String
    ) -> some View {

        VStack(spacing: 16) {

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 42))
                .foregroundStyle(.orange)

            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)

            Button("Thử lại") {
                Task {
                    await loadDoctorProfile()
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(blue)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            .white,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Firebase

    @MainActor
    private func loadDoctorProfile() async {

        isLoading = true
        errorMessage = nil
        doctor = nil

        defer {
            isLoading = false
        }

        guard let uid = Auth.auth().currentUser?.uid else {

            errorMessage = "Bạn chưa đăng nhập."
            return
        }

        let db = Firestore.firestore()

        do {

            // Bước 1: Lấy tài khoản đang đăng nhập

            let userDocument = try await db
                .collection("users")
                .document(uid)
                .getDocument(source: .server)

            guard let userData = userDocument.data() else {

                errorMessage = "Không tìm thấy tài khoản."
                return
            }

            guard userData["role"] as? String == "doctor" else {

                errorMessage = "Tài khoản không có quyền bác sĩ."
                return
            }

            // Bước 2: Lấy ID hồ sơ bác sĩ

            guard let doctorId = userData["doctorId"] as? String,
                  !doctorId.isEmpty else {

                errorMessage =
                    "Tài khoản chưa liên kết với hồ sơ bác sĩ."

                return
            }

            // Bước 3: Lấy hồ sơ chuyên môn

            let doctorDocument = try await db
                .collection("doctors")
                .document(doctorId)
                .getDocument(source: .server)

            guard let data = doctorDocument.data() else {

                errorMessage = "Không tìm thấy hồ sơ bác sĩ."
                return
            }

            // Bước 4: Kiểm tra liên kết tài khoản

            guard let linkedUserId = data["userId"] as? String,
                  linkedUserId == uid else {

                errorMessage =
                    "Liên kết tài khoản và hồ sơ bác sĩ không chính xác."

                return
            }

            guard Auth.auth().currentUser?.uid == uid else {
                return
            }

            // Bước 5: Chuyển dữ liệu sang model Doctor

            doctor = Doctor(
                id: doctorDocument.documentID,
                name: data["name"] as? String ?? "",
                specialty: data["specialty"] as? String ?? "",
                userId: linkedUserId,
                clinicId: data["clinicId"] as? String ?? "",
                departmentId: data["departmentId"] as? String ?? "",
                experienceYears:
                    (data["experienceYears"] as? NSNumber)?
                        .intValue ?? 0,
                qualification:
                    data["qualification"] as? String ?? "",
                biography:
                    data["biography"] as? String ?? "",
                imageURL:
                    data["imageURL"] as? String ?? "",
                active:
                    data["active"] as? Bool ?? false
            )

        } catch {

            errorMessage = error.localizedDescription
        }
    }
}
