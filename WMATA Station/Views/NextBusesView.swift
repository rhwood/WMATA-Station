//
//  NextTrains.swift
//  WMATA Station
//
//  Created by Randall Wood on 1/23/21.
//

import SwiftUI
import WMATA
import WMATAUI

struct NextBusesView: View {

    var station: Station
    var buses: MetroNextBusesModel
    /// The headline text style point size (38pt on tvOS at the default content size)
    @ScaledMetric(relativeTo: .headline) private var spacing: CGFloat = 38

    var body: some View {
        let columns = [
            GridItem(spacing: spacing),
            GridItem(spacing: spacing, alignment: .leading),
            GridItem(alignment: .trailing)
        ]
        LazyVGrid(columns: columns) {
            Text("Route")
            Text("Destination")
            Text("Minutes")
            ForEach(buses.allBuses) { bus in
                Text(bus.route.description)
                    .font(.metroFont(.subheadline).bold())
                Text(bus.directionText).frame(alignment: .leading)
                Text(bus.minutes.description).frame(alignment: .trailing)
            }
        }.font(.metroFont(.headline).bold())
        .task(id: ObjectIdentifier(buses)) {
            await buses.poll()
        }
    }
}

#Preview {
    NextBusesView(station: .metroCenterUpper,
                  buses: MetroNextBusesModel(station: PreviewData.preview.stationInformations[.metroCenterUpper]!,
                                             preview: nil))
}
