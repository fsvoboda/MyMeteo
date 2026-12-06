import Foundation

/// Textes et icônes affichés par le widget (en français).
public enum Presentation {
    /// Température arrondie, ex. « 4° » ou « -2° ».
    public static func temperature(_ t: Double) -> String {
        var v = Int(t.rounded())
        if v == 0 { v = 0 }
        return "\(v)°"
    }

    /// Nom de symbole SF Symbols pour un code météo WMO.
    public static func symbol(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51...57: "cloud.drizzle.fill"
        case 61, 63, 80, 81: "cloud.rain.fill"
        case 65, 82: "cloud.heavyrain.fill"
        case 66, 67: "cloud.sleet.fill"
        case 71...77, 85, 86: "cloud.snow.fill"
        case 95...99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }

    public static func description(code: Int) -> String {
        switch code {
        case 0: "Ciel dégagé"
        case 1, 2: "Peu nuageux"
        case 3: "Couvert"
        case 45, 48: "Brouillard"
        case 51...57: "Bruine"
        case 61, 63, 80, 81: "Pluie"
        case 65, 82: "Forte pluie"
        case 66, 67: "Pluie verglaçante"
        case 71...77, 85, 86: "Neige"
        case 95...99: "Orage"
        default: "Nuageux"
        }
    }

    /// Ex. « Pluie 70 % · 1,2 mm » ou « Pas de pluie ».
    public static func rain(probability: Int, amount: Double) -> String {
        if probability < 20 && amount < 0.1 { return "Pas de pluie" }
        let mm = amount < 0.1 ? "" : " · " + decimalFr(amount) + " mm"
        return "Pluie \(probability) %" + mm
    }

    static func decimalFr(_ v: Double) -> String {
        String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",")
    }
}
