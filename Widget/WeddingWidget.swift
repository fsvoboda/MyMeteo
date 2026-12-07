import SwiftUI
import WidgetKit

struct WeddingWidget: Widget {
    let kind = "MeteoCarPlayWeddingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WeddingProvider()) { entry in
            WeddingWidgetView(entry: entry)
                .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Prochain événement PUOE")
        .description("Compte à rebours, lieu, météo et heure dorée du prochain événement « PUOE » de votre calendrier.")
        .supportedFamilies([.systemSmall])
    }
}
