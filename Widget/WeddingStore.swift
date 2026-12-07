import Foundation
import MeteoCore

/// Dernier état connu du widget « Prochain mariage » (préférences de l'extension, aucun App Group).
enum WeddingStore {
    private static let key = "dernierEtatMariage"

    static func load() -> WeddingSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WeddingSnapshot.self, from: data)
    }

    /// `nil` efface ce qui était gardé (plus de mariage, ou accès au calendrier retiré).
    static func save(_ snapshot: WeddingSnapshot?) {
        guard let snapshot, let data = try? JSONEncoder().encode(snapshot) else {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        UserDefaults.standard.set(data, forKey: key)
    }
}
