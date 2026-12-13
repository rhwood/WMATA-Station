//
//  MetroNextBusesModel.swift
//  WMATA Station
//
//  Created by Randall Wood on 1/29/21.
//

import Foundation
import Observation
@preconcurrency import WMATA
import os

@Observable
class MetroNextBusesModel {

    var stops: [Stop] = []
    var buses: [Stop: [Bus.NextBuses.Response.Prediction]] = [:]
    var allBuses: [Bus.NextBuses.Response.Prediction] = []
    var station: Rail.StationInformation.Response
    @ObservationIgnored private let interval: TimeInterval
    @ObservationIgnored private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "MetroNextBusesModel")

    init(station: Rail.StationInformation.Response, preview: [Stop: [Bus.NextBuses.Response.Prediction]]? = nil) {
        self.station = station
        if let preview {
            interval = -1
            buses = preview
        } else {
            // 10 is smallest update interval from WMATA
            interval = 10
        }
    }

    /// Poll for bus predictions until the calling task is cancelled. Does nothing for preview data.
    func poll() async {
        guard interval > 0 else { return }
        logger.debug("Starting nextbus polling for \(String(describing: self.station.station))")
        while !Task.isCancelled {
            await nextBuses()
            try? await Task.sleep(for: .seconds(interval))
        }
        logger.debug("Stopped nextbus polling for \(String(describing: self.station.station))")
    }

    private func nextBuses() async {
        if stops.isEmpty {
            await getStops()
        } else {
            for stop in stops {
                do {
                    buses[stop] = try await Bus.NextBuses(key: ApiKeys.wmata, stop: stop).request().get().predictions
                } catch {
                    logger.error("\(error) getting predictions for \(String(describing: stop))")
                }
            }
        }
    }

    private func getStops() async {
        let radius = WMATALocation(radius: 500, latitude: station.latitude, longitude: station.longitude)
        do {
            stops = try await Bus.StopsSearch(key: ApiKeys.wmata, location: radius).request().get().stops.compactMap({ $0.stop })
        } catch {
            logger.error("\(error) requesting stops within 500m of \(String(describing: self.station))")
        }
    }

    private func rePredict() {
        allBuses = []
        for stop in buses {
            allBuses.append(contentsOf: stop.value)
        }
    }
}
