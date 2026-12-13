//
//  DataCache.swift
//  WMATA Station
//
//  Created by Randall Wood on 2021-01-10.
//

import Foundation
import Observation
@preconcurrency import WMATA
import WMATAUI
import os

@Observable
class LinesManager {

    var stations: [Line: [Station]] = [:]
    var stationInformations: [Station: Rail.StationInformation.Response] = [:]
    var walkingTimes: [Station: Float] = [:]
    /// seconds to wait on failure before trying again
    @ObservationIgnored private var waitTime = 1
    @ObservationIgnored private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "LinesStore")
    static let standard = LinesManager()

    init() {
        for line in Line.allCases {
            stations[line] = []
        }
        getStations()
    }

    func getStations() {
        if let informations: [Rail.StationInformation.Response] = CacheManager.standard.retrieve(name: "stationInformations") {
            getStations(informations)
        } else {
            Task {
                await requestStations()
            }
        }
    }

    /// Request stations from WMATA, retrying with an exponential backoff until successful.
    private func requestStations() async {
        while !Task.isCancelled {
            switch await Rail.Stations(key: ApiKeys.wmata, line: nil).request() {
            case .success(let values):
                waitTime = 1
                getStations(values.stations)
                CacheManager.standard.cache(name: "stationInformations", object: values.stations)
                return
            case .failure(let error):
                logger.error("\(error) requesting stations")
                waitTime *= 2
                try? await Task.sleep(for: .seconds(waitTime))
            }
        }
    }

    func getStations(_ values: [Rail.StationInformation.Response]) {
        for information in values {
            for line in information.station.lines {
                stations[line]?.append(information.station)
            }
            stationInformations[information.station] = information
        }
    }
}
