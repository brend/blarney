import SwiftUI

struct AppCommands: Commands {
    var body: some Commands {
        CommandMenu("Blarney") {
            Text("Use toolbar actions to open ROMs, projects, and exports.")
                .font(.caption)
        }
    }
}
