import SwiftUI

@main
struct GunoiApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeScreen()
                .environment(model)
                .environment(\.texts, model.texts)
                .environment(\.locale, model.texts.locale)
                .tint(Palette.accent)
                .task(id: scenePhase) {
                    if scenePhase == .active { await model.runWhileActive() }
                }
                .onChange(of: scenePhase) {
                    if scenePhase == .background { AppModel.scheduleBackgroundRefresh() }
                }
        }
        .backgroundTask(.appRefresh(AppModel.refreshTask)) {
            await model.refreshInBackground()
        }
    }
}
