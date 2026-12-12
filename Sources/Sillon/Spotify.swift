import AppKit

struct Track: Equatable {
    var id = ""
    var title = ""
    var artist = ""
    var album = ""
    var duration: Double = 0 // secondes
}

/// Lit et pilote l'app Spotify (notifications système + AppleScript), sans clé API.
enum RepeatMode { case off, once, forever }

final class Spotify: ObservableObject {
    static let bundleID = "com.spotify.client"

    @Published private(set) var track: Track?
    @Published private(set) var cover: NSImage?
    @Published private(set) var isPlaying = false
    @Published private(set) var position: Double = 0
    @Published private(set) var shuffling = false
    @Published private(set) var needsPermission = false
    @Published private(set) var repeatMode = RepeatMode.off
    private var repeatPending = false

    private var timer: Timer?
    private var coverTrackID = ""

    var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: Self.bundleID).isEmpty
    }

    func start() {
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(playbackChanged(_:)),
            name: Notification.Name("com.spotify.client.PlaybackStateChanged"), object: nil,
            suspensionBehavior: .deliverImmediately)
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        refresh()
    }

    private var ticks = 0

    private func tick() {
        ticks += 1
        // En pause, inutile d'interroger Spotify chaque seconde.
        if isPlaying || ticks % 4 == 0 { refresh() }
    }

    @objc private func playbackChanged(_ note: Notification) {
        guard let info = note.userInfo else { return }
        let state = info["Player State"] as? String ?? ""
        if state == "Stopped" { clear(); return }
        let t = Track(
            id: info["Track ID"] as? String ?? "",
            title: info["Name"] as? String ?? "",
            artist: info["Artist"] as? String ?? "",
            album: info["Album"] as? String ?? "",
            duration: ((info["Duration"] as? NSNumber)?.doubleValue ?? 0) / 1000)
        if t != track { track = t }
        isPlaying = state == "Playing"
        position = (info["Playback Position"] as? NSNumber)?.doubleValue ?? 0
        refresh()
        // Secours sans autorisation : pochette publique via oEmbed.
        if needsPermission { loadCoverFromOEmbed(t.id) }
    }

    private func clear() {
        track = nil
        cover = nil
        coverTrackID = ""
        isPlaying = false
        position = 0
    }

    // MARK: - AppleScript

    private var scripts: [String: NSAppleScript] = [:] // compilés une seule fois

    /// `tell application` lancerait Spotify : on vérifie toujours qu'il tourne déjà.
    @discardableResult
    private func run(_ body: String) -> NSAppleEventDescriptor? {
        guard isRunning else { return nil }
        var error: NSDictionary?
        let script = scripts[body] ?? NSAppleScript(source: "tell application \"Spotify\"\n\(body)\nend tell")
        scripts[body] = script
        let result = script?.executeAndReturnError(&error)
        if let error {
            let code = error[NSAppleScript.errorNumber] as? Int ?? 0
            if code == -1743 { needsPermission = true }
            NSLog("Sillon AppleScript %d: %@", code, "\(error[NSAppleScript.errorMessage] ?? "")")
            return nil
        }
        if needsPermission { needsPermission = false }
        return result
    }

    func refresh() {
        guard isRunning else { if track != nil { clear() }; return }
        let body = """
        if player state is stopped then return {"stopped"}
        set t to current track
        return {player state as string, id of t, name of t, artist of t, album of t, duration of t, player position, artwork url of t, shuffling}
        """
        guard let r = run(body) else { return }
        func text(_ i: Int) -> String { r.atIndex(i)?.stringValue ?? "" }
        if text(1) == "stopped" || r.numberOfItems < 9 { clear(); return }
        let t = Track(id: text(2), title: text(3), artist: text(4), album: text(5),
                      duration: (r.atIndex(6)?.doubleValue ?? 0) / 1000)
        if t != track {
            if repeatMode == .once, let old = track, old.id != t.id { repeatMode = .off }
            track = t
        }
        let playing = text(1) == "playing"
        if playing != isPlaying { isPlaying = playing }
        position = r.atIndex(7)?.doubleValue ?? 0
        let shuffle = r.atIndex(9)?.booleanValue ?? false
        if shuffle != shuffling { shuffling = shuffle }
        if t.id != coverTrackID { loadCover(text(8), for: t.id) }
        scheduleRepeat()
    }

    func playPause() { run("playpause"); refresh() }
    func next() { run("next track"); refresh() }
    func previous() { run("previous track"); refresh() }
    func toggleShuffle() { run("set shuffling to not shuffling"); refresh() }
    // MARK: - Répéter

    // AppleScript ne sait pas répéter un seul morceau : on revient au début juste avant la fin.
    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .once
        case .once: repeatMode = .forever
        case .forever: repeatMode = .off
        }
        refresh()
    }

    private func scheduleRepeat() {
        guard repeatMode != .off, !repeatPending, isPlaying, let track else { return }
        let remaining = track.duration - position
        guard remaining < 2.5 else { return }
        repeatPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + max(remaining - 0.7, 0)) { [weak self] in
            guard let self else { return }
            self.repeatPending = false
            guard self.repeatMode != .off, self.isPlaying, self.track?.id == track.id,
                  let now = self.run("return player position")?.doubleValue,
                  track.duration - now < 3 else { return }
            if self.repeatMode == .once { self.repeatMode = .off }
            self.seek(to: 0)
        }
    }

    func seek(to seconds: Double) {
        run("set player position to \(Int(seconds))")
        position = seconds
    }

    func open() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.bundleID) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    // MARK: - Pochette

    private func loadCover(_ address: String, for id: String) {
        coverTrackID = id
        guard let url = URL(string: address), url.scheme?.hasPrefix("http") == true else {
            cover = nil // fichiers locaux : pas de pochette
            return
        }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            let image = data.flatMap { NSImage(data: $0) }
            DispatchQueue.main.async {
                guard let self, self.coverTrackID == id else { return }
                if let image { self.cover = image } else { self.coverTrackID = "" }
            }
        }.resume()
    }

    private func loadCoverFromOEmbed(_ id: String) {
        guard id != coverTrackID, id.hasPrefix("spotify:track:"),
              let url = URL(string: "https://open.spotify.com/oembed?url=\(id)") else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let thumb = json["thumbnail_url"] as? String else { return }
            DispatchQueue.main.async { self?.loadCover(thumb, for: id) }
        }.resume()
    }
}
