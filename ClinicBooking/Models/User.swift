
import Foundation

enum UserRole: String {
    case patient
    case doctor
    case staff
    case admin
}

struct AppUser: Identifiable {
    let id: String

    var name: String
    var email: String
    var role: UserRole

    // Liên kết với hồ sơ bác sĩ
    var doctorId: String = ""

    var phoneNumber: String = ""
    var dateOfBirth: Date? = nil
    var gender: String = ""
    var address: String = ""
    var avatarURL: String = ""
    var createdAt: Date? = nil
    var updatedAt: Date? = nil
}
