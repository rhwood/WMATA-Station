//
//  WalkingTimeView.swift
//  WMATA Station
//
//  Created by Randall Wood on 8/28/21.
//

import SwiftUI
import CoreLocation
import MapKit
import WMATA

struct WalkingTimeView: View {

    var station: Station
    var spacing: CGFloat
    let formatter = DateComponentsFormatter()
    @Environment(LocationManager.self) private var locationManager

    var body: some View {
        let walkingTime = walkingTime(station: station)
        if walkingTime > 0, let text = formatter.string(from: walkingTime) {
            HStack(spacing: spacing) {
                Image(systemName: "figure.walk").imageScale(.small)
                Text(text)
            }
        }
    }

    init(station: Station, spacing: CGFloat) {
        self.station = station
        self.spacing = spacing
        formatter.unitsStyle = .short
        formatter.maximumUnitCount = 1
    }

    func walkingTime(station: Station) -> TimeInterval {
        switch locationManager.authorizationStatus {
        case .denied, .notDetermined, .restricted:
            return 0
        default:
            return 100
        }
    }
}

#Preview("Authorized") {
    WalkingTimeView(station: .metroCenterUpper, spacing: 10)
        .environment(PreviewLocationManager(.authorizedWhenInUse) as LocationManager)
}

#Preview("Not Determined") {
    WalkingTimeView(station: .metroCenterUpper, spacing: 10)
        .environment(PreviewLocationManager(.notDetermined) as LocationManager)
}

#Preview("Denied") {
    WalkingTimeView(station: .metroCenterUpper, spacing: 10)
        .environment(PreviewLocationManager(.denied) as LocationManager)
}
