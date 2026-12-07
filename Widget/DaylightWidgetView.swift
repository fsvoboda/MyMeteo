import MeteoCore
import SwiftUI
import WidgetKit

/// Lisible de loin, sans interaction. Priorité : prochain moment, lever et coucher, puis heures dorées.
struct DaylightWidgetView: View {
    let entry: DaylightEntry
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private var isFullColor: Bool { renderingMode == .fullColor }
    /// Blanc sur notre fond noir ; si le système retire le fond (CarPlay), on suit sa propre couleur de texte.
    private var textColor: Color { showsBackground ? .white : .primary }
    private var accentColor: Color { isFullColor && showsBackground ? .yellow : textColor }
    private var iconColor: Color { isFullColor ? .orange : textColor }

    var body: some View {
        Group {
            if let place = entry.place {
                let daylight = Daylight(now: entry.date, latitude: place.latitude, longitude: place.longitude)
                // Quand la place manque : une seule heure dorée, puis aucune.
                ViewThatFits(in: .vertical) {
                    content(place, daylight, goldenLines: 2)
                    content(place, daylight, goldenLines: 1)
                    content(place, daylight, goldenLines: 0)
                }
            } else {
                Text(entry.isAuthorized ? "Position indisponible" : "Ouvrez MyMétéo pour autoriser la position")
                    .font(.title3.weight(.heavy))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .foregroundStyle(textColor)
    }

    private func content(_ place: DaylightPlace, _ daylight: Daylight, goldenLines: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 2) {
                text(place.city ?? "Position actuelle", size: 14)
                if entry.isStale {
                    Spacer(minLength: 0)
                    Image(systemName: "clock.badge.exclamationmark.fill")
                        .font(.caption)
                }
            }

            countdown(daylight)

            Spacer(minLength: 2)

            if daylight.day.sunrise == nil && daylight.day.sunset == nil {
                Text("Ni lever ni coucher")
                    .font(.system(size: 15, weight: .heavy))
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            } else {
                HStack(spacing: 4) {
                    sunTime("sunrise.fill", daylight.day.sunrise, label: "Lever")
                    Spacer(minLength: 0)
                    sunTime("sunset.fill", daylight.day.sunset, label: "Coucher")
                }
            }

            ForEach(golden(daylight, count: goldenLines), id: \.start) { interval in
                text("Dorée \(Presentation.timeFr(interval.start))–\(Presentation.timeFr(interval.end))", size: 14)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func countdown(_ daylight: Daylight) -> some View {
        if let next = daylight.next, next.date > entry.date {
            text(daylight.isTomorrow ? "Demain · \(next.kind.countdownLabel.lowercased())" : next.kind.countdownLabel,
                 size: 13)
                .foregroundStyle(accentColor)
                .widgetAccentable()
            // Le décompte avance seul et s'arrête à zéro si l'entrée suivante tarde.
            Text(timerInterval: entry.date...next.date, countsDown: true)
                .font(.system(size: 30, weight: .black, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(accentColor)
                .widgetAccentable()
        } else if daylight.isTomorrow {
            text("Demain", size: 13)
        }
    }

    private func golden(_ daylight: Daylight, count: Int) -> [DateInterval] {
        switch count {
        case 2: [daylight.day.morningGolden, daylight.day.eveningGolden].compactMap { $0 }
        case 1: [daylight.upcomingGolden(after: entry.date)].compactMap { $0 }
        default: []
        }
    }

    private func sunTime(_ symbol: String, _ date: Date?, label: String) -> some View {
        let time = date.map { Presentation.timeFr($0) } ?? "—"
        return HStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(iconColor)
                .widgetAccentable()
            text(time, size: 18)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) \(time)")
    }

    private func text(_ string: String, size: CGFloat) -> some View {
        Text(string)
            .font(.system(size: size, weight: .heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.65)
    }
}
