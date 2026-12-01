//
//  PatientNavigation.swift
//  ClinicBooking
//
//  Created by Trung Khánh on 10/20/26.
//

import Foundation
import Foundation
import Observation

@MainActor
@Observable
final class PatientNavigation {
    var requestedTab: Int?
    var resetID = UUID()

    func navigate(to tab: Int) {
        requestedTab = tab
        resetID = UUID()
    }
}
