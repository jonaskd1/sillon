import AppKit
import SwiftUI

/// Met la pochette en fond d'écran, et remet l'ancien fond quand on désactive ou quitte.
@MainActor
final class Wallpaper {
    private let store = UserDefaults.standard
    private let originalsKey = "originalWallpapers"
    private var currentKey = ""

    private let folder: URL = {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sillon", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    func show(cover: NSImage, track: Track, style: DiscStyle, tint: Color) {
        let key = "\(track.id)|\(style.rawValue)|\(NSColor(tint))"
        guard key != currentKey else { return }
        currentKey = key
        for (index, screen) in NSScreen.screens.enumerated() {
            saveOriginal(of: screen)
            let art = WallpaperArt(cover: cover, track: track, style: style, tint: tint, size: screen.frame.size)
            let renderer = ImageRenderer(content: art)
            renderer.scale = screen.backingScaleFactor
            guard let image = renderer.cgImage,
                  let data = NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.9])
            else { continue }
            // macOS met en cache par chemin : nom unique à chaque fois.
            let url = folder.appendingPathComponent("fond-\(index)-\(UUID().uuidString).jpg")
            do {
                try data.write(to: url)
                try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
                removeFiles(prefix: "fond-\(index)-", except: url)
            } catch {
                NSLog("Sillon fond d'écran : %@", error.localizedDescription)
            }
        }
    }

    func restore() {
        currentKey = ""
        let originals = store.dictionary(forKey: originalsKey) as? [String: String] ?? [:]
        guard !originals.isEmpty else { return }
        for screen in NSScreen.screens {
            guard let path = originals[screen.localizedName] else { continue }
            try? NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: path), for: screen, options: [:])
        }
        store.removeObject(forKey: originalsKey)
    }

    private func saveOriginal(of screen: NSScreen) {
        var originals = store.dictionary(forKey: originalsKey) as? [String: String] ?? [:]
        guard originals[screen.localizedName] == nil,
              let url = NSWorkspace.shared.desktopImageURL(for: screen),
              !url.path.hasPrefix(folder.path) else { return }
        originals[screen.localizedName] = url.path
        store.set(originals, forKey: originalsKey)
    }

    private func removeFiles(prefix: String, except keep: URL) {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix(prefix) && file.lastPathComponent != keep.lastPathComponent {
            try? FileManager.default.removeItem(at: file)
        }
    }
}

struct WallpaperArt: View {
    let cover: NSImage
    let track: Track
    let style: DiscStyle
    let tint: Color
    let size: CGSize

    var body: some View {
        let disc = size.height * 0.48
        ZStack {
            Image(nsImage: cover).resizable().scaledToFill()
                .frame(width: size.width, height: size.height)
                .blur(radius: 80, opaque: true)
                .overlay(Color.black.opacity(0.35))
            VStack(spacing: size.height * 0.04) {
                HStack(spacing: -disc * 0.45) {
                    Image(nsImage: cover).resizable().scaledToFill()
                        .frame(width: disc, height: disc)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .shadow(radius: 30)
                        .zIndex(1)
                    DiscArt(cover: cover, style: style, tint: tint, size: disc * 0.96)
                }
                VStack(spacing: 6) {
                    Text(track.title).font(.system(size: size.height * 0.032, weight: .semibold))
                    Text(track.artist).font(.system(size: size.height * 0.022)).opacity(0.75)
                }
                .foregroundStyle(.white)
                .lineLimit(1)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}
