import SwiftUI
import WidgetKit

struct DaylightWidget: Widget {
    let kind = "MeteoCarPlayDaylightWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DaylightProvider()) { entry in
            DaylightWidgetView(entry: entry)
                .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Lumière du jour")
        .description("Lever, coucher et heures dorées là où vous êtes, avec le temps restant avant le prochain moment.")
        .supportedFamilies([.systemSmall])
    }
}
