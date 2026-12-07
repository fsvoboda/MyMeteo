import SwiftUI
import WidgetKit

@main
struct MeteoWidgetBundle: WidgetBundle {
    var body: some Widget {
        MeteoWidget()
        ThemeWidget()
        WeddingWidget()
        DaylightWidget()
    }
}
