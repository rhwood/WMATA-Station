//
//  NextTrains.swift
//  WMATA Station
//
//  Created by Randall Wood on 1/23/21.
//

import SwiftUI
import WMATA
import WMATAUI

struct NextTrainsView: View {

    var station: Station
    var trains: MetroNextTrainsModel
    private let style = Font.TextStyle.title3
    /// The title3 text style point size (48pt on tvOS at the default content size)
    @ScaledMetric(relativeTo: .title3) private var spacing: CGFloat = 48

    var body: some View {
        let columns = [
            GridItem(spacing: spacing),
            GridItem(spacing: spacing),
            GridItem(spacing: spacing, alignment: .leading),
            GridItem(alignment: .trailing)
        ]
        LazyVGrid(columns: columns) {
            Text("Line")
            Text("Cars")
            Text("Destination")
            Text("Minutes")
            ForEach(trains.trains) { train in
                if let line = train.line {
                    line.roundel(style: style)
                }
                Text("\(train.car?.rawValue ?? "")" )
                Text(train.destination?.name ?? train.destinationName).frame(alignment: .leading).lineLimit(1)
                Text(train.minutes.description).frame(alignment: .trailing)
            }
        }.font(.metroFont(style).weight(.bold))
        .task(id: ObjectIdentifier(trains)) {
            await trains.poll()
        }
    }
}

#Preview("Next Trains") {
    NextTrainsView(station: .metroCenterUpper,
                   trains: MetroNextTrainsModel(station: PreviewData.preview.stationInformations[.metroCenterUpper]!,
                                                prediction: PreviewData.preview.railPredictions))
}
