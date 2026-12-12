import SwiftUI

struct MenuView: View {
    @EnvironmentObject var spotify: Spotify
    @EnvironmentObject var settings: Settings

    var body: some View {
        VStack(spacing: 10) {
            if spotify.needsPermission { permission }
            TrackTitle()
            ProgressLine()
            Controls()
            Divider()
            Group {
                toggle("Fenêtre vinyle", $settings.showWidget)
                toggle("Posée sur le bureau (derrière les fenêtres)", $settings.onDesktop)
                toggle("Disque seul", $settings.discOnly)
                toggle("Fond flouté", $settings.blurredBackground)
                toggle("Barre autour de l'encoche", $settings.notch)
                toggle("Pochette en fond d'écran", $settings.wallpaper)
                toggle("Ouvrir à la connexion", Binding(
                    get: { settings.launchAtLogin }, set: { settings.launchAtLogin = $0 }))
            }
            Divider()
            picker("Taille", $settings.size)
            picker("Disque", $settings.discStyle)
            Divider()
            HStack {
                Button("Ouvrir Spotify") { spotify.open() }
                Spacer()
                Button("Quitter") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    private var permission: some View {
        VStack(spacing: 6) {
            Text("Autorise Sillon à contrôler Spotify dans Réglages › Confidentialité › Automatisation.")
                .font(.caption).multilineTextAlignment(.center)
            Button("Ouvrir les réglages") {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
            }
        }
        .foregroundStyle(.orange)
    }

    private func toggle(_ title: String, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: value) { Text(title).frame(maxWidth: .infinity, alignment: .leading) }
            .toggleStyle(.switch).controlSize(.mini)
    }

    private func picker<T: CaseIterable & Identifiable & Hashable & RawRepresentable>(
        _ title: String, _ value: Binding<T>
    ) -> some View where T.RawValue == String, T.AllCases: RandomAccessCollection {
        Picker(title, selection: value) {
            ForEach(T.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
    }
}
