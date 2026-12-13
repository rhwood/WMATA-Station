//
//  CacheManager.swift
//  WMATA Station
//
//  Created by Randall Wood on 8/28/21.
//

import Foundation
import Observation
import WMATA
import os

/// Store recently viewed stations without retaining history (like a recent documents list in a word processor).
@Observable
class CacheManager {

    /// Recently viewed stations
    private(set) var recentStations: [Station] = []
    /// Maximum number of stations returned in an ordered query (other then stations on a line)
    private(set) var maxStations = 5
    /// Seconds to retain cached (to user defaults) information before forcing a requery; default is 1 day
    @ObservationIgnored private var cacheDuration = 86400
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "CacheManager")

    static let standard = CacheManager()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: "maxResults") != nil {
            setMaxStations(defaults.integer(forKey: "maxResults"), setDefaults: false)
        } else {
            setMaxStations(maxStations)
        }
        if defaults.object(forKey: "cacheDuration") != nil {
            setCacheDuration(defaults.integer(forKey: "cacheDuration"), setDefaults: false)
        } else {
            setCacheDuration(cacheDuration)
        }
        let recents = defaults.stringArray(forKey: "recentStations") ?? []
        // setMostRecentStation prepends, so replay the saved list oldest-first to preserve its order
        for id in recents.reversed() {
            if let station = Station(rawValue: id) {
                setMostRecentStation(station, setDefaults: false)
            }
        }
    }

    /// The most recently viewed station, nil if no station recently viewed
    var mostRecentStation: Station? {
        get {
            recentStations.first
        }
        set {
            if let station = newValue {
                setMostRecentStation(station)
            }
        }
    }

    /// Set the most recent station; this is a separate func because bindings are immutable?
    func setMostRecentStation(_ station: Station, setDefaults: Bool = true) {
        // copy so there is only one redraw, not (potentially) multiple
        var recents = recentStations
        // remove any matching entries in recents list
        recents.removeAll(where: { station == $0 })
        // prepend station to recents list
        recents.insert(station, at: 0)
        // truncate recents list to max items
        while recents.count > maxStations {
            recents.remove(at: maxStations)
        }
        // save recents list to UserDefaults
        if setDefaults {
            defaults.set(recents.map { $0.rawValue }, forKey: "recentStations")
        }
        // update recentStations and allow redraws
        recentStations = recents
    }

    /// Set the maximum number of stations returned in an ordered query (other than stations on a line)
    func setMaxStations(_ max: Int, setDefaults: Bool = true) {
        maxStations = max
        if setDefaults {
            defaults.set(maxStations, forKey: "maxResults")
        }
    }

    /// Set the number of seconds to retain cached data before clearing it
    func setCacheDuration(_ duration: Int, setDefaults: Bool = true) {
        cacheDuration = duration
        if setDefaults {
            defaults.set(cacheDuration, forKey: "cacheDuration")
        }
    }

    func cache<T: Encodable>(name key: String, object value: T) {
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
            defaults.set(Date(), forKey: "\(key)CacheDate")
        } catch {
            logger.error("Unable to encode \(key) to JSON due to \(error.localizedDescription)")
        }
    }

    func retrieve<T: Decodable>(name key: String) -> T? {
        if let cached = defaults.object(forKey: "\(key)CacheDate") as? Date,
           cached.addingTimeInterval(TimeInterval(cacheDuration)) > Date(),
           let data = defaults.data(forKey: key) {
            do {
                logger.debug("Decoding cached value for \(key)")
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                logger.error("Unable to decode \(key) from JSON due to \(error.localizedDescription)")
            }
        }
        return nil
    }
}
