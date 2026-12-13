//
//  StationView.swift
//  WMATA Station
//
//  Created by Randall Wood on 1/23/21.
//

import SwiftUI
import WMATA
import WMATAUI

struct StationView: View {

    let station: Station
    @Environment(LinesManager.self) private var linesManager
    /// One third of the footnote text style point size (29pt on tvOS at the default content size)
    @ScaledMetric(relativeTo: .footnote) private var spacing: CGFloat = 29 / 3

    var body: some View {
        GeometryReader { _ in
            VStack(alignment: .leading) {
                if let info = linesManager.stationInformations[station] {
                    let model = StationModel(info)
                    TitleView(station: station, spacing: spacing)
                        .padding()
                    HStack {
                        MetroRailPredictionsView(station: station, trains: model.metroNextTrains)
                    }
                } else {
                    Text("Error getting station information.")
                }
            }
        }
    }
}

struct TitleView: View {

    var station: Station
    var spacing: CGFloat

    var body: some View {
        HStack(spacing: spacing) {
            Text(station.name)
                .font(.metroFont(.largeTitle).weight(.medium))
                .padding(.trailing, spacing * 2)
            Dots(lines: station.allConnections(to: nil).sorted())
            Spacer()
            WalkingTimeView(station: station, spacing: spacing)
                .font(.metroFont(.body).weight(.medium))
        }
    }
}

struct MetroRailPredictionsView: View {

    var station: Station
    var trains: MetroNextTrainsModel

    var body: some View {
        HStack {
            NextTrainsView(station: station, trains: trains)
        }
    }
}

struct Dots: View {

    var lines: [Line]

    var body: some View {
        ForEach(lines, id: \.rawValue) {
            $0.dot(style: .largeTitle)
        }
    }
}

#Preview("Metro Center") {
    StationView(station: .metroCenterUpper)
        .environment(LocationManager())
        .environment(PreviewLinesManager() as LinesManager)
}

#Preview("Farragut West") {
    StationView(station: .farragutWest)
        .environment(LocationManager())
        .environment(PreviewLinesManager() as LinesManager)
}
