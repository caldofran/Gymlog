import SwiftUI

@main
struct GymlogApp: App {
    var body: some Scene {
        WindowGroup {
            TodayView()
                .environment(\.locale, Locale(identifier: "es_ES"))
        }
    }
}
