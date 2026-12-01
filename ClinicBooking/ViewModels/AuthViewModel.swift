
import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore

@MainActor
@Observable
final class AuthViewModel {

    var user: FirebaseAuth.User?
    var role: UserRole?
    var errorMessage: String?
    var isLoading = false
    var isRoleLoading = true

    private var handle: AuthStateDidChangeListenerHandle?
    private var isRegistering = false

    init() {
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                guard let self else { return }

                self.user = user

                if self.isRegistering {
                    return
                }

                self.isRoleLoading = true
                self.role = nil

                if let user {
                    await self.loadRole(uid: user.uid)
                }

                self.isRoleLoading = false
            }
        }
    }

    // MARK: - Đăng nhập

    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await Auth.auth().signIn(
                withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Đăng ký bệnh nhân

    @discardableResult
    func signUp(
        name: String,
        email: String,
        password: String,
        phoneNumber: String = ""
    ) async -> Bool {

        guard !isLoading else { return false }

        errorMessage = nil

        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty else {
            errorMessage = "Vui lòng nhập họ và tên."
            return false
        }

        guard cleanEmail.contains("@"),
              cleanEmail.split(separator: "@").count == 2 else {
            errorMessage = "Email không hợp lệ."
            return false
        }

        guard cleanPhone.range(
            of: #"^0[0-9]{9}$"#,
            options: .regularExpression
        ) != nil else {
            errorMessage = "Số điện thoại phải gồm 10 chữ số và bắt đầu bằng 0."
            return false
        }

        guard password.count >= 8 else {
            errorMessage = "Mật khẩu phải có ít nhất 8 ký tự."
            return false
        }

        isLoading = true
        isRegistering = true
        isRoleLoading = true

        defer {
            isLoading = false
            isRegistering = false
            isRoleLoading = false
        }

        do {
            let result = try await Auth.auth().createUser(
                withEmail: cleanEmail,
                password: password
            )

            // Lưu hồ sơ với UID trùng Firebase Auth
            do {
                try await Firestore.firestore()
                    .collection("users")
                    .document(result.user.uid)
                    .setData([
                        "name": cleanName,
                        "email": cleanEmail,
                        "phoneNumber": cleanPhone,
                        "role": UserRole.patient.rawValue,
                        "createdAt": FieldValue.serverTimestamp(),
                        "updatedAt": FieldValue.serverTimestamp()
                    ])
            } catch {
                // Auth đã được tạo nhưng Firestore chưa lưu thành công.
                // Không tự xóa tài khoản; thông báo để xử lý an toàn.
                self.user = result.user
                self.role = nil
                errorMessage = """
                Tài khoản đăng nhập đã được tạo nhưng chưa lưu được hồ sơ.
                Vui lòng liên hệ hỗ trợ hoặc thử hoàn thiện hồ sơ sau.
                Chi tiết: \(error.localizedDescription)
                """
                return false
            }

            self.user = result.user
            self.role = .patient

            return true

        } catch let error as NSError {
            switch AuthErrorCode(rawValue: error.code) {
            case .emailAlreadyInUse:
                errorMessage = "Email này đã được sử dụng."
            case .invalidEmail:
                errorMessage = "Địa chỉ email không hợp lệ."
            case .weakPassword:
                errorMessage = "Mật khẩu chưa đủ mạnh."
            case .networkError:
                errorMessage = "Lỗi kết nối mạng. Vui lòng thử lại."
            default:
                errorMessage = error.localizedDescription
            }

            return false
        }
    }

    // MARK: - Đăng xuất

    func signOut() {
        do {
            try Auth.auth().signOut()
            user = nil
            role = nil
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Lấy vai trò

    private func loadRole(uid: String) async {
        do {
            let document = try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .getDocument()

            guard let rawRole = document.data()?["role"] as? String,
                  let loadedRole = UserRole(rawValue: rawRole) else {
                role = nil
                errorMessage = "Không tìm thấy vai trò của tài khoản."
                return
            }

            // Không cập nhật role của phiên đăng nhập cũ
            guard Auth.auth().currentUser?.uid == uid else {
                return
            }

            role = loadedRole

        } catch {
            role = nil
            errorMessage = error.localizedDescription
        }
    }

    
    isolated deinit {
        if let handle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

}
