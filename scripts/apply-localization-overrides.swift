#!/usr/bin/swift

import Foundation

struct OverrideFile: Decodable {
    let translations: [String: [String: String]]
}

guard CommandLine.arguments.count == 3 else {
    FileHandle.standardError.write(
        Data("Usage: apply-localization-overrides.swift <catalog.xcstrings> <overrides.json>\n".utf8)
    )
    exit(64)
}

let catalogURL = URL(filePath: CommandLine.arguments[1])
let overridesURL = URL(filePath: CommandLine.arguments[2])
let decoder = JSONDecoder()
let overrides = try decoder.decode(OverrideFile.self, from: Data(contentsOf: overridesURL))
guard var catalog = try JSONSerialization.jsonObject(
    with: Data(contentsOf: catalogURL)
) as? [String: Any],
      var strings = catalog["strings"] as? [String: Any] else {
    throw CocoaError(.fileReadCorruptFile)
}

let requiredLocales = Set(["de", "es", "fr", "it", "zh-Hans"])
for (key, translations) in overrides.translations {
    guard Set(translations.keys) == requiredLocales else {
        throw CocoaError(
            .fileWriteUnknown,
            userInfo: [NSLocalizedDescriptionKey: "\(key) must provide exactly \(requiredLocales.sorted())"]
        )
    }
    var entry = strings[key] as? [String: Any] ?? [:]
    var localizations = entry["localizations"] as? [String: Any] ?? [:]
    for (locale, value) in translations {
        localizations[locale] = [
            "stringUnit": [
                "state": "translated",
                "value": value,
            ],
        ]
    }
    entry["localizations"] = localizations
    strings[key] = entry
}

catalog["strings"] = strings
let output = try JSONSerialization.data(
    withJSONObject: catalog,
    options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
)
var terminatedOutput = output
terminatedOutput.append(0x0A)
try terminatedOutput.write(to: catalogURL, options: .atomic)
