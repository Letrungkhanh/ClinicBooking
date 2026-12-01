//
//  Clinic.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/17/26.
//


import Foundation

struct Clinic: Identifiable {
    let id: String
    let name: String
    let address: String
    let description: String
    let phone: String
    let imageURL: String
    let latitude: Double
    let longitude: Double
}
