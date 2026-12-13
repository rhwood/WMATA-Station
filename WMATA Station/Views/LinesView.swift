//
//  ContentView.swift
//  WMATA Station
//
//  Created by Randall Wood on 2021-01-03.
//

import SwiftUI
import CoreLocation
import WMATA
import WMATAUI

struct LinesView: View {

    @Environment(LinesManager.self) private var lines
    @Environment(LocationManager.self) private var locationStore
    @Environment(CacheManager.self) private var cacheManager
    /// One quarter of the footnote text style point size (29pt on tvOS at the default content size)
    @ScaledMetric(relativeTo: .footnote) private var spacing: CGFloat = 29 * 0.25

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(alignment: .leading) {
                    switch locationStore.authorizationStatus {
                    case .notDetermined:
                        LineView(line: nil, stations: []) {
                            nonRouteRoundel(systemName: "location")
                        } leading: {
                            Button {
                                locationStore.requestPermission()
                            } label: {
                                VStack(alignment: .leading, spacing: spacing) {
                                    Text("Find Closest Stations").font(.metroFont(.title3).weight(.medium))
                                    Text("And show walking time").font(.metroFont(.body))
                                }
                            }
                        }
                    case .authorizedWhenInUse:
                        if !locationStore.closestStations.isEmpty {
                            LineView(line: nil, stations: locationStore.closestStations) {
                                nonRouteRoundel(systemName: "location")
                            }
                        }
                    default:
                        EmptyView()
                    }
                    if cacheManager.mostRecentStation != nil {
                        LineView(line: nil, stations: cacheManager.recentStations) {
                            nonRouteRoundel(systemName: "clock")
                        }
                    }
                    ForEach(Line.allCases.sorted(), id: \.rawValue) { line in
                        LineView(line: line,
                                 stations: lines.stations[line]?.sorted(by: { $0.name < $1.name }) ?? []) {
                            line.roundel(style: .largeTitle, factor: 2.0)
                        }
                    }
                }
                .font(.metroFont(.largeTitle).weight(.medium))
            }
            .navigationDestination(for: Station.self) { station in
                StationView(station: station)
                    .onAppear {
                        cacheManager.setMostRecentStation(station)
                    }
            }
        }
    }

    @ViewBuilder
    func nonRouteRoundel(systemName: String) -> some View {
        ZStack {
            WMATAUI.dot(color: .metroStationLightBrown, style: .largeTitle, factor: 2.0)
            Image(systemName: systemName)
                .font(.metroFont(.largeTitle).bold())
        }
    }
}

struct LineView<Roundel: View, Leading: View>: View {

    var line: Line?
    var stations: [Station]
    @ViewBuilder var roundel: Roundel
    @ViewBuilder var leading: Leading

    var body: some View {
        HStack(alignment: .center) {
            roundel
            ScrollView(.horizontal, showsIndicators: true) {
                StationSigns(line: line, stations: stations) {
                    leading
                }
            }
        }
    }
}

extension LineView where Leading == EmptyView {

    init(line: Line?, stations: [Station], @ViewBuilder roundel: () -> Roundel) {
        self.init(line: line, stations: stations, roundel: roundel, leading: { EmptyView() })
    }
}

struct StationSigns<Leading: View>: View {

    var line: Line?
    var stations: [Station]
    @ViewBuilder var leading: Leading

    var body: some View {
        LazyHStack(alignment: .top) {
            leading
            ForEach(stations, id: \.rawValue) {
                StationSign(line: line, station: $0)
            }
        }
        .padding()
    }
}

struct StationSign: View {

    var line: Line?
    var station: Station
    /// One quarter of the footnote text style point size (29pt on tvOS at the default content size)
    @ScaledMetric(relativeTo: .footnote) private var spacing: CGFloat = 29 * 0.25

    var body: some View {
        NavigationLink(value: station) {
            VStack(alignment: .leading, spacing: spacing) {
                Text(station.name).font(.metroFont(.title3).weight(.medium))
                StationSignFooter(station: station, spacing: spacing)
            }
        }
    }
}

struct StationSignFooter: View {

    var station: Station
    var spacing: CGFloat

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(station.allConnections(to: nil).sorted(), id: \.rawValue) {
                $0.dot(style: .footnote)
            }
            Spacer()
            WalkingTimeView(station: station, spacing: spacing)
        }.font(.metroFont(.body))
    }
}

#Preview("Authorized") {
    LinesView()
        .environment(PreviewLinesManager() as LinesManager)
        .environment(CacheManager())
        .environment(PreviewLocationManager(.authorizedWhenInUse) as LocationManager)
}

#Preview("Not Determined") {
    LinesView()
        .environment(PreviewLinesManager() as LinesManager)
        .environment(CacheManager())
        .environment(PreviewLocationManager(.notDetermined) as LocationManager)
}

#Preview("Denied") {
    LinesView()
        .environment(PreviewLinesManager() as LinesManager)
        .environment(CacheManager())
        .environment(PreviewLocationManager(.denied) as LocationManager)
}
