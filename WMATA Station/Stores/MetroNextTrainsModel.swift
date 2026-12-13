//
//  NextTrainsModel.swift
//  WMATA Station
//
//  Created by Randall Wood on 1/23/21.
//

import Foundation
import Observation
@preconcurrency import WMATA
import os

@Observable
class MetroNextTrainsModel {

    var trains: [Rail.NextTrains.Response.Prediction] = []
    let station: Station
    @ObservationIgnored private let interval: TimeInterval
    @ObservationIgnored private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "MetroNextTrainsModel")

    init(station: Rail.StationInformation.Response, prediction: [Rail.NextTrains.Response.Prediction]? = nil) {
        self.station = station.station
        if let nextTrains = prediction {
            interval = -1
            trains = nextTrains
        } else {
            // 10 is smallest update interval from WMATA
            interval = 10
        }
    }

    /// Poll for train predictions until the calling task is cancelled. Does nothing for preview data.
    func poll() async {
        guard interval > 0 else { return }
        logger.debug("Starting nexttrain polling for \(String(describing: self.station.allTogether))")
        while !Task.isCancelled {
            await nextTrains()
            try? await Task.sleep(for: .seconds(interval))
        }
        logger.debug("Stopped nexttrain polling for \(String(describing: self.station.allTogether))")
    }

    private func nextTrains() async {
        do {
            trains = try await Rail.NextTrains(key: ApiKeys.wmata, stations: station.allTogether).request().get().trains
            logger.debug("Received \(self.trains.count) next trains for \(String(describing: self.station))")
        } catch {
            logger.error("\(error) requesting next trains for \(String(describing: self.station))")
        }
    }
}
