import AppKit
import SwiftUI

/// Le disque, immobile. La rotation est faite par `SpinningImage`.
struct DiscArt: View {
    let cover: NSImage?
    let style: DiscStyle
    let tint: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            if style == .picture, let cover {
                Image(nsImage: cover).resizable().scaledToFill()
                    .frame(width: size, height: size).clipShape(Circle())
            } else {
                Circle().fill(Color(white: 0.07))
            }
            // sillons
            ForEach(0..<14, id: \.self) { i in
                Circle()
                    .stroke(Color.white.opacity(i % 3 == 0 ? 0.14 : 0.06), lineWidth: 0.7)
                    .padding(size * (0.02 + CGFloat(i) * 0.019))
            }
            if style != .picture {
                label.frame(width: size * 0.44, height: size * 0.44).clipShape(Circle())
            }
            Circle().fill(Color(white: 0.85)).frame(width: size * 0.04, height: size * 0.04)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder private var label: some View {
        if let cover {
            Image(nsImage: cover).resizable().scaledToFill()
        } else {
            ZStack {
                Circle().fill(tint)
                Image(systemName: "music.note").font(.system(size: size * 0.14)).foregroundStyle(.white)
            }
        }
    }
}

/// Fait tourner une image avec Core Animation (quasiment aucun coût processeur).
struct SpinningImage: NSViewRepresentable {
    let image: NSImage
    let spinning: Bool

    func makeNSView(context: Context) -> SpinView { SpinView() }

    func updateNSView(_ view: SpinView, context: Context) {
        view.image = image
        view.spinning = spinning
    }

    final class SpinView: NSView {
        private let disc = CALayer()

        var image: NSImage? { didSet { if image !== oldValue { disc.contents = image } } }
        var spinning = false { didSet { if spinning != oldValue { apply() } } }

        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true
            layer?.addSublayer(disc)
            disc.contentsGravity = .resizeAspect
            disc.speed = 0
        }

        required init?(coder: NSCoder) { fatalError() }

        override var mouseDownCanMoveWindow: Bool { true }

        override func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            disc.bounds = bounds
            disc.position = CGPoint(x: bounds.midX, y: bounds.midY)
            disc.contentsScale = window?.backingScaleFactor ?? 2
            CATransaction.commit()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil, disc.animation(forKey: "spin") == nil else { return }
            let spin = CABasicAnimation(keyPath: "transform.rotation.z")
            spin.fromValue = 0
            spin.toValue = -2 * Double.pi
            spin.duration = 1.8 // 33 tours par minute
            spin.repeatCount = .infinity
            spin.isRemovedOnCompletion = false
            disc.add(spin, forKey: "spin")
        }

        private func apply() {
            if spinning {
                let paused = disc.timeOffset
                disc.speed = 1
                disc.timeOffset = 0
                disc.beginTime = 0
                disc.beginTime = disc.convertTime(CACurrentMediaTime(), from: nil) - paused
            } else {
                let now = disc.convertTime(CACurrentMediaTime(), from: nil)
                disc.speed = 0
                disc.timeOffset = now
            }
        }
    }
}

/// Disque qui tourne.
struct Turntable: View {
    @EnvironmentObject var spotify: Spotify
    @EnvironmentObject var settings: Settings
    let size: CGFloat

    var body: some View {
        SpinningImage(image: render(), spinning: spotify.isPlaying)
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
    }

    @MainActor private func render() -> NSImage {
        DiscCache.image(cover: spotify.cover, style: settings.discStyle, tint: settings.tint, size: size)
    }
}

/// Évite de redessiner le disque à chaque seconde.
@MainActor
enum DiscCache {
    // La pochette est gardée avec le rendu, pour que son identifiant ne soit pas réutilisé.
    private static var cache: [String: (cover: NSImage?, image: NSImage)] = [:]

    static func image(cover: NSImage?, style: DiscStyle, tint: Color, size: CGFloat) -> NSImage {
        let id = cover.map { "\(ObjectIdentifier($0).hashValue)" } ?? "-"
        let key = "\(id)|\(style.rawValue)|\(NSColor(tint))|\(size)"
        if let hit = cache[key] { return hit.image }
        let renderer = ImageRenderer(content: DiscArt(cover: cover, style: style, tint: tint, size: size))
        renderer.scale = 2
        let image = renderer.nsImage ?? NSImage(size: NSSize(width: size, height: size))
        if cache.count > 12 { cache.removeAll() }
        cache[key] = (cover, image)
        return image
    }
}
