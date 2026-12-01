//
//  VaccinationViewModel.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 11/16/26.
//


import Foundation
import Observation

// MARK: - Vaccination ViewModel

@MainActor
@Observable
final class VaccinationViewModel {

    // MARK: - Service
    private let service = VaccinationService()
    // MARK: - Dữ liệu lịch tiêm

    var schedules: [VaccinationSchedule] = []
    // MARK: - Dữ liệu đăng ký của bệnh nhân

    var myBookings: [VaccinationBooking] = []
    // MARK: - Trạng thái tải dữ liệu

    var isLoadingSchedules = false
    var isLoadingBookings = false
    var isRegistering = false

    var cancellingBookingID: String?
    // MARK: - Thông báo

    var errorMessage: String?
    var successMessage: String?

    // MARK: - Lấy danh sách lịch tiêm công khai

    func fetchSchedules() async {

        isLoadingSchedules = true
        errorMessage = nil

        defer {
            isLoadingSchedules = false
        }

        do {

            schedules = try await service.fetchPublishedSchedules()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Lấy danh sách lịch tiêm của bệnh nhân

    func fetchMyBookings() async {

        isLoadingBookings = true
        errorMessage = nil

        defer {
            isLoadingBookings = false
        }

        do {

            myBookings = try await service.fetchMyBookings()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Đăng ký lịch tiêm

    func registerForVaccination(
        scheduleId: String,
        patientName: String,
        phoneNumber: String,
        note: String = "",
        recipient: VaccinationRecipient
    ) async -> Bool {
        guard !isRegistering else {
            return false
        }

        isRegistering = true
        errorMessage = nil
        successMessage = nil

        defer {
            isRegistering = false
        }

        do {

            try await service.registerForVaccination(
                scheduleId: scheduleId,
                patientName: patientName,
                phoneNumber: phoneNumber,
                note: note,
                recipient: recipient
            )

            successMessage = "Đã giữ chỗ. Vui lòng hoàn tất thanh toán!"

            // Cập nhật lại dữ liệu sau khi đăng ký

            await fetchSchedules()
            await fetchMyBookings()

            return true

        } catch {

            errorMessage = error.localizedDescription

            return false
        }
    }

    // MARK: - Hủy lịch tiêm

    func cancelBooking(bookingId: String) async -> Bool {

        cancellingBookingID = bookingId
        errorMessage = nil
        successMessage = nil

        defer {
            cancellingBookingID = nil
        }

        do {

            try await service.cancelBooking(
                bookingId: bookingId
            )

            successMessage = "Đã hủy lịch tiêm thành công!"

            // Cập nhật lại dữ liệu

            await fetchMyBookings()
            await fetchSchedules()

            return true

        } catch {

            errorMessage = error.localizedDescription

            return false
        }
    }

    // MARK: - Xóa thông báo

    func clearMessages() {

        errorMessage = nil
        successMessage = nil
    }
}

