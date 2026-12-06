import MeteoCore
import SwiftUI
import WidgetKit

/// Petit widget lisible de loin : texte blanc sur fond noir, gros caractères, aucune interaction.
struct MeteoWidgetView: View {
    let entry: MeteoEntry

    var body: some View {
        if let s = entry.snapshot {
            content(s)
        } else {
            Text(entry.message ?? "Météo indisponible")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func content(_ s: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            // Commune (+ pastille si les données ne sont pas fraîches)
            HStack(spacing: 4) {
                Text(s.commune)
                    .font(.headline.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if entry.isStale {
                    Image(systemName: "clock.badge.exclamationmark.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }
            }

            if let w = s.local {
                HStack(spacing: 6) {
                    Image(systemName: Presentation.symbol(code: w.weatherCode, isDay: w.isDay))
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 30))
                    Text(Presentation.temperature(w.temperature))
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                Text(Presentation.rain(probability: w.rainProbability, amount: w.rainAmount))
                    .font(.footnote.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text(entry.message ?? "Météo indisponible")
                    .font(.subheadline.weight(.bold))
            }

            Spacer(minLength: 0)
            regionLine(s)
            vigilanceLine(s.vigilance)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func regionLine(_ s: WidgetSnapshot) -> some View {
        HStack(spacing: 4) {
            if let r = s.regional {
                Image(systemName: Presentation.symbol(code: r.weather.weatherCode, isDay: r.weather.isDay))
                    .symbolRenderingMode(.multicolor)
                Text("\(r.cityName) \(Presentation.temperature(r.weather.temperature))")
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            } else {
                Text("Région : n/d")
            }
        }
        .font(.footnote.weight(.bold))
    }

    private func vigilanceLine(_ status: VigilanceStatus) -> some View {
        let style = Self.style(status)
        return Text(status.text)
            .font(.caption.weight(.heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(style.background, in: RoundedRectangle(cornerRadius: 6))
            .foregroundStyle(style.text)
    }

    /// Fonds jaune/orange/rouge avec texte au contraste fort.
    static func style(_ status: VigilanceStatus) -> (background: Color, text: Color) {
        switch status {
        case .active(let v):
            switch v.level {
            case .yellow: (.yellow, .black)
            case .orange: (.orange, .black)
            case .red: (.red, .white)
            }
        case .none: (Color(white: 0.2), .white)
        case .unknown: (Color(white: 0.2), .white)
        }
    }
}
