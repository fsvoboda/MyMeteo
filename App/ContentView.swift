import CoreLocation
import SwiftUI
import WidgetKit

/// Écran minimal : sert à demander l'autorisation de position pour le widget.
struct ContentView: View {
    @State private var model = LocationPermission()

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "cloud.sun.fill")
                .font(.system(size: 64))
                .symbolRenderingMode(.multicolor)
            Text("MyMeteo")
                .font(.largeTitle.bold())
            Text("Cette app sert uniquement à autoriser la position. Le widget « MyMeteo » se charge du reste.")
                .multilineTextAlignment(.center)
            Text(model.statusText)
                .font(.headline)
            Button("Autoriser la position") { model.request() }
                .buttonStyle(.borderedProminent)
                .disabled(model.isAuthorized)
            Button("Rafraîchir le widget") { WidgetCenter.shared.reloadAllTimelines() }
                .buttonStyle(.bordered)
            if model.isDenied {
                Text("Position refusée : activez-la dans Réglages > Confidentialité > Service de localisation > MyMeteo.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
            Text("Application développée par Franck Svoboda")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 24)
        }
        .padding()
        .onAppear { WidgetCenter.shared.reloadAllTimelines() }
    }
}

@MainActor @Observable
final class LocationPermission: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var status: CLAuthorizationStatus

    override init() {
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
    }

    var isAuthorized: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }
    var isDenied: Bool { status == .denied || status == .restricted }

    var statusText: String {
        switch status {
        case .notDetermined: "Position : pas encore autorisée"
        case .authorizedWhenInUse, .authorizedAlways: "Position : autorisée"
        default: "Position : refusée"
        }
    }

    func request() { manager.requestWhenInUseAuthorization() }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let s = manager.authorizationStatus
        Task { @MainActor in
            self.status = s
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
