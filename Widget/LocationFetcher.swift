import CoreLocation
import Foundation

/// Lit la position GPS depuis l'extension (clé NSWidgetWantsLocation dans Info.plist).
@MainActor
final class LocationFetcher: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?

    var isAuthorized: Bool {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: true
        default: false
        }
    }

    /// `nil` si pas d'autorisation ou pas de position à temps.
    func currentLocation() async -> CLLocation? {
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        guard isAuthorized else { return nil }
        // Position récente déjà connue du système : on la prend (rapide, économe).
        if let known = manager.location, abs(known.timestamp.timeIntervalSinceNow) < 15 * 60 {
            return known
        }
        return await withCheckedContinuation { (c: CheckedContinuation<CLLocation?, Never>) in
            continuation = c
            manager.requestLocation()
            // Garde-fou : le système ne laisse que quelques secondes au widget.
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(8))
                self?.finish(self?.manager.location)
            }
        }
    }

    private func finish(_ location: CLLocation?) {
        guard let c = continuation else { return }  // déjà répondu : on ne reprend qu'une fois
        continuation = nil
        c.resume(returning: location)
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        Task { @MainActor in self.finish(last) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(self.manager.location) }
    }
}
