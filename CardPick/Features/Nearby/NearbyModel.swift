//
//  NearbyModel.swift
//  CardPick
//
//  Gets the user's location once, asks Apple Maps what is around it, and keeps
//  track of what the Nearby screen should show. The location is never saved.
//

import CoreLocation
import MapKit
import Observation

/// A place near the user.
struct NearbyStore: Identifiable, Hashable {
    let id = UUID()
    let name: String
    /// The matching merchant from the catalog, if CardPick knows this store.
    let merchant: Merchant?
    let category: SpendCategory
    let latitude: Double
    let longitude: Double
    /// Meters from the user.
    let distance: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// The search that opens when the user taps the store.
    var query: PickQuery {
        PickQuery(merchantID: merchant?.id,
                  customName: merchant == nil ? name : nil,
                  category: category,
                  channel: .inStore)
    }
}

/// The two lists on the Nearby screen, closest stores first.
struct NearbyResults {
    var shops: [NearbyStore] = []
    var outings: [NearbyStore] = []

    var all: [NearbyStore] { shops + outings }
}

@Observable
final class NearbyModel: NSObject, CLLocationManagerDelegate {
    enum State {
        /// The user hasn't been asked for permission yet.
        case needsPermission
        case denied
        case loading
        case loaded(NearbyResults)
        case failed(String)

        /// Changes when the screen should fade to different content.
        var name: String {
            switch self {
            case .needsPermission: return "permission"
            case .denied: return "denied"
            case .loading: return "loading"
            case .loaded: return "loaded"
            case .failed: return "failed"
            }
        }
    }

    private(set) var state: State = .loading
    /// How far around the user to look, in meters (about half a mile).
    static let radius: CLLocationDistance = 800
    /// How many stores each list shows.
    static let listLimit = 15

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var merchants: [Merchant] = []
    /// True after the user tapped the button, so permission leads straight to results.
    @ObservationIgnored private var isWaitingForPermission = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Called when the screen opens and when the user refreshes.
    func start(merchants: [Merchant]) {
        self.merchants = merchants
        switch manager.authorizationStatus {
        case .notDetermined: state = .needsPermission
        case .denied, .restricted: state = .denied
        default: locate()
        }
    }

    func askForPermission() {
        isWaitingForPermission = true
        manager.requestWhenInUseAuthorization()
    }

    private func locate() {
        state = .loading
        manager.requestLocation()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard isWaitingForPermission, manager.authorizationStatus != .notDetermined else { return }
        isWaitingForPermission = false
        start(merchants: merchants)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in await search(around: location) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        state = .failed("Your location isn't available right now.")
    }

    // MARK: - Search

    @MainActor
    private func search(around location: CLLocation) async {
        // Maps returns only a couple dozen places per request. Asking for shops
        // separately keeps a street full of restaurants from hiding them.
        do {
            async let shops = stores(NearbyMatcher.shopCategories, around: location)
            async let outings = stores(NearbyMatcher.outingCategories, around: location)
            state = .loaded(NearbyResults(shops: try await shops, outings: try await outings))
        } catch {
            state = .failed("Apple Maps couldn't be reached. Check your internet connection.")
        }
    }

    @MainActor
    private func stores(_ categories: [MKPointOfInterestCategory: SpendCategory],
                        around location: CLLocation) async throws -> [NearbyStore] {
        let request = MKLocalPointsOfInterestRequest(center: location.coordinate, radius: Self.radius)
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: Array(categories.keys))
        do {
            let response = try await MKLocalSearch(request: request).start()
            return Self.stores(from: response.mapItems, categories: categories, around: location,
                               index: NearbyMatcher.Index(merchants))
        } catch let error as MKError where error.code == .placemarkNotFound {
            // Maps reports "nothing here" as an error.
            return []
        }
    }

    /// Turns map results into stores, closest first.
    private static func stores(from items: [MKMapItem],
                               categories: [MKPointOfInterestCategory: SpendCategory],
                               around location: CLLocation,
                               index: NearbyMatcher.Index) -> [NearbyStore] {
        let found = items.compactMap { item -> NearbyStore? in
            guard let name = item.name,
                  let kind = item.pointOfInterestCategory,
                  let category = categories[kind] else { return nil }
            let coordinate = item.placemark.coordinate
            let merchant = index.merchant(named: name, category: category)
            return NearbyStore(name: name,
                               merchant: merchant,
                               category: merchant?.category ?? category,
                               latitude: coordinate.latitude,
                               longitude: coordinate.longitude,
                               distance: location.distance(from: CLLocation(latitude: coordinate.latitude,
                                                                            longitude: coordinate.longitude)))
        }
        return closest(found, limit: listLimit)
    }

    /// Keeps the closest stores, but gives the ones CardPick knows a place first.
    static func closest(_ stores: [NearbyStore], limit: Int) -> [NearbyStore] {
        let sorted = stores.sorted { $0.distance < $1.distance }
        let known = sorted.filter { $0.merchant != nil }
        let others = sorted.filter { $0.merchant == nil }
        return (known + others).prefix(limit).sorted { $0.distance < $1.distance }
    }
}
