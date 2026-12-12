import SwiftUI

struct Controls: View {
    @EnvironmentObject var spotify: Spotify
    var scale: CGFloat = 1

    var body: some View {
        HStack(spacing: 6 * scale) {
            button("shuffle", "Lecture aléatoire", spotify.toggleShuffle, icon: 18, width: 30)
                .foregroundStyle(spotify.shuffling ? Color.green : Color.primary)
            button("backward.fill", "Précédent", spotify.previous, icon: 22, width: 38)
            button(spotify.isPlaying ? "pause.fill" : "play.fill", "Lecture / pause", spotify.playPause, icon: 30, width: 46)
            button("forward.fill", "Suivant", spotify.next, icon: 22, width: 38)
            button(repeatIcon, repeatHelp, spotify.cycleRepeat, icon: 18, width: 30)
                .foregroundStyle(spotify.repeatMode == .off ? Color.primary : Color.green)
        }
    }

    private var repeatIcon: String {
        switch spotify.repeatMode {
        case .off, .once: "repeat"
        case .forever: "repeat.1"
        }
    }

    private var repeatHelp: String {
        switch spotify.repeatMode {
        case .off: "Répéter : non"
        case .once: "Répéter une fois"
        case .forever: "Répéter indéfiniment"
        }
    }

    private func button(_ name: String, _ help: String, _ action: @escaping () -> Void, icon: CGFloat, width: CGFloat) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: icon * scale, weight: .heavy))
                .frame(width: width * scale, height: 40 * scale)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

struct ProgressLine: View {
    @EnvironmentObject var spotify: Spotify

    var body: some View {
        let duration = max(spotify.track?.duration ?? 0, 1)
        VStack(spacing: 2) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.primary.opacity(0.18))
                    Capsule().fill(.primary.opacity(0.8))
                        .frame(width: geo.size.width * min(spotify.position / duration, 1))
                }
                .frame(height: 4)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onEnded {
                    spotify.seek(to: duration * min(max($0.location.x / geo.size.width, 0), 1))
                })
            }
            .frame(height: 10)
            HStack {
                Text(time(spotify.position))
                Spacer()
                Text(time(spotify.track?.duration ?? 0))
            }
            .font(.system(size: 9).monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    private func time(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
}

struct TrackTitle: View {
    @EnvironmentObject var spotify: Spotify

    var body: some View {
        VStack(spacing: 1) {
            Text(spotify.track?.title ?? "Rien en lecture").font(.headline).lineLimit(1)
            Text(spotify.track?.artist ?? (spotify.isRunning ? "Lance un morceau" : "Spotify est fermé"))
                .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
        }
        .help(spotify.track?.album ?? "")
    }
}

struct Backdrop: View {
    @EnvironmentObject var spotify: Spotify
    @EnvironmentObject var settings: Settings

    var body: some View {
        ZStack {
            Rectangle().fill(.regularMaterial)
            if settings.blurredBackground, let cover = spotify.cover {
                Image(nsImage: cover).resizable().scaledToFill()
                    .blur(radius: 40, opaque: true)
                    .overlay(Rectangle().fill(.regularMaterial).opacity(0.75))
            }
        }
    }
}

/// Contenu de la fenêtre flottante.
struct WidgetView: View {
    @EnvironmentObject var spotify: Spotify
    @EnvironmentObject var settings: Settings

    var body: some View {
        let disc = settings.size.disc
        Group {
            if settings.discOnly {
                Turntable(size: disc)
                    .onTapGesture(count: 2) { spotify.playPause() }
                    .padding(14)
            } else {
                VStack(spacing: 10) {
                    Turntable(size: disc)
                        .onTapGesture(count: 2) { spotify.playPause() }
                    TrackTitle()
                    ProgressLine()
                    Controls(scale: settings.size == .small ? 0.72 : 1)
                }
                .padding(16)
                .frame(width: disc + 40)
                .background(Backdrop().clipped())
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
        }
        .contextMenu {
            Toggle("Disque seul", isOn: $settings.discOnly)
            Toggle("Posée sur le bureau", isOn: $settings.onDesktop)
            Toggle("Barre autour de l'encoche", isOn: $settings.notch)
            Toggle("Pochette en fond d'écran", isOn: $settings.wallpaper)
            Picker("Taille", selection: $settings.size) {
                ForEach(WidgetSize.allCases) { Text($0.rawValue).tag($0) }
            }
            Divider()
            Button("Masquer la fenêtre") { settings.showWidget = false }
            Button("Quitter Sillon") { NSApp.terminate(nil) }
        }
        .fixedSize()
    }
}
