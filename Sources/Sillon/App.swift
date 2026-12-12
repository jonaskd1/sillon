import AppKit
import Combine
import SwiftUI

@main
struct SillonApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var app

    var body: some Scene {
        MenuBarExtra("Sillon", systemImage: "record.circle") {
            MenuView()
                .environmentObject(app.spotify)
                .environmentObject(app.settings)
        }
        .menuBarExtraStyle(.window)
    }
}

/// Panneau sans bordure qui ne prend pas le focus aux autres apps.
final class Panel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
    }

    override var canBecomeKey: Bool { true }
}

/// Le premier clic agit, même si l'app n'est pas active.
final class ClickThroughHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let spotify = Spotify()
    let settings = Settings()
    private let wallpaper = Wallpaper()
    private var widget: Panel?
    private var notch: Panel?
    private var notchMetrics: NotchMetrics?
    private var watchers: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = NSAppearance(named: .darkAqua) // toujours sombre
        spotify.start()

        settings.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.apply() }
            .store(in: &watchers)
        spotify.$cover
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateWallpaper() }
            .store(in: &watchers)
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.closeNotch()
                self?.apply()
            }
        }
        apply()
    }

    /// Rouvrir l'app réaffiche la fenêtre, même si l'icône de la barre des menus est cachée.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings.showWidget = true
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        wallpaper.restore()
    }

    private func apply() {
        applyWidget()
        applyNotch()
        if settings.wallpaper { updateWallpaper() } else { wallpaper.restore() }
    }

    private func updateWallpaper() {
        guard settings.wallpaper, let cover = spotify.cover, let track = spotify.track else { return }
        wallpaper.show(cover: cover, track: track, style: settings.discStyle, tint: settings.tint)
    }

    // MARK: - Fenêtre vinyle

    private func applyWidget() {
        guard settings.showWidget else {
            widget?.close()
            widget = nil
            return
        }
        if widget == nil {
            let panel = Panel()
            panel.isMovableByWindowBackground = true
            let view = ClickThroughHostingView(rootView:
                WidgetView().environmentObject(spotify).environmentObject(settings))
            view.sizingOptions = [.preferredContentSize]
            let controller = NSViewController()
            controller.view = view
            panel.contentViewController = controller
            panel.setContentSize(view.fittingSize)
            let screen = NSScreen.main?.visibleFrame ?? .zero
            let topLeft = savedTopLeft() ?? NSPoint(x: screen.maxX - view.fittingSize.width - 30, y: screen.maxY - 30)
            panel.setFrameTopLeftPoint(topLeft)
            UserDefaults.standard.set(NSStringFromPoint(topLeft), forKey: "widgetTopLeft")
            panel.delegate = self
            widget = panel
        }
        widget?.level = settings.onDesktop
            ? NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
            : .floating
        widget?.orderFrontRegardless()
    }

    private func savedTopLeft() -> NSPoint? {
        guard let text = UserDefaults.standard.string(forKey: "widgetTopLeft") else { return nil }
        let point = NSPointFromString(text)
        let probe = NSPoint(x: point.x + 40, y: point.y - 40)
        return NSScreen.screens.contains { $0.frame.contains(probe) } ? point : nil
    }

    func windowDidMove(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === widget else { return }
        let point = NSPoint(x: window.frame.minX, y: window.frame.maxY)
        UserDefaults.standard.set(NSStringFromPoint(point), forKey: "widgetTopLeft")
    }

    /// Changement de taille : on garde le coin haut gauche, sans sortir de l'écran.
    func windowDidResize(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === widget,
              let topLeft = savedTopLeft(), let screen = window.screen?.visibleFrame else { return }
        let x = max(screen.minX, min(topLeft.x, screen.maxX - window.frame.width))
        window.setFrameTopLeftPoint(NSPoint(x: x, y: topLeft.y))
    }

    // MARK: - Encoche

    private var notchScreen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
    }

    private func closeNotch() {
        notch?.close()
        notch = nil
    }

    private func applyNotch() {
        guard settings.notch, let screen = notchScreen else { closeNotch(); return }
        guard notch == nil else { return }
        let metrics = NotchMetrics(screen: screen)
        let panel = Panel()
        panel.level = .statusBar
        panel.hasShadow = false // l'ombre dessinait un contour
        let view = NotchView(metrics: metrics) { [weak self] open in
            self?.placeNotch(open ? metrics.open : metrics.closed)
        }
        let host = ClickThroughHostingView(rootView: view.environmentObject(spotify))
        host.sizingOptions = []
        host.safeAreaRegions = [] // sinon le contenu est repoussé sous l'encoche
        panel.contentView = host
        notch = panel
        notchMetrics = metrics
        placeNotch(metrics.closed)
        panel.orderFrontRegardless()
    }

    private func placeNotch(_ size: CGSize) {
        guard let screen = notchScreen else { return }
        notch?.setFrame(NSRect(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height,
                               width: size.width, height: size.height), display: true)
    }
}
