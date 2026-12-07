import SwiftUI

#if os(iOS)
/// "播放与音频" settings page, following 上游的 `PlaybackSettingsView`.
///
/// Two sections only: 播放 (Wi-Fi / cellular quality, volume control) and
/// 音频处理 (equalizer, auto mix). 上游的 third section, 播放行为 (start in
/// heart mode / remember the player page / previous restarts the song), is
/// deliberately not copied.
struct PlaybackAudioSettingsView: View {
    @EnvironmentObject private var settings: SettingsManager
    @ObservedObject private var equalizer = SettingsManager.shared.equalizer

    var body: some View {
        Form {
            Section {
                Picker("无线网络播放音质", selection: qualityBinding(forCellular: false)) {
                    Label {
                        Text("总是最高")
                    } icon: {
                        Image(systemName: "waveform")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .tag(NetworkQualityChoice.highest)
                    ForEach(AudioQuality.allCases) { quality in
                        Label {
                            Text(quality.displayName)
                        } icon: {
                            Image(systemName: "waveform")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .tag(NetworkQualityChoice.tier(quality))
                    }
                }

                Picker("蜂窝网络播放音质", selection: qualityBinding(forCellular: true)) {
                    Label {
                        Text("总是最高")
                    } icon: {
                        Image(systemName: "waveform")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .tag(NetworkQualityChoice.highest)
                    ForEach(AudioQuality.allCases) { quality in
                        Label {
                            Text(quality.displayName)
                        } icon: {
                            Image(systemName: "waveform")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .tag(NetworkQualityChoice.tier(quality))
                    }
                }

                Picker("音量控制", selection: $settings.volumeControlMode) {
                    ForEach(PlaybackVolumeControlMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }

                Toggle("歌词逐字跳动", isOn: $settings.lyricsWordJumpEnabled)
                Text("关闭后歌词将整句提亮。")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.secondary)
                Toggle("允许与其他应用同时播放", isOn: $settings.allowMixWithOtherApps)
                Text("开启后，打开其他应用的音频不会打断正在播放的歌曲。")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.secondary)
                Toggle("预载下一首", isOn: $settings.dualDeckPreload)
                Text("切歌前先把下一首开好流、缓冲好，切歌几乎没有空白。播放时会多占用一路音频连接；若切歌出现异常可关闭此项。")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("播放")
            } footer: {
                Text("音质受歌曲版权和账号权限限制；Hi-Res、环绕声与超清母带仅在曲目支持时可用，不支持时会自动降级。\(settings.volumeControlMode.description)")
            }

            if #available(iOS 26.0, *) {
                Section {
                    Toggle("锁屏全屏封面", isOn: $settings.lockScreenFullScreenArtworkEnabled)
                        .onChange(of: settings.lockScreenFullScreenArtworkEnabled) {
                            NowPlayingManager.shared.applyLockScreenArtworkPreference()
                        }
                } header: {
                    Text("锁屏")
                } footer: {
                    Text("在支持的锁定屏幕上显示全屏静态封面。视频由封面在本机生成并缓存，最多占用 100 MiB。实际展示由系统及辅助功能设置决定。")
                }
            }

            Section {
                NavigationLink {
                    EqualizerSettingsView()
                } label: {
                    LabeledContent("均衡器", value: equalizer.summary)
                }
            } header: {
                Text("音频处理")
            } footer: {
                Text("均衡器会同时作用于网络播放和已下载歌曲。")
            }
        }
        .navigationTitle("播放与音频")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// One row of a network quality picker: either "总是最高" or a
    /// concrete tier. The picker shows one choice per network, so the
    /// flag and the tier cannot disagree.
    private enum NetworkQualityChoice: Hashable {
        case highest
        case tier(AudioQuality)
    }

    /// The stored tier always changes; the current song only reloads when
    /// the changed tier is the one in use right now (behaviour).
    private func qualityBinding(forCellular isCellular: Bool) -> Binding<NetworkQualityChoice> {
        Binding(
            get: {
                let highest = isCellular ? settings.cellularAlwaysHighestAudioQuality : settings.wifiAlwaysHighestAudioQuality
                if highest { return .highest }
                return .tier(isCellular ? settings.cellularQuality : settings.audioQuality)
            },
            set: { choice in
                switch choice {
                case .highest:
                    PlayerService.shared.setAlwaysHighest(true, forCellular: isCellular)
                case .tier(let quality):
                    PlayerService.shared.setPlaybackQuality(quality, forCellular: isCellular)
                }
            }
        )
    }
}
#endif
