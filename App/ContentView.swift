import CoreLocation
import EventKit
import SwiftUI
import WidgetKit

/// Écran minimal : sert à demander les autorisations (position, calendrier) dont les widgets ont besoin.
struct ContentView: View {
    @State private var model = LocationPermission()
    @State private var calendar = CalendarPermission()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "cloud.sun.fill")
                .font(.system(size: 64))
                .symbolRenderingMode(.multicolor)
            Text("MyMeteo")
                .font(.largeTitle.bold())
            Text("Cette app sert à autoriser la position et le calendrier. Les widgets se chargent du reste.")
                .multilineTextAlignment(.center)
            Text(model.statusText)
                .font(.headline)
            Button("Autoriser la position") { model.request() }
                .buttonStyle(.borderedProminent)
                .disabled(model.isAuthorized)
            Text(calendar.statusText)
                .font(.headline)
            Button("Autoriser le calendrier") { Task { await calendar.request() } }
                .buttonStyle(.borderedProminent)
                .disabled(!calendar.canRequest)
            Button("Rafraîchir les widgets") { WidgetCenter.shared.reloadAllTimelines() }
                .buttonStyle(.bordered)
            if model.isDenied {
                Text("Position refusée : activez-la dans Réglages > Confidentialité > Service de localisation > MyMeteo.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
            if calendar.isDenied {
                Text("Calendrier non autorisé : choisissez « Accès complet » dans Réglages > Confidentialité et sécurité > Calendriers > MyMeteo.")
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
        .onChange(of: scenePhase) { _, phase in
            // Retour depuis Réglages : l'autorisation a pu changer.
            guard phase == .active else { return }
            calendar.refresh()
            WidgetCenter.shared.reloadAllTimelines()
        }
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

@MainActor @Observable
final class CalendarPermission {
    private(set) var status = EKEventStore.authorizationStatus(for: .event)

    var canRequest: Bool { status == .notDetermined || status == .writeOnly }
    var isDenied: Bool { status == .denied || status == .restricted }

    var statusText: String {
        switch status {
        case .notDetermined: "Calendrier : pas encore autorisé"
        case .fullAccess: "Calendrier : autorisé"
        case .writeOnly: "Calendrier : accès incomplet"
        default: "Calendrier : refusé"
        }
    }

    func refresh() { status = EKEventStore.authorizationStatus(for: .event) }

    func request() async {
        // Un refus ou une erreur se lit ensuite dans le statut.
        _ = try? await EKEventStore().requestFullAccessToEvents()
        refresh()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
