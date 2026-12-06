import SwiftUI
import WidgetKit

struct MeteoWidget: Widget {
    let kind = "MeteoCarPlayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MeteoProvider()) { entry in
            MeteoWidgetView(entry: entry)
                .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Météo CarPlay")
        .description("Météo de votre commune, de votre région et vigilance nationale.")
        // Petite taille seulement : c'est celle de CarPlay. Pas de .disfavoredLocations.
        .supportedFamilies([.systemSmall])
    }
}
