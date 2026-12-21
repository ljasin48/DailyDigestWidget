import CoreLocation
import Foundation

struct DigestPlace: Codable, Hashable {
    var latitude: Double
    var longitude: Double
    var name: String
    var timeZoneIdentifier: String
}

enum DigestLocationStore {
    static let cacheKey = "digest.place"

    static func save(_ place: DigestPlace) {
        if let data = try? JSONEncoder().encode(place) {
            DigestStore.defaults.set(data, forKey: cacheKey)
        }
    }

    static func load() -> DigestPlace? {
        guard let data = DigestStore.defaults.data(forKey: cacheKey) else { return nil }
        return try? JSONDecoder().decode(DigestPlace.self, from: data)
    }
}

@MainActor
final class DigestLocationProvider: NSObject, CLLocationManagerDelegate {
    static let shared = DigestLocationProvider()

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestPermission() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    func currentPlace() async -> DigestPlace? {
        requestPermission()
        let status = manager.authorizationStatus
        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            return DigestLocationStore.load()
        }

        guard let location = await requestLocation() else {
            return DigestLocationStore.load()
        }

        let place = await resolve(location)
        DigestLocationStore.save(place)
        return place
    }

    private func requestLocation() async -> CLLocation? {
        if let cached = manager.location, abs(cached.timestamp.timeIntervalSinceNow) < 15 * 60 {
            return cached
        }

        return await withCheckedContinuation { continuation in
            self.continuation?.resume(returning: manager.location)
            self.continuation = continuation
            manager.requestLocation()

            Task { @MainActor in
                try? await Task.sleep(for: .seconds(8))
                guard self.continuation != nil else { return }
                self.continuation?.resume(returning: self.manager.location)
                self.continuation = nil
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            self.continuation?.resume(returning: locations.last)
            self.continuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.continuation?.resume(returning: manager.location)
            self.continuation = nil
        }
    }

    private func resolve(_ location: CLLocation) async -> DigestPlace {
        let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first
        let name = placemark?.locality
            ?? placemark?.subLocality
            ?? placemark?.administrativeArea
            ?? "Current Location"
        return DigestPlace(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            name: name,
            timeZoneIdentifier: placemark?.timeZone?.identifier ?? TimeZone.current.identifier
        )
    }
}
