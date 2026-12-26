import SwiftUI

@main
struct AppIOS: App {
    @StateObject private var sesion = SesionApp()

    var body: some Scene {
        WindowGroup {
            RaizVista()
                .environmentObject(sesion)
                .preferredColorScheme(.dark)
        }
    }
}
