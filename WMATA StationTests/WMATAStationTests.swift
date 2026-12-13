//
//  WMATA_StationTests.swift
//  WMATA StationTests
//
//  Created by Randall Wood on 2021-01-03.
//

import Foundation
import Testing
import WMATA
@testable import WMATA_Station

/// Create an isolated `UserDefaults` suite so tests never touch the app's real defaults.
private func makeDefaults() -> UserDefaults {
    let name = "WMATAStationTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@MainActor
@Suite("CacheManager")
struct CacheManagerTests {

    @Test func defaultsAreWrittenOnFirstLaunch() {
        let defaults = makeDefaults()
        let cache = CacheManager(defaults: defaults)
        #expect(cache.maxStations == 5)
        #expect(cache.recentStations.isEmpty)
        #expect(cache.mostRecentStation == nil)
        #expect(defaults.integer(forKey: "maxResults") == 5)
        #expect(defaults.integer(forKey: "cacheDuration") == 86400)
    }

    @Test func existingSettingsAreRead() {
        let defaults = makeDefaults()
        defaults.set(2, forKey: "maxResults")
        let cache = CacheManager(defaults: defaults)
        #expect(cache.maxStations == 2)
    }

    @Test func mostRecentStationIsPrependedAndDeduplicated() {
        let cache = CacheManager(defaults: makeDefaults())
        cache.setMostRecentStation(.metroCenterUpper)
        cache.setMostRecentStation(.farragutWest)
        cache.setMostRecentStation(.metroCenterUpper)
        #expect(cache.recentStations == [.metroCenterUpper, .farragutWest])
        #expect(cache.mostRecentStation == .metroCenterUpper)
    }

    @Test func recentStationsAreTruncatedToMaxStations() {
        let cache = CacheManager(defaults: makeDefaults())
        cache.setMaxStations(2)
        cache.setMostRecentStation(.metroCenterUpper)
        cache.setMostRecentStation(.farragutWest)
        cache.setMostRecentStation(.judiciarySquare)
        #expect(cache.recentStations == [.judiciarySquare, .farragutWest])
    }

    @Test func recentStationsPersistAcrossInstances() {
        let defaults = makeDefaults()
        let first = CacheManager(defaults: defaults)
        first.setMostRecentStation(.metroCenterUpper)
        first.setMostRecentStation(.farragutWest)
        let second = CacheManager(defaults: defaults)
        #expect(second.recentStations == [.farragutWest, .metroCenterUpper])
        #expect(second.recentStations == first.recentStations)
    }

    @Test func recentStationsOrderSurvivesRepeatedLaunches() {
        let defaults = makeDefaults()
        let first = CacheManager(defaults: defaults)
        first.setMostRecentStation(.judiciarySquare)
        first.setMostRecentStation(.metroCenterUpper)
        first.setMostRecentStation(.farragutWest)
        // Each launch writes nothing back, so relaunching repeatedly must not reorder the list
        _ = CacheManager(defaults: defaults)
        let third = CacheManager(defaults: defaults)
        #expect(third.recentStations == [.farragutWest, .metroCenterUpper, .judiciarySquare])
        // Visiting a station after relaunch persists the corrected order
        third.setMostRecentStation(.judiciarySquare)
        #expect(CacheManager(defaults: defaults).recentStations == [.judiciarySquare, .farragutWest, .metroCenterUpper])
    }

    @Test func invalidPersistedStationsAreSkipped() {
        let defaults = makeDefaults()
        defaults.set(["not-a-station", Station.farragutWest.rawValue], forKey: "recentStations")
        let cache = CacheManager(defaults: defaults)
        #expect(cache.recentStations == [.farragutWest])
    }

    @Test func settersOnlyPersistWhenRequested() {
        let defaults = makeDefaults()
        let cache = CacheManager(defaults: defaults)
        cache.setMaxStations(3, setDefaults: false)
        cache.setCacheDuration(10, setDefaults: false)
        cache.setMostRecentStation(.farragutWest, setDefaults: false)
        #expect(cache.maxStations == 3)
        #expect(defaults.integer(forKey: "maxResults") == 5)
        #expect(defaults.integer(forKey: "cacheDuration") == 86400)
        #expect(defaults.stringArray(forKey: "recentStations") == nil)
    }

    @Test func cachedValuesRoundTrip() {
        let cache = CacheManager(defaults: makeDefaults())
        cache.cache(name: "numbers", object: [1, 2, 3])
        let numbers: [Int]? = cache.retrieve(name: "numbers")
        #expect(numbers == [1, 2, 3])
    }

    @Test func expiredCachedValuesAreNotReturned() {
        let cache = CacheManager(defaults: makeDefaults())
        cache.setCacheDuration(0)
        cache.cache(name: "numbers", object: [1, 2, 3])
        let numbers: [Int]? = cache.retrieve(name: "numbers")
        #expect(numbers == nil)
    }

    @Test func mismatchedCachedTypesAreNotReturned() {
        let cache = CacheManager(defaults: makeDefaults())
        cache.cache(name: "numbers", object: [1, 2, 3])
        let strings: [String]? = cache.retrieve(name: "numbers")
        #expect(strings == nil)
    }

    @Test func missingCachedValuesAreNotReturned() {
        let cache = CacheManager(defaults: makeDefaults())
        let numbers: [Int]? = cache.retrieve(name: "missing")
        #expect(numbers == nil)
    }
}

// `Minutes` is a value-only enum, but WMATA.swift predates Swift 6 and does not declare
// `Sendable`, which Swift Testing requires for test arguments.
extension Rail.NextTrains.Response.Prediction.Minutes: @retroactive @unchecked Sendable {}

@MainActor
@Suite("Prediction formatting")
struct PredictionFormattingTests {

    @Test(arguments: [
        (Rail.NextTrains.Response.Prediction.Minutes.arriving, "ARR"),
        (.boarding, "BRD"),
        (.delayed, "DLY"),
        (.unknown, "---"),
        (.minutes(5), "5")
    ])
    func minutesDescription(minutes: Rail.NextTrains.Response.Prediction.Minutes, expected: String) {
        #expect(minutes.description == expected)
    }

    @Test func trainPredictionIDsAreStableAndDistinct() {
        let predictions = PreviewData.preview.railPredictions
        #expect(predictions.map(\.id) == PreviewData.preview.railPredictions.map(\.id))
        #expect(Set(predictions.map(\.id)).count == predictions.count)
        // id is location + line + group + destination name + minutes
        let expected = Station.metroCenterUpper.rawValue + Line.silver.rawValue + "2" + Station.wiehle.name + "BRD"
        #expect(predictions[0].id == expected)
    }
}
