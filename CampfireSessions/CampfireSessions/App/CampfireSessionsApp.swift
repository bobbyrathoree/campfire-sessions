import SwiftUI

@main
struct CampfireSessionsApp: App {
    @StateObject private var viewModel = FireViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .preferredColorScheme(.dark)
        }
    }
}
