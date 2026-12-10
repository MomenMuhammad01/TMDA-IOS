import SwiftUI

@main
struct TMDAApp: App {
    @State private var services = AppServices.make()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(services)
        }
    }
}
