import SwiftUI

@main
struct CienCristianosApp: App {
    @StateObject private var game = GameStore()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(game)
                .preferredColorScheme(.dark)
        }
    }
}
