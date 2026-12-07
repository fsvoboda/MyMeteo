import MeteoCore
import SwiftUI
import WidgetKit

/// Lisible de loin, sans interaction. Priorité : J-x, titre, date et ville, puis météo et heure dorée.
struct WeddingWidgetView: View {
    let entry: WeddingEntry
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private var isFullColor: Bool { renderingMode == .fullColor }
    /// Blanc sur notre fond noir ; si le système retire le fond (CarPlay), on suit sa propre couleur de texte.
    private var textColor: Color { showsBackground ? .white : .primary }
    private var accentColor: Color { isFullColor && showsBackground ? .yellow : textColor }

    var body: some View {
        Group {
            switch entry.state {
            case .wedding(let wedding, let isStale):
                // Quand la place manque, les informations les moins prioritaires disparaissent d'abord.
                ViewThatFits(in: .vertical) {
                    content(wedding, isStale: isStale, details: 3)
                    content(wedding, isStale: isStale, details: 2)
                    content(wedding, isStale: isStale, details: 1)
                    content(wedding, isStale: isStale, details: 0)
                }
            case .noEvent:
                message("Aucun mariage à venir")
            case .denied:
                message("Ouvrez MyMétéo pour autoriser le calendrier")
            case .unavailable:
                message("Calendrier indisponible")
            }
        }
        .foregroundStyle(textColor)
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(.title3.weight(.heavy))
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// `details` : 0 = J-x et titre ; 1 = avec la date ; 2 = avec la ville ; 3 = avec météo et heure dorée.
    /// La météo partage la ligne de la ville, l'heure dorée a la sienne.
    private func content(_ wedding: WeddingSnapshot, isStale: Bool, details: Int) -> some View {
        let days = wedding.daysUntil(from: entry.date)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 2) {
                // « Aujourd'hui » est long : taille réduite pour rester entier.
                Text(Wedding.countdown(days: days))
                    .font(.system(size: days == 0 ? 28 : 38, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(accentColor)
                    .widgetAccentable()
                if isStale {
                    Spacer(minLength: 0)
                    Image(systemName: "clock.badge.exclamationmark.fill")
                        .font(.caption)
                }
            }

            Text(wedding.title)
                .font(.system(size: 17, weight: .heavy))
                .lineLimit(details == 3 ? 1 : 2)
                .minimumScaleFactor(0.7)

            if details >= 1 {
                line(dateText(wedding))
            }
            if details >= 2 {
                placeLine(wedding, withWeather: details == 3)
            }
            if details == 3 {
                Spacer(minLength: 0)
                goldenLine(wedding)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(maxHeight: details == 3 ? .infinity : nil, alignment: .topLeading)
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private func dateText(_ wedding: WeddingSnapshot) -> String {
        let date = Presentation.weddingDateFr(wedding.day(on: entry.date), now: entry.date)
        guard let time = wedding.displayTime(on: entry.date) else { return date }
        return "\(date) · \(time)"
    }

    @ViewBuilder
    private func placeLine(_ wedding: WeddingSnapshot, withWeather: Bool) -> some View {
        let isoDay = Presentation.isoDay(wedding.day(on: entry.date))
        let forecast = wedding.forecast.flatMap { withWeather && $0.day == isoDay ? $0 : nil }
        if wedding.city != nil || forecast != nil {
            HStack(spacing: 4) {
                if let city = wedding.city {
                    line(city)
                }
                Spacer(minLength: 0)
                if let forecast {
                    HStack(spacing: 2) {
                        Image(systemName: Presentation.symbol(code: forecast.weatherCode, isDay: true))
                            .symbolRenderingMode(isFullColor ? .multicolor : .monochrome)
                        Text(Presentation.temperature(forecast.maximum))
                    }
                    .font(.system(size: 14, weight: .heavy))
                    .fixedSize()
                }
            }
        }
    }

    /// Heure dorée du soir sur place, le jour J (seulement si le lieu est connu).
    @ViewBuilder
    private func goldenLine(_ wedding: WeddingSnapshot) -> some View {
        if let latitude = wedding.latitude, let longitude = wedding.longitude,
           let golden = Sun.eveningGoldenHour(on: wedding.day(on: entry.date), latitude: latitude, longitude: longitude) {
            HStack(spacing: 4) {
                Image(systemName: "sunset.fill")
                    .foregroundStyle(isFullColor ? .orange : textColor)
                line("\(Presentation.timeFr(golden.start))–\(Presentation.timeFr(golden.end))")
            }
            .font(.system(size: 13, weight: .bold))
        }
    }
}
