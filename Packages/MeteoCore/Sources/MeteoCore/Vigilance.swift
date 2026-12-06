import Foundation

public enum VigilanceLevel: Int, Codable, Comparable, Sendable {
    case yellow = 2, orange = 3, red = 4

    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

    public var frenchName: String {
        switch self {
        case .yellow: "jaune"
        case .orange: "orange"
        case .red: "rouge"
        }
    }
}

public struct Vigilance: Codable, Equatable, Sendable {
    public var level: VigilanceLevel
    public var phenomenon: String

    public init(level: VigilanceLevel, phenomenon: String) {
        self.level = level
        self.phenomenon = phenomenon
    }

    /// Ex. « Orange · Orages ».
    public var label: String { level.frenchName.capitalized + " · " + phenomenon }
}

/// État de la vigilance nationale pour l'affichage.
public enum VigilanceStatus: Codable, Equatable, Sendable {
    case unknown
    case none
    case active(Vigilance)

    public var text: String {
        switch self {
        case .unknown: "Vigilance indisponible"
        case .none: "Pas de vigilance"
        case .active(let v): "Vigilance " + v.label
        }
    }
}

public enum MeteoalarmError: Error, Equatable {
    case invalidResponse
}

/// Flux public Meteoalarm (sans clé) :
/// https://feeds.meteoalarm.org/api/v1/warnings/feeds-france
public enum Meteoalarm {
    public static let franceURL = URL(string: "https://feeds.meteoalarm.org/api/v1/warnings/feeds-france")!

    private struct Feed: Decodable { let warnings: [Warning] }
    private struct Warning: Decodable { let alert: Alert }
    private struct Alert: Decodable {
        let status: String?
        let msgType: String?
        let info: [Info]?
    }
    private struct Info: Decodable {
        struct Param: Decodable { let valueName: String; let value: String }
        let event: String?
        let onset: String?
        let effective: String?
        let expires: String?
        let parameter: [Param]?
    }

    /// Phénomènes Meteoalarm (awareness_type), en français.
    static let phenomena: [Int: String] = [
        1: "Vent", 2: "Neige / verglas", 3: "Orages", 4: "Brouillard",
        5: "Canicule", 6: "Grand froid", 7: "Événement côtier", 8: "Feux de forêt",
        9: "Avalanches", 10: "Pluie", 11: "Inondation", 12: "Pluie-inondation",
        13: "Vagues-submersion",
    ]

    static func leadingInt(_ s: String) -> Int? {
        Int(s.split(separator: ";").first?.trimmingCharacters(in: .whitespaces) ?? "")
    }

    static func date(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: s)
    }

    /// Retourne l'alerte la plus forte du jour (en cours ou qui commence avant minuit), ou `nil`.
    public static func strongest(from data: Data, now: Date = Date(), calendar: Calendar = .current) throws -> Vigilance? {
        guard let feed = try? JSONDecoder().decode(Feed.self, from: data) else {
            throw MeteoalarmError.invalidResponse
        }
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        var best: Vigilance?
        for w in feed.warnings {
            let a = w.alert
            if let s = a.status, s != "Actual" { continue }
            if a.msgType == "Cancel" { continue }
            for info in a.info ?? [] {
                func param(_ name: String) -> String? { info.parameter?.first { $0.valueName == name }?.value }
                guard let lv = param("awareness_level").flatMap(leadingInt),
                      let level = VigilanceLevel(rawValue: lv) else { continue }
                if let exp = date(info.expires), exp <= now { continue }
                if let start = date(info.onset) ?? date(info.effective), start >= startOfTomorrow { continue }
                let phenomenon = param("awareness_type").flatMap(leadingInt).flatMap { phenomena[$0] }
                    ?? info.event ?? "Phénomène météo"
                if best == nil || level > best!.level {
                    best = Vigilance(level: level, phenomenon: phenomenon)
                }
            }
        }
        return best
    }
}
