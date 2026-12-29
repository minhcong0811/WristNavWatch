import Foundation
import MapKit

/// Place search backed by Photon (Komoot) with location rounded to ~1 km for privacy,
/// Google Maps coordinate/link parsing, and Apple `MKLocalSearch` fallback.
enum PlaceSearchService {
    private struct PhotonResponse: Decodable {
        let features: [PhotonFeature]
    }

    private struct PhotonFeature: Decodable {
        let geometry: PhotonGeometry
        let properties: PhotonProperties
    }

    private struct PhotonGeometry: Decodable {
        let coordinates: [Double] // [lon, lat]
    }

    private struct PhotonProperties: Decodable {
        let name: String?
        let street: String?
        let housenumber: String?
        let district: String?
        let city: String?
        let state: String?
        let country: String?
    }

    static func search(
        query: String,
        near userLocation: CoordinatePoint?,
        language: AppLanguage
    ) async -> [SavedPlace] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        // 1. Direct coordinate or Google Maps URL parsing
        if let coord = GoogleMapsLinkParser.parse(trimmed) {
            let label = String(format: "%.5f, %.5f", coord.lat, coord.lon)
            return [
                SavedPlace(
                    id: "gmaps-\(label)",
                    name: L10n.t("coords_parsed", lang: language),
                    subtitle: label,
                    coordinate: coord
                )
            ]
        }

        // 2. Photon (Komoot) search — intentionally omit `lang` so Vietnamese OSM names return naturally
        //    (Photon returns HTTP 400 for unsupported `lang` values such as `vi`).
        if let photonResults = try? await searchPhoton(query: trimmed, near: userLocation), !photonResults.isEmpty {
            return photonResults
        }

        // 3. Fallback to Apple MKLocalSearch (available on iOS; unavailable on watchOS)
        #if !os(watchOS)
        return (try? await searchMapKit(query: trimmed, near: userLocation)) ?? []
        #else
        return []
        #endif
    }

    private static func searchPhoton(query: String, near userLocation: CoordinatePoint?) async throws -> [SavedPlace] {
        var components = URLComponents(string: "https://photon.komoot.io/api/")
        var items = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: "6")
        ]
        // Round coordinates to 2 decimals (~1 km) to match WristNav's privacy guarantee
        if let loc = userLocation {
            items.append(URLQueryItem(name: "lat", value: String(format: "%.2f", loc.lat)))
            items.append(URLQueryItem(name: "lon", value: String(format: "%.2f", loc.lon)))
        }
        components?.queryItems = items

        guard let url = components?.url else { return [] }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue("WristNavWatch/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            return []
        }

        let decoded = try JSONDecoder().decode(PhotonResponse.self, from: data)
        return decoded.features.compactMap { feature in
            guard feature.geometry.coordinates.count >= 2 else { return nil }
            let lon = feature.geometry.coordinates[0]
            let lat = feature.geometry.coordinates[1]
            let props = feature.properties
            let streetLine = [props.housenumber, props.street].compactMap { $0 }.joined(separator: " ")
            let title = props.name ?? (!streetLine.isEmpty ? streetLine : (props.city ?? "Location"))
            let subtitleParts = [
                streetLine != title ? streetLine : nil,
                props.district,
                props.city,
                props.state,
                props.country
            ].compactMap { $0?.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            let subtitle = subtitleParts.joined(separator: ", ")

            return SavedPlace(
                id: String(format: "%.5f_%.5f_%@", lat, lon, title),
                name: title,
                subtitle: subtitle,
                coordinate: CoordinatePoint(lat: lat, lon: lon)
            )
        }
    }

    #if !os(watchOS)
    private static func searchMapKit(query: String, near userLocation: CoordinatePoint?) async throws -> [SavedPlace] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        if let loc = userLocation {
            request.region = MKCoordinateRegion(
                center: loc.clCoordinate,
                latitudinalMeters: 25_000,
                longitudinalMeters: 25_000
            )
        }
        let search = MKLocalSearch(request: request)
        let response = try await search.start()
        return response.mapItems.prefix(6).map { item in
            let coord = CoordinatePoint(item.placemark.coordinate)
            let name = item.name ?? item.placemark.title ?? query
            let subtitle = item.placemark.title ?? ""
            return SavedPlace(
                id: String(format: "mk_%.5f_%.5f_%@", coord.lat, coord.lon, name),
                name: name,
                subtitle: subtitle,
                coordinate: coord
            )
        }
    }
    #endif
}
