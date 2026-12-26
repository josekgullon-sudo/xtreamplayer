import SwiftUI

@main
struct AppTV: App {
    @StateObject private var sesion = SesionApp()

    var body: some Scene {
        WindowGroup {
            RaizVista()
                .environmentObject(sesion)
                .preferredColorScheme(.dark)
        }
    }
}
