import Foundation

/// Météo d'un lieu à un instant donné (résumé utile pour le widget).
public struct WeatherSnapshot: Codable, Equatable, Sendable {
    public var temperature: Double
    public var weatherCode: Int
    public var isDay: Bool
    /// Probabilité de pluie maximale sur les prochaines heures, en %.
    public var rainProbability: Int
    /// Cumul de pluie prévu sur les prochaines heures, en mm.
    public var rainAmount: Double

    public init(temperature: Double, weatherCode: Int, isDay: Bool, rainProbability: Int, rainAmount: Double) {
        self.temperature = temperature
        self.weatherCode = weatherCode
        self.isDay = isDay
        self.rainProbability = rainProbability
        self.rainAmount = rainAmount
    }
}

public enum OpenMeteoError: Error, Equatable {
    case invalidResponse
}

/// Open-Meteo : gratuit, sans clé. https://open-meteo.com/en/docs
public enum OpenMeteo {
    public static func url(latitude: Double, longitude: Double) -> URL {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: String(format: "%.4f", latitude)),
            .init(name: "longitude", value: String(format: "%.4f", longitude)),
            .init(name: "current", value: "temperature_2m,weather_code,is_day"),
            .init(name: "hourly", value: "precipitation_probability,precipitation"),
            .init(name: "forecast_hours", value: "4"),
            .init(name: "timezone", value: "auto"),
        ]
        return c.url!
    }

    private struct Response: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
            let is_day: Int
        }
        struct Hourly: Decodable {
            let precipitation_probability: [Int?]?
            let precipitation: [Double?]?
        }
        let current: Current
        let hourly: Hourly?
    }

    /// La première heure renvoyée est l'heure en cours (sa pluie est celle de l'heure écoulée) :
    /// on ne garde que les heures suivantes (3 au plus).
    public static func parse(_ data: Data) throws -> WeatherSnapshot {
        guard let r = try? JSONDecoder().decode(Response.self, from: data) else {
            throw OpenMeteoError.invalidResponse
        }
        func upcoming<T>(_ a: [T?]?) -> [T] { Array((a ?? []).dropFirst().prefix(3)).compactMap { $0 } }
        let probs = upcoming(r.hourly?.precipitation_probability)
        let amounts = upcoming(r.hourly?.precipitation)
        return WeatherSnapshot(
            temperature: r.current.temperature_2m,
            weatherCode: r.current.weather_code,
            isDay: r.current.is_day == 1,
            rainProbability: probs.max() ?? 0,
            rainAmount: amounts.reduce(0, +)
        )
    }

    // MARK: - Prévisions sur trois jours

    public static func dailyURL(latitude: Double, longitude: Double) -> URL {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: String(format: "%.4f", latitude)),
            .init(name: "longitude", value: String(format: "%.4f", longitude)),
            .init(name: "daily", value: "temperature_2m_max,temperature_2m_min,weather_code"),
            .init(name: "forecast_days", value: "3"),
            .init(name: "timezone", value: "auto"),
        ]
        return c.url!
    }

    /// Prévision d'un seul jour (« 2027-06-19 ») ; la réponse se lit avec `parseDaily`.
    public static func dayURL(latitude: Double, longitude: Double, day: String) -> URL {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: String(format: "%.4f", latitude)),
            .init(name: "longitude", value: String(format: "%.4f", longitude)),
            .init(name: "daily", value: "temperature_2m_max,temperature_2m_min,weather_code"),
            .init(name: "start_date", value: day),
            .init(name: "end_date", value: day),
            .init(name: "timezone", value: "auto"),
        ]
        return c.url!
    }

    private struct DailyResponse: Decodable {
        struct Daily: Decodable {
            let time: [String]
            let temperature_2m_max: [Double?]
            let temperature_2m_min: [Double?]
            let weather_code: [Int?]
        }
        let daily: Daily
    }

    /// Jusqu'à 3 jours, dans l'ordre. Un jour dont une valeur manque est ignoré.
    public static func parseDaily(_ data: Data) throws -> [DailyForecast] {
        guard let r = try? JSONDecoder().decode(DailyResponse.self, from: data) else {
            throw OpenMeteoError.invalidResponse
        }
        let d = r.daily
        let n = min(d.time.count, d.temperature_2m_max.count, d.temperature_2m_min.count, d.weather_code.count)
        let days: [DailyForecast] = (0..<n).compactMap { i in
            guard let hi = d.temperature_2m_max[i], let lo = d.temperature_2m_min[i], let code = d.weather_code[i] else { return nil }
            return DailyForecast(day: d.time[i], maximum: hi, minimum: lo, weatherCode: code)
        }
        guard !days.isEmpty else { throw OpenMeteoError.invalidResponse }
        return Array(days.prefix(3))
    }
}
