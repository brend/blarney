import SwiftUI

@main
struct NESTextApp: App {
    @StateObject private var controller = ProjectController.live()

    var body: some Scene {
        WindowGroup("Blarney") {
            MainWindowView()
                .environmentObject(controller)
        }
        .commands {
            AppCommands()
        }
    }
}
