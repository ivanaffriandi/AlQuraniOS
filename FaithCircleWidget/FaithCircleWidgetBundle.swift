import SwiftUI
import WidgetKit

// MARK: - Standalone Extension Entry Point
// Note: By default, `FaithCircleWidget` is bundled directly inside `AlQuranWidgetBundle` (`AlQuranWidgets` target)
// so free Apple ID sideloading stays within the 2-App-ID provisioning limit while providing all Home Screen widgets.
// If you create a separate standalone `FaithCircleWidgetExtension` target in Xcode, define the active compilation
// condition `FAITH_CIRCLE_STANDALONE_WIDGET_EXTENSION` on that target to enable `@main` below.

#if FAITH_CIRCLE_STANDALONE_WIDGET_EXTENSION
@main
struct FaithCircleStandaloneWidgetBundle: WidgetBundle {
    var body: some Widget {
        FaithCircleWidget()
    }
}
#endif
