import SwiftUI

@main
struct QuestPinApp: App {
    @State private var store = MissionStore()
    @State private var location = LocationManager()

    var body: some Scene {
        WindowGroup {
            MapScreen()
                .environment(store)
                .environment(location)
        }
    }
}
