import MeteoCore
import SwiftUI
import UIKit
import WidgetKit

/// Réglages visuels du widget « MyMéteo Thème » : tout se change ici.
enum ThemeStyle {
    /// Couleur de l'heure : rouge profond.
    static let timeColor = Color(red: 0.62, green: 0.05, blue: 0.08)
    /// Nom de l'image de fond dans Widget/Themes.xcassets.
    static let backgroundName = "ThemeFond1"
}

/// Image illustrée plein cadre ; dégradé de repli si l'image n'a pas (encore) été fournie.
/// Dessinée en couche de premier plan en couleurs réelles : CarPlay et l'écran d'accueil teinté
/// retirent ou remplacent le fond du conteneur, et teintent les images sauf `.fullColor`.
struct ThemeBackground: View {
    var body: some View {
        GeometryReader { geo in
            Group {
                if UIImage(named: ThemeStyle.backgroundName) != nil {
                    Image(ThemeStyle.backgroundName)
                        .resizable()
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill()
                } else {
                    LinearGradient(colors: [Color(red: 0.05, green: 0.09, blue: 0.24), Color(red: 0.62, green: 0.80, blue: 0.93)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
    }
}

struct ThemeWidgetView: View {
    let entry: ThemeEntry
    @Environment(\.widgetRenderingMode) private var renderingMode
    private let fr = Locale(identifier: "fr_FR")

    private var isFullColor: Bool { renderingMode == .fullColor }

    var body: some View {
        ZStack {
            ThemeBackground()
            content
        }
        .environment(\.locale, fr)
    }

    private var content: some View {
        VStack(spacing: 0) {
            // Compteur natif depuis minuit : il donne l'heure et avance seul (secondes comprises).
            // En mode teinté (CarPlay, accueil teinté), rouge sur blanc n'est plus fiable : blanc sur bandeau sombre.
            Text(Calendar.current.startOfDay(for: entry.date), style: .timer)
                .multilineTextAlignment(.center)
                .font(.system(size: 44, weight: .black, design: .serif))
                .monospacedDigit()
                .foregroundStyle(isFullColor ? ThemeStyle.timeColor : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
                .background(isFullColor ? Color.white.opacity(0.82) : Color.black.opacity(0.6))

            Text(Presentation.dateFr(entry.date))
                .font(.system(size: 17, weight: .heavy, design: .serif))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 3)
                .background(.black.opacity(0.6))

            forecastRows
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black.opacity(0.45))
        }
    }

    @ViewBuilder
    private var forecastRows: some View {
        let days = entry.snapshot?.upcoming(on: entry.date) ?? []
        if days.isEmpty {
            Text("Prévisions indisponibles")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
        } else {
            VStack(spacing: 1) {
                ForEach(days, id: \.day) { d in
                    HStack(spacing: 4) {
                        Text(Presentation.shortDayFr(isoDay: d.day))
                            .frame(width: 36, alignment: .leading)
                        Image(systemName: Presentation.symbol(code: d.weatherCode, isDay: true))
                            .symbolRenderingMode(.multicolor)
                            .frame(width: 20)
                        Spacer(minLength: 0)
                        Text(Presentation.temperature(d.maximum))
                        Text(Presentation.temperature(d.minimum))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(minWidth: 30, alignment: .trailing)
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
            }
        }
    }
}
