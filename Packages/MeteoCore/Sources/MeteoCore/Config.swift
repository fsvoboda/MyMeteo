import Foundation

/// Réglages facultatifs.
public enum MeteoConfig {
    /// Clé API Météo-France (portail-api.meteofrance.fr), VIDE par défaut.
    /// Réservée : la vigilance utilise aujourd'hui le flux Meteoalarm, qui n'exige aucune clé.
    /// Renseigner cette clé ne change rien tant qu'aucune source Météo-France n'est branchée.
    public static let meteoFranceAPIKey = ""

    /// Délai entre deux rafraîchissements demandés au système (il reste libre de décaler).
    public static let refreshInterval: TimeInterval = 20 * 60
}
