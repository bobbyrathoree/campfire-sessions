import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: FireViewModel

    var body: some View {
        Group {
            if viewModel.isInFire {
                FireView()
            } else {
                HomeView()
            }
        }
        .animation(CampfireTheme.Animation.standard, value: viewModel.isInFire)
    }
}

#Preview {
    ContentView()
        .environmentObject(FireViewModel())
}
