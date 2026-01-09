import SwiftUI

@main
struct PlexMountKeeperInstallerApp: App {
    var body: some Scene {
        WindowGroup {
            WizardContainerView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            // Remove unwanted menu items
            CommandGroup(replacing: .newItem) {}
        }
    }
}
