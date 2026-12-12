import AppKit
import SwiftUI

/// Dimensions de l'encoche (ou d'une pastille si l'écran n'en a pas).
struct NotchMetrics: Equatable {
    var width: CGFloat
    var height: CGFloat

    static let wing: CGFloat = 40

    init(screen: NSScreen) {
        if screen.safeAreaInsets.top > 0,
           let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            width = screen.frame.width - left.width - right.width
            height = screen.safeAreaInsets.top
        } else {
            width = 90
            height = 24
        }
    }

    var closed: CGSize { CGSize(width: width + 2 * Self.wing, height: height) }
    var open: CGSize { CGSize(width: max(width + 2 * Self.wing, 320), height: height + 144) }
}

struct NotchView: View {
    @EnvironmentObject var spotify: Spotify
    let metrics: NotchMetrics
    let onExpand: (Bool) -> Void
    @State private var expanded = false

    var body: some View {
        let size = expanded ? metrics.open : metrics.closed
        VStack(spacing: 0) {
            HStack {
                cover.frame(width: metrics.height - 10, height: metrics.height - 10)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                Spacer()
                Bars(active: spotify.isPlaying)
            }
            .padding(.horizontal, 12)
            .frame(height: metrics.height)
            if expanded {
                VStack(spacing: 8) {
                    TrackTitle()
                    Controls()
                    ProgressLine()
                }
                .padding(.horizontal, 26)
                .padding(.bottom, 14)
                .frame(maxHeight: .infinity)
            }
        }
        .frame(width: size.width, height: size.height)
        // Aucun contour : ouverte, seul un voile aux bords fondus garde le texte lisible.
        .background {
            ZStack {
                Color.black.opacity(0.02) // le survol reste actif
                if expanded {
                    RoundedRectangle(cornerRadius: 30)
                        .fill(Color.black.opacity(0.85))
                        .padding(EdgeInsets(top: metrics.height + 4, leading: 14, bottom: 14, trailing: 14))
                        .blur(radius: 10)
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .foregroundStyle(.white)
        .onHover { inside in
            expanded = inside
            onExpand(inside)
        }
    }

    @ViewBuilder private var cover: some View {
        if let image = spotify.cover {
            Image(nsImage: image).resizable().scaledToFill()
        } else {
            Image(systemName: "music.note")
        }
    }
}

/// Petites barres animées, figées en pause.
struct Bars: View {
    let active: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: !active)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 2) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule().fill(.green)
                        .frame(width: 3, height: active ? 5 + 11 * abs(sin(t * (3 + Double(i)) + Double(i))) : 4)
                }
            }
            .frame(width: 20, height: 18)
        }
    }
}
