import SwiftUI
import AppKit

@main
struct XLIFFEditorApp: App {
    init() {
        // Promote process to regular application to ensure dock icon and menu bar
        // work perfectly even when run directly from a terminal binary (via swift run).
        NSApplication.shared.setActivationPolicy(.regular)
    }
    
    var body: some Scene {
        WindowGroup {
            AppView()
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.hiddenTitleBar)
    }
}
