
import Foundation

struct MedicalRecord: Identifiable {
    let id: String
    let appointmentId: String
    let patientId: String
    let doctorId: String

    let symptoms: String
    let diagnosis: String
    let treatment: String
    let doctorNotes: String

    let needsFollowUp: Bool
    let followUpDate: Date?
    let createdAt: Date
}
