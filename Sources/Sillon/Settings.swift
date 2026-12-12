import AppKit
import ServiceManagement
import SwiftUI

enum DiscStyle: String, CaseIterable, Identifiable {
    case black = "Noir", picture = "Picture disc"
    var id: String { rawValue }
}

enum WidgetSize: String, CaseIterable, Identifiable {
    case small = "Petit", medium = "Moyen", large = "Grand"
    var id: String { rawValue }
    var disc: CGFloat { self == .small ? 140 : self == .medium ? 210 : 300 }
}

final class Settings: ObservableObject {
    private static let store = UserDefaults.standard

    @Published var showWidget = bool("showWidget", true) { didSet { save(showWidget, "showWidget") } }
    @Published var onDesktop = bool("onDesktop", false) { didSet { save(onDesktop, "onDesktop") } }
    @Published var size = choice("size", WidgetSize.medium) { didSet { save(size.rawValue, "size") } }
    @Published var discOnly = bool("discOnly", false) { didSet { save(discOnly, "discOnly") } }
    @Published var discStyle = choice("discStyle", DiscStyle.black) { didSet { save(discStyle.rawValue, "discStyle") } }
    let tint = Color(.sRGB, red: 0.75, green: 0.15, blue: 0.2) // étiquette quand il n'y a pas de pochette
    @Published var blurredBackground = bool("blurredBackground", true) { didSet { save(blurredBackground, "blurredBackground") } }
    @Published var notch = bool("notch", true) { didSet { save(notch, "notch") } }
    @Published var wallpaper = bool("wallpaper", false) { didSet { save(wallpaper, "wallpaper") } }

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do {
                if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("Sillon ouverture à la connexion : %@", error.localizedDescription)
            }
            objectWillChange.send()
        }
    }

    private static func bool(_ key: String, _ fallback: Bool) -> Bool {
        store.object(forKey: key) as? Bool ?? fallback
    }

    private static func choice<T: RawRepresentable>(_ key: String, _ fallback: T) -> T where T.RawValue == String {
        store.string(forKey: key).flatMap(T.init(rawValue:)) ?? fallback
    }

    private func save(_ value: Any, _ key: String) { Self.store.set(value, forKey: key) }
}
