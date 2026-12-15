//
//  CatalogLoader.swift
//  CardPick
//
//  Reads the bundled JSON files and turns them into Swift values with Codable.
//

import Foundation

enum CatalogLoader {
    enum LoadError: LocalizedError {
        case missingFile(String)
        case invalidData(String, underlying: Error)

        var errorDescription: String? {
            switch self {
            case .missingFile(let name):
                return "The data file \(name).json is missing from the app."
            case .invalidData(let name, let underlying):
                return "The data file \(name).json could not be read: \(underlying.localizedDescription)"
            }
        }
    }

    /// Decodes JSON data into the requested type.
    static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        try JSONDecoder().decode(type, from: data)
    }

    /// Loads and decodes a JSON file bundled with the app, for example `cards.json`.
    static func loadBundled<T: Decodable>(_ type: T.Type, named name: String, in bundle: Bundle = .main) throws -> T {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw LoadError.missingFile(name)
        }
        do {
            let data = try Data(contentsOf: url)
            return try decode(type, from: data)
        } catch {
            throw LoadError.invalidData(name, underlying: error)
        }
    }
}
