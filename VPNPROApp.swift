import SwiftUI

@main
struct VPNPROApp: App {
    @StateObject private var store = ProfileStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
