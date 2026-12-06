import Foundation
import MeteoCore

/// Garde le dernier état connu dans les préférences de l'extension (aucun App Group).
/// Les préférences sont lisibles après le premier déverrouillage du téléphone suivant son démarrage :
/// c'est suffisant, l'iPhone reste allumé pendant la conduite. Aucun autre fichier n'est écrit.
enum SnapshotStore {
    private static let key = "dernierEtat"

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    static func save(_ snapshot: WidgetSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
