
import SwiftUI

struct ProfileDetailView: View {
    let profile: AppUser?
    let email: String

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 85))
                    .foregroundStyle(.blue)

                Text(profile?.name ?? "Người dùng")
                    .font(.title2.bold())

                VStack(spacing: 0) {
                    detailRow("Họ và tên", profile?.name)
                    Divider()
                    detailRow("Email", profile?.email ?? email)
                    Divider()
                    detailRow("Số điện thoại", profile?.phoneNumber)
                    Divider()
                    detailRow(
                        "Ngày sinh",
                        profile?.dateOfBirth?.formatted(
                            .dateTime.day().month().year()
                        )
                    )
                    Divider()
                    detailRow("Giới tính", genderLabel)
                    Divider()
                    detailRow("Địa chỉ", profile?.address)
                }
                .padding(18)
                .background(
                    .white,
                    in: RoundedRectangle(cornerRadius: 20)
                )
            }
            .padding(18)
        }
        .background(Color(red: 0.96, green: 0.98, blue: 1))
        .navigationTitle("Thông tin cá nhân")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var genderLabel: String {
        switch profile?.gender {
        case "male": return "Nam"
        case "female": return "Nữ"
        case "other": return "Khác"
        default: return "Chưa cập nhật"
        }
    }

    private func detailRow(
        _ title: String,
        _ value: String?
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value?.isEmpty == false
                 ? value!
                 : "Chưa cập nhật")
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 15)
    }
}
//
//  ProfileDetailView.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/20/26.
//

