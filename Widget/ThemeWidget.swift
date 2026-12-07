import SwiftUI
import WidgetKit

struct ThemeWidget: Widget {
    let kind = "MeteoCarPlayThemeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ThemeProvider()) { entry in
            ThemeWidgetView(entry: entry)
                .containerBackground(for: .widget) { Color.black }
        }
        .configurationDisplayName("MyMéteo Thème")
        .description("Heure, date et prévisions sur trois jours, sur un fond illustré. Pensé pour CarPlay.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
