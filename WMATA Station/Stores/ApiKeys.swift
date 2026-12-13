//
//  ApiKeys.swift
//  WMATA Station
//
//  Created by Randall Wood on 2021-01-13.
//

import Foundation

public struct ApiKeys {

    /// WMATA API key
    ///
    /// Read from the `WMATAApiKey` Info.plist entry, which is populated at build time
    /// from the `WMATA_API_KEY` build setting defined in the untracked `Secrets.xcconfig`
    /// file. Copy `Secrets.xcconfig.example` to `Secrets.xcconfig` and set your own key.
    static let wmata: String = {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "WMATAApiKey") as? String,
              !key.isEmpty else {
            assertionFailure("WMATA API key missing. Copy Secrets.xcconfig.example to Secrets.xcconfig and set WMATA_API_KEY.")
            return ""
        }
        return key
    }()
}
