import SwiftUI

@main
struct QuestPinApp: App {
    @State private var store = MissionStore(fileURL: DemoMode.isOn ? nil : MissionStore.defaultFileURL())
    @State private var location = LocationManager()

    var body: some Scene {
        WindowGroup {
            MapScreen()
                .environment(store)
                .environment(location)
        }
    }
}
