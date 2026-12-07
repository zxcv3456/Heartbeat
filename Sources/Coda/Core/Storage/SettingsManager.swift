import SwiftUI

enum AudioQuality: String, CaseIterable, Identifiable {
    case standard
    case higher
    case exhigh
    case lossless
    case hires
    case jyeffect
    case sky
    case jymaster

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: return String(localized: "标准")
        case .higher: return String(localized: "较高")
        case .exhigh: return String(localized: "极高")
        case .lossless: return String(localized: "无损")
        case .hires: return "Hi-Res"
        case .jyeffect: return String(localized: "高清臻音")
        case .sky: return String(localized: "沉浸环绕声")
        case .jymaster: return String(localized: "超清母带")
        }
    }

    var badge: String {
        switch self {
        case .standard: return String(localized: "标准")
        case .higher: return String(localized: "较高")
        case .exhigh: return String(localized: "极高")
        case .lossless: return String(localized: "无损")
        case .hires: return String(localized: "高解析")
        case .jyeffect: return String(localized: "高清臻音")
        case .sky: return String(localized: "沉浸环绕声")
        case .jymaster: return String(localized: "超清母带")
        }
    }

    /// LX-style tier identifier, matching the third-party source protocol.
    /// Used by the player quality picker and the scrubber quality badge.
    var lxType: String {
        switch self {
        case .standard: return "128k"
        case .higher, .exhigh: return "320k"
        case .lossless: return "flac"
        case .hires: return "flac24bit"
        case .jyeffect: return "jyeffect"
        case .sky: return "sky"
        case .jymaster: return "jymaster"
        }
    }

    /// Full label for the scrubber badge fallback ("请求 …") and the quality
    /// button's accessibility label, e.g. "标准 · 128 kbps".
    var sourceDisplayName: String {
        switch self {
        case .standard: return String(localized: "标准 · 128 kbps")
        case .higher: return String(localized: "高品质 · 320 kbps")
        case .exhigh: return String(localized: "极高 · 320 kbps")
        case .lossless: return String(localized: "无损")
        case .hires: return String(localized: "Hi-Res")
        case .jyeffect: return String(localized: "高清臻音")
        case .sky: return String(localized: "沉浸环绕声")
        case .jymaster: return String(localized: "超清母带")
        }
    }

    /// Short format tag for the scrubber quality badge, like the system
    /// "Lossless" badge. Use `sourceDisplayName` wherever a full
    /// description fits.
    var badgeName: String {
        switch self {
        case .standard: return "128K"
        case .higher, .exhigh: return "320K"
        case .lossless: return String(localized: "无损")
        case .hires: return String(localized: "Hi-Res 无损")
        case .jyeffect: return String(localized: "高清臻音")
        case .sky: return String(localized: "沉浸环绕声")
        case .jymaster: return String(localized: "超清母带")
        }
    }

    /// Platform-exclusive tiers (spatial / master), shown with a note that
    /// they are probed live from the current playback source.
    var isPlatformSpecific: Bool {
        switch self {
        case .jyeffect, .sky, .jymaster: return true
        default: return false
        }
    }

    init?(lxType: String) {
        switch lxType.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) {
        case "128", "128k", "m4a", "mp3", "standard": self = .standard
        case "higher": self = .higher
        case "320", "320k", "exhigh": self = .exhigh
        case "flac", "lossless", "ape": self = .lossless
        case "flac24bit", "flac24", "hires", "highres": self = .hires
        case "jyeffect", "atmos", "immersive": self = .jyeffect
        case "sky", "surround", "spatial", "spatial-audio": self = .sky
        case "jymaster", "master", "master_quality", "master-quality": self = .jymaster
        default: return nil
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return String(localized: "跟随系统")
        case .light: return String(localized: "浅色")
        case .dark: return String(localized: "深色")
        }
    }

    var systemImage: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// What to show above Japanese lyrics.
enum LyricsAnnotation: String, CaseIterable, Identifiable {
    case off
    case romaji
    case furigana

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .off: return String(localized: "关闭")
        case .romaji: return String(localized: "罗马音")
        case .furigana: return String(localized: "汉字读音")
        }
    }
}

@MainActor
final class SettingsManager: ObservableObject {
    static let shared = SettingsManager()

    /// Internal rather than private: `AudioCache` reads its own limit straight
    /// from `UserDefaults` before any settings object exists, and must spell
    /// the key the same way.
    enum Keys {
        static let quality = "settings.audioQuality"
        /// Playback tier on a metered (cellular) connection.
        static let cellularQuality = "settings.cellularAudioQuality"
        /// Player background style (flowing light / blurred artwork).
        static let playerBackgroundStyle = "settings.playerBackgroundStyle"
        /// Blur radius of the blurred-artwork background.
        static let playerBackgroundBlur = "settings.playerBackgroundBlur"
        /// Colour saturation of the blurred-artwork background, 0...2.0.
        static let playerBackgroundSaturation = "settings.playerBackgroundSaturation"
        /// Colour saturation of the flowing-light background, 0...2.0.
        static let flowingLightSaturation = "settings.flowingLightSaturation"
        /// Whether the cover shrinks while the song is paused.
        static let shrinksPausedArtwork = "settings.shrinksPausedArtwork"
        /// When the player page keeps the screen awake.
        static let playerScreenAwakeMode = "settings.playerScreenAwakeMode"
        /// Whether the player page volume slider drives the system volume,
        /// an independent app volume, or is hidden.
        static let volumeControlMode = "settings.volumeControlMode"
        static let highestQuality = "settings.alwaysHighestAudioQuality"
        /// "总是最高" for the cellular tier. Local only, like the cellular
        /// tier itself (the Wi-Fi flag above is the synced one).
        static let highestQualityCellular = "settings.alwaysHighestAudioQuality.cellular"
        /// Whether playback may use the platforms' official audio sources.
        static let enableOfficialSource = "settings.enableOfficialSource"
        /// Whether playback keeps playing alongside other apps' audio.
        static let allowMixWithOtherApps = "settings.allowMixWithOtherApps"
        static let appearance = "settings.appearance"
        static let showTranslation = "settings.showLyricsTranslation"
        static let showRomaji = "settings.showLyricsRomaji"  // migrated to `annotation`
        static let annotation = "settings.lyricsAnnotation"
        static let verbatimLyrics = "settings.verbatimLyrics"
        /// Whether the active lyric line jumps word by word as it is sung.
        static let lyricsWordJump = "settings.lyricsWordJump"
        static let volume = "settings.volume"
        static let fmMode = "settings.fmMode"
        /// Gray-track unblocking is always on; these settings were removed.
        static let legacyUnblock = ["settings.enableUnblock", "settings.enabledUnblockSources"]
        static let autoCheckUpdates = "settings.autoCheckUpdates"
        static let desktopLyrics = "settings.showDesktopLyrics"
        #if os(macOS)
        static let automix = "settings.automixEnabled"
        static let automixTransitions = "settings.automixTransitions"
        static let automixOrder = "settings.automixOrder"
        static let loudnessCompensation = "settings.loudnessCompensation"
        static let audioCacheLimit = "settings.audioCacheLimit"
        static let outputDevice = "settings.outputDeviceUID"
        #endif
        static let desktopLyricsCentered = "settings.desktopLyricsCentered"
        static let mainWindowAmbientBackground = "settings.showMainWindowAmbientBackground"
        static let mainWindowAmbientBackgroundIntensity = "settings.mainWindowAmbientBackgroundIntensity"
        /// Whether the Lock Screen shows the current cover full-screen (iOS 26+).
        static let lockScreenFullScreenArtwork = "settings.lockScreenFullScreenArtwork"
        /// Whether the Lock Screen shows the current lyric line as the Now Playing title.
        static let lockScreenLyrics = "settings.lockScreenLyrics"
        static let enableAudioCache = "settings.enableAudioCache"
        static let audioCacheSizeMB = "settings.audioCacheSizeMB"
        static let audioCacheAutomatic = "settings.audioCacheAutomatic"
        /// Whether the next song is preloaded into a second playback deck.
        static let dualDeckPreload = "settings.dualDeckPreload"
    }

    @Published var audioQuality: AudioQuality {
        didSet { UserDefaults.standard.set(audioQuality.rawValue, forKey: Keys.quality) }
    }

    /// Playback tier on a metered (cellular) connection. Defaults to the same
    /// tier as Wi-Fi, so existing behaviour is unchanged until the user picks
    /// a lower one to save data.
    @Published var cellularQuality: AudioQuality {
        didSet { UserDefaults.standard.set(cellularQuality.rawValue, forKey: Keys.cellularQuality) }
    }

    /// Player background style, from the player-appearance settings page.
    @Published var playerBackgroundStyle: PlayerBackgroundStyle {
        didSet { UserDefaults.standard.set(playerBackgroundStyle.rawValue, forKey: Keys.playerBackgroundStyle) }
    }

    /// Blur radius of the blurred-artwork background.
    @Published var playerBackgroundBlur: Double {
        didSet { UserDefaults.standard.set(playerBackgroundBlur, forKey: Keys.playerBackgroundBlur) }
    }

    /// Colour saturation of the blurred-artwork background, 0...2.0.
    @Published var playerBackgroundSaturation: Double {
        didSet { UserDefaults.standard.set(playerBackgroundSaturation, forKey: Keys.playerBackgroundSaturation) }
    }

    /// Colour saturation of the flowing-light background, 0...2.0.
    @Published var flowingLightSaturation: Double {
        didSet { UserDefaults.standard.set(flowingLightSaturation, forKey: Keys.flowingLightSaturation) }
    }

    /// Whether the cover shrinks while the song is paused.
    @Published var shrinksPausedArtwork: Bool {
        didSet { UserDefaults.standard.set(shrinksPausedArtwork, forKey: Keys.shrinksPausedArtwork) }
    }

    /// When the player page keeps the screen awake.
    @Published var playerScreenAwakeMode: PlayerScreenAwakeMode {
        didSet { UserDefaults.standard.set(playerScreenAwakeMode.rawValue, forKey: Keys.playerScreenAwakeMode) }
    }

    @Published var volumeControlMode: PlaybackVolumeControlMode {
        didSet { UserDefaults.standard.set(volumeControlMode.rawValue, forKey: Keys.volumeControlMode) }
    }

    /// Whether the current connection is metered (cellular). Written by the
    /// player service, which already observes the network; the setting is
    /// read here so `preferredPlaybackQuality` can follow the network.
    @Published var isCellularData = false

    /// The graphic equalizer and the fixed crossfade. Owned here so the
    /// settings pages and the player read the same objects.
    let equalizer = AudioEqualizerPreferences()
    /// Fullscreen skyline lyrics preferences.
    let skylineLyrics = SkylineLyricsPreferences()
    /// Song-recognition preferences (source and duration).
    let songRecognition = SongRecognitionPreferences()

    /// "总是最高" for the Wi-Fi tier: each new song plays at its highest
    /// available tier instead of the Wi-Fi tier. Synced; the cellular flag
    /// below stays local, like the cellular tier itself.
    @Published var wifiAlwaysHighestAudioQuality: Bool {
        didSet { UserDefaults.standard.set(wifiAlwaysHighestAudioQuality, forKey: Keys.highestQuality) }
    }

    /// "总是最高" for the cellular tier. Local only, like the cellular tier.
    @Published var cellularAlwaysHighestAudioQuality: Bool {
        didSet { UserDefaults.standard.set(cellularAlwaysHighestAudioQuality, forKey: Keys.highestQualityCellular) }
    }

    /// The always-highest flag for the network in use right now. Playback
    /// only ever cares about the current network, so it reads and writes
    /// this; the settings pickers address each network's flag directly.
    var alwaysHighestAudioQuality: Bool {
        get { isCellularData ? cellularAlwaysHighestAudioQuality : wifiAlwaysHighestAudioQuality }
        set { if isCellularData { cellularAlwaysHighestAudioQuality = newValue } else { wifiAlwaysHighestAudioQuality = newValue } }
    }

    /// Playback may use the platforms' own official audio sources: each
    /// platform's playback endpoint. Off means the imported custom
    /// sources (LX scripts and MusicFree plugins) go first, and the
    /// logged-in account's platform is the fallback when they have
    /// nothing for a track.
    @Published var enableOfficialSource: Bool {
        didSet { UserDefaults.standard.set(enableOfficialSource, forKey: Keys.enableOfficialSource) }
    }

    /// `enableOfficialSource` readable off the main actor: the unblock
    /// resolver runs on background tasks, and `UserDefaults` is the source
    /// of truth the published property mirrors.
    nonisolated static var officialSourceEnabled: Bool {
        UserDefaults.standard.object(forKey: Keys.enableOfficialSource) as? Bool ?? true
    }

    /// Play alongside other apps' audio instead of being interrupted by
    /// it. Off by default.
    @Published var allowMixWithOtherApps: Bool {
        didSet { UserDefaults.standard.set(allowMixWithOtherApps, forKey: Keys.allowMixWithOtherApps) }
    }

    /// `allowMixWithOtherApps` readable off the main actor: the audio
    /// engine configures its session off the main actor, and `UserDefaults`
    /// is the source of truth the published property mirrors.
    nonisolated static var mixWithOtherAppsEnabled: Bool {
        UserDefaults.standard.object(forKey: Keys.allowMixWithOtherApps) as? Bool ?? false
    }

    /// Karaoke words jump one by one as they are sung. Off means the active
    /// line lights up as a whole, with no per-word jump. On by default.
    @Published var lyricsWordJumpEnabled: Bool {
        didSet { UserDefaults.standard.set(lyricsWordJumpEnabled, forKey: Keys.lyricsWordJump) }
    }

    /// The tier a new stream resolves at: always the top tier when "总是最高"
    /// is on, otherwise the Wi-Fi tier on Wi-Fi and the cellular tier on a
    /// metered connection.
    var preferredPlaybackQuality: AudioQuality {
        alwaysHighestAudioQuality ? .jymaster : (isCellularData ? cellularQuality : audioQuality)
    }

    static let audioCacheSizeRangeMB = 100...10_000
    static let audioCacheSizeStepMB = 100

    /// Use locally stored audio files before resolving a remote source and
    /// retain completed remote playback for future requests.
    @Published var enableAudioCache: Bool {
        didSet { UserDefaults.standard.set(enableAudioCache, forKey: Keys.enableAudioCache) }
    }

    /// Preload the next song into a second playback deck while the current one
    /// plays, so a track change starts from already buffered audio instead of
    /// an empty deck. Costs one extra stream during playback; turning it off
    /// restores the previous behaviour exactly.
    @Published var dualDeckPreload: Bool {
        didSet { UserDefaults.standard.set(dualDeckPreload, forKey: Keys.dualDeckPreload) }
    }

    /// Size the song cache from the device's free space instead of
    /// `audioCacheSizeMB`; see `AutomaticCacheLimit`.
    @Published var audioCacheAutomatic: Bool {
        didSet { UserDefaults.standard.set(audioCacheAutomatic, forKey: Keys.audioCacheAutomatic) }
    }

    static func normalizedAudioCacheSizeMB(_ value: Int) -> Int {
        let boundedValue = min(
            max(value, audioCacheSizeRangeMB.lowerBound),
            audioCacheSizeRangeMB.upperBound
        )
        let distanceFromLowerBound = boundedValue - audioCacheSizeRangeMB.lowerBound
        return audioCacheSizeRangeMB.lowerBound
            + Int((Double(distanceFromLowerBound) / Double(audioCacheSizeStepMB)).rounded())
                * audioCacheSizeStepMB
    }

    @Published var audioCacheSizeMB: Int {
        didSet {
            let normalizedValue = Self.normalizedAudioCacheSizeMB(audioCacheSizeMB)
            guard normalizedValue == audioCacheSizeMB else {
                audioCacheSizeMB = normalizedValue
                return
            }
            UserDefaults.standard.set(audioCacheSizeMB, forKey: Keys.audioCacheSizeMB)
        }
    }

    /// App theme: follow the system, or force light / dark. The app root
    /// applies it via `.preferredColorScheme` on every platform; the player
    /// page keeps its own dark design.
    @Published var appearance: AppAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }


    @Published var showLyricsTranslation: Bool {
        didSet { UserDefaults.standard.set(showLyricsTranslation, forKey: Keys.showTranslation) }
    }

    /// Check for updates on launch. When off, no update sheet appears
    /// automatically; the user can still check manually (#42).
    @Published var autoCheckUpdates: Bool {
        didSet {
            UserDefaults.standard.set(autoCheckUpdates, forKey: Keys.autoCheckUpdates)
            #if os(macOS)
            UpdaterManager.shared.setAutomaticChecks(autoCheckUpdates)
            #endif
        }
    }

    /// Reading shown for Japanese lyrics: a romaji line above, furigana over
    /// the kanji, or nothing.
    @Published var lyricsAnnotation: LyricsAnnotation {
        didSet { UserDefaults.standard.set(lyricsAnnotation.rawValue, forKey: Keys.annotation) }
    }

    /// Karaoke-style word-by-word highlighting when the song has verbatim
    /// (yrc) lyrics; falls back to line highlighting when it doesn't.
    @Published private(set) var verbatimLyrics = true

    /// Floating desktop lyrics window (LyricsX-style).
    @Published var showDesktopLyrics: Bool {
        didSet { UserDefaults.standard.set(showDesktopLyrics, forKey: Keys.desktopLyrics) }
    }
    #if os(macOS)

    /// The AutoMix master switch. Off means no per-track analysis at all, and
    /// every sub-setting below is inert. Opt-in: AutoMix costs CPU (analysis),
    /// sometimes network (the order's candidates),
    /// so it does not turn itself on. macOS-only for now (spec §7).
    @Published var automixEnabled: Bool {
        didSet { UserDefaults.standard.set(automixEnabled, forKey: Keys.automix) }
    }

    /// Beat-matched / crossfaded hand-overs between queue tracks. Off still
    /// gives gapless playback, and off is *only* a statement about the seam:
    /// analysis still runs when another sub-setting below wants it.
    @Published var automixTransitionsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(automixTransitionsEnabled,
                                      forKey: Keys.automixTransitions)
        }
    }

    /// The `.autoMix` queue order — reorder the queue by how well the seams
    /// come out. It scores candidates, which means downloading tracks the
    /// listener has not asked for yet, so it is off by default even under an
    /// AutoMix that is on.
    @Published var automixOrderEnabled: Bool {
        didSet { UserDefaults.standard.set(automixOrderEnabled, forKey: Keys.automixOrder) }
    }

    /// Even out mastering loudness differences between songs, so the next
    /// track does not arrive several dB louder. Needs AutoMix's per-track
    /// analysis, so it is inert while AutoMix is off.
    @Published var loudnessCompensationEnabled: Bool {
        didSet {
            UserDefaults.standard.set(loudnessCompensationEnabled,
                                      forKey: Keys.loudnessCompensation)
        }
    }

    /// Audio cache LRU limit in bytes; 0 = unlimited. AudioCache reads the
    /// same defaults key at startup and receives changes from here.
    @Published var audioCacheLimit: Int64 {
        didSet {
            UserDefaults.standard.set(audioCacheLimit, forKey: Keys.audioCacheLimit)
            Task { await EngineAudioCache.shared.setLimitBytes(audioCacheLimit) }
        }
    }

    /// CoreAudio UID of the chosen output device; "" follows the system
    /// default. UID rather than the numeric AudioDeviceID, which is not
    /// stable across launches. Written by `AudioOutputController`.
    @Published var outputDeviceUID: String {
        didSet { UserDefaults.standard.set(outputDeviceUID, forKey: Keys.outputDevice) }
    }
    #endif

    /// Lock the desktop-lyrics capsule to the horizontal centre of the screen
    /// instead of the free-drag position (#48).
    @Published var desktopLyricsCentered: Bool {
        didSet { UserDefaults.standard.set(desktopLyricsCentered, forKey: Keys.desktopLyricsCentered) }
    }

    static let mainWindowAmbientBackgroundIntensityRange = 0.5...1.5

    #if os(macOS)
    /// Default song-cache ceiling, shared with `AudioCache` so the two cannot
    /// disagree about what "unset" means.
    nonisolated static let defaultAudioCacheLimit: Int64 = 2_147_483_648  // 2 GB
    #endif

    /// Show the current artwork's colours as a soft tint behind the main interface.
    @Published var showMainWindowAmbientBackground: Bool {
        didSet {
            UserDefaults.standard.set(
                showMainWindowAmbientBackground,
                forKey: Keys.mainWindowAmbientBackground
            )
        }
    }

    /// Multiplier applied to the main interface's artwork tint.
    @Published var mainWindowAmbientBackgroundIntensity: Double {
        didSet {
            UserDefaults.standard.set(
                mainWindowAmbientBackgroundIntensity,
                forKey: Keys.mainWindowAmbientBackgroundIntensity
            )
        }
    }

    /// Whether the Lock Screen shows the current cover full-screen on iOS 26+,
    /// preferring the song's dynamic cover when NetEase has one. Off by
    /// default; the system still decides the actual presentation.
    @Published var lockScreenFullScreenArtworkEnabled: Bool {
        didSet {
            UserDefaults.standard.set(
                lockScreenFullScreenArtworkEnabled,
                forKey: Keys.lockScreenFullScreenArtwork
            )
        }
    }

    /// Whether the Lock Screen shows the current lyric line as the Now
    /// Playing title ("song · artist" as the subtitle) while a song plays.
    /// On by default; with no lyric line, the song name shows as before.
    @Published var lockScreenLyricsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(
                lockScreenLyricsEnabled,
                forKey: Keys.lockScreenLyrics
            )
        }
    }

    private init() {
        let defaults = UserDefaults.standard
        audioQuality = defaults.string(forKey: Keys.quality).flatMap(AudioQuality.init(rawValue:)) ?? .exhigh
        cellularQuality = defaults.string(forKey: Keys.cellularQuality).flatMap(AudioQuality.init(rawValue:)) ?? .exhigh
        playerBackgroundStyle = defaults.string(forKey: Keys.playerBackgroundStyle).flatMap(PlayerBackgroundStyle.init(rawValue:)) ?? .blurredArtwork
        playerBackgroundBlur = defaults.object(forKey: Keys.playerBackgroundBlur) as? Double ?? 20
        let storedSaturation = defaults.object(forKey: Keys.playerBackgroundSaturation) as? Double ?? 1.0
        playerBackgroundSaturation = min(max(storedSaturation, 0), 2.0)
        let storedFlowingLightSaturation = defaults.object(forKey: Keys.flowingLightSaturation) as? Double ?? 1.0
        flowingLightSaturation = min(max(storedFlowingLightSaturation, 0), 2.0)
        shrinksPausedArtwork = defaults.object(forKey: Keys.shrinksPausedArtwork) as? Bool ?? true
        playerScreenAwakeMode = defaults.string(forKey: Keys.playerScreenAwakeMode).flatMap(PlayerScreenAwakeMode.init(rawValue:)) ?? .lyrics
        volumeControlMode = defaults.string(forKey: Keys.volumeControlMode).flatMap(PlaybackVolumeControlMode.init(rawValue:)) ?? .system
        wifiAlwaysHighestAudioQuality = defaults.bool(forKey: Keys.highestQuality)
        if defaults.object(forKey: Keys.highestQualityCellular) == nil {
            // First launch with per-network flags: the old single flag
            // applied to both networks, so the cellular flag starts from it.
            cellularAlwaysHighestAudioQuality = defaults.bool(forKey: Keys.highestQuality)
        } else {
            cellularAlwaysHighestAudioQuality = defaults.bool(forKey: Keys.highestQualityCellular)
        }
        enableOfficialSource = defaults.object(forKey: Keys.enableOfficialSource) as? Bool ?? true
        allowMixWithOtherApps = defaults.object(forKey: Keys.allowMixWithOtherApps) as? Bool ?? false
        lyricsWordJumpEnabled = defaults.object(forKey: Keys.lyricsWordJump) as? Bool ?? true
        enableAudioCache = defaults.object(forKey: Keys.enableAudioCache) as? Bool ?? true
        dualDeckPreload = defaults.object(forKey: Keys.dualDeckPreload) as? Bool ?? true
        // A size somebody chose stays chosen; the untouched default becomes automatic.
        audioCacheAutomatic = defaults.object(forKey: Keys.audioCacheAutomatic) as? Bool
            ?? (defaults.object(forKey: Keys.audioCacheSizeMB) as? Int).map { $0 == AudioCache.defaultMaximumSizeMB } ?? true
        let storedAudioCacheSizeMB = defaults.object(forKey: Keys.audioCacheSizeMB) as? Int
            ?? AudioCache.defaultMaximumSizeMB
        let normalizedAudioCacheSizeMB = Self.normalizedAudioCacheSizeMB(storedAudioCacheSizeMB)
        audioCacheSizeMB = normalizedAudioCacheSizeMB
        defaults.set(normalizedAudioCacheSizeMB, forKey: Keys.audioCacheSizeMB)
        appearance = defaults.string(forKey: Keys.appearance).flatMap(AppAppearance.init(rawValue:)) ?? .dark
        defaults.removeObject(forKey: "settings.nowPlayingMode")
        showLyricsTranslation = defaults.object(forKey: Keys.showTranslation) as? Bool ?? true
        // Carry over the old on/off romaji toggle for anyone who had it on.
        let storedAnnotation = defaults.string(forKey: Keys.annotation).flatMap(LyricsAnnotation.init)
            ?? (defaults.bool(forKey: Keys.showRomaji) ? .romaji : .off)
        // Furigana no longer has a settings entry; keep only the romaji toggle.
        let annotation = storedAnnotation == .furigana ? LyricsAnnotation.off : storedAnnotation
        lyricsAnnotation = annotation
        defaults.set(annotation.rawValue, forKey: Keys.annotation)
        defaults.set(true, forKey: Keys.verbatimLyrics)
        Keys.legacyUnblock.forEach(defaults.removeObject(forKey:))
        autoCheckUpdates = defaults.object(forKey: Keys.autoCheckUpdates) as? Bool ?? true
        showDesktopLyrics = defaults.object(forKey: Keys.desktopLyrics) as? Bool ?? false
        #if os(macOS)
        automixEnabled = defaults.object(forKey: Keys.automix) as? Bool ?? false
        automixTransitionsEnabled =
            defaults.object(forKey: Keys.automixTransitions) as? Bool ?? true
        automixOrderEnabled = defaults.object(forKey: Keys.automixOrder) as? Bool ?? false
        loudnessCompensationEnabled =
            defaults.object(forKey: Keys.loudnessCompensation) as? Bool ?? true
        audioCacheLimit = (defaults.object(forKey: Keys.audioCacheLimit) as? Int64)
            ?? Self.defaultAudioCacheLimit
        outputDeviceUID = defaults.string(forKey: Keys.outputDevice) ?? ""
        #endif
        desktopLyricsCentered = defaults.object(forKey: Keys.desktopLyricsCentered) as? Bool ?? false
        showMainWindowAmbientBackground =
            defaults.object(forKey: Keys.mainWindowAmbientBackground) as? Bool ?? false
        let storedAmbientBackgroundIntensity = defaults.object(
            forKey: Keys.mainWindowAmbientBackgroundIntensity
        ) as? Double ?? 1.25
        mainWindowAmbientBackgroundIntensity = min(
            max(storedAmbientBackgroundIntensity, Self.mainWindowAmbientBackgroundIntensityRange.lowerBound),
            Self.mainWindowAmbientBackgroundIntensityRange.upperBound
        )
        lockScreenFullScreenArtworkEnabled =
            defaults.object(forKey: Keys.lockScreenFullScreenArtwork) as? Bool ?? false
        lockScreenLyricsEnabled =
            defaults.object(forKey: Keys.lockScreenLyrics) as? Bool ?? true
    }
}
