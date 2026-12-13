//
//  WMATA_StationApp.swift
//  WMATA Station
//
//  Created by Randall Wood on 2021-01-03.
//

import SwiftUI

@main
struct WMATAStationApp: App {

    @State private var locationManager = LocationManager()

    var body: some Scene {
        WindowGroup {
            LinesView()
                .environment(LinesManager.standard)
                .environment(locationManager)
                .environment(CacheManager.standard)
        }
    }
}
