//
//  Department.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/18/26.
//


import Foundation

struct Department: Identifiable {
    let id: String
    let clinicId: String
    let name: String
    let description: String
    let icon: String
    let active: Bool
}
