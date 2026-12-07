#if os(iOS)
import AVFoundation
import Foundation

/// 把"切歌时最慢的那几步"提前到上一首还在播的时候做。
///
/// 一次冷切歌在网络上要来回好几趟：解析播放地址（`preferredSongURL` 会按音质
/// 逐档往下试，开了"总是最高"时最多七八次请求）、用 `AVURLAsset` 探测音频格式、
/// 再开流；而这几步的结果只跟「歌 + 音质 + 是否总是最高」有关，跟"现在有没有真的
/// 在播放"无关。所以在后台先算好放进这里，切歌时直接取用，把 1～2 秒的空白压到
/// 一次本地查询 + 建流。
///
/// 只留一首歌、两分钟过期：地址会失效，歌单也可能被换掉，宁可当没预热过，
/// 也不能拿一条过期地址去播。取用时如果对不上就直接返回 nil，走的还是原来的路。
@MainActor
final class NextTrackWarmup {

    struct Key: Equatable {
        let trackID: Int
        let quality: AudioQuality
        let alwaysHighest: Bool
    }

    struct Entry {
        let key: Key
        /// 解析结果整份留着：`level`/`br`/`time` 这些字段在切歌后还要用。
        let data: SongURLData
        let url: URL
        /// 解析时顺手探到的音频格式，切歌时不必再开一条连接去问。
        let format: AVAudioFormat?
        let expiresAt: Date
    }

    /// 播放地址的有效期不可知，只敢信两分钟。
    private let ttl: TimeInterval = 120
    private var entry: Entry?
    private var inFlight: (key: Key, task: Task<Void, Never>)?

    /// 预热成功（地址与格式都就绪）后回调，`PlayerService` 用它接着把这首歌
    /// 预载进第二个 deck。失败、取消都不回调。
    var onWarmed: (() -> Void)?

    /// 只看不取：预载第二个 deck 要地址，但切歌时还要再取一次做 metadata。
    func peek(trackID: Int, quality: AudioQuality, alwaysHighest: Bool) -> Entry? {
        guard let entry else { return nil }
        guard entry.key == Key(trackID: trackID, quality: quality, alwaysHighest: alwaysHighest)
        else { return nil }
        guard entry.expiresAt > Date() else { return nil }
        return entry
    }

    /// 切歌时取用。命中就把地址和格式一起带走，并且**只给一次**：这一份如果播不出来，
    /// 重试时应该重新解析，而不是拿同一条坏地址再撞一次。
    func take(trackID: Int, quality: AudioQuality, alwaysHighest: Bool) -> Entry? {
        guard let entry else { return nil }
        guard entry.key == Key(trackID: trackID, quality: quality, alwaysHighest: alwaysHighest)
        else { return nil }
        self.entry = nil
        guard entry.expiresAt > Date() else { return nil }
        return entry
    }

    /// 预解析一首歌。已经在跑的、已经有效的都不重复做。
    func warm(_ track: Track, quality: AudioQuality, alwaysHighest: Bool) {
        let key = Key(trackID: track.id, quality: quality, alwaysHighest: alwaysHighest)
        if let entry, entry.key == key, entry.expiresAt > Date() { return }
        if let inFlight, inFlight.key == key { return }
        inFlight?.task.cancel()

        let task = Task { [weak self] in
            var resolved: SongURLData?
            do {
                resolved = try await NeteaseAPI.preferredSongURL(
                    id: track.id, quality: quality, alwaysHighest: alwaysHighest)
            } catch {
                // 解析不出来就算了：切歌时还会再试一次，这里不需要报错。
                resolved = nil
            }
            guard let self, !Task.isCancelled else { return }

            // 试听片段和没有地址的结果都不缓存：切歌时要走换源流程，不能拿它冒充成片。
            guard let data = resolved, data.freeTrialInfo == nil,
                  let address = data.url, let url = track.playbackURL(address)
            else {
                self.inFlight = nil
                return
            }

            await Self.openConnection(url)
            guard !Task.isCancelled else { return }
            let format = await AudioPlaybackFormat.load(from: url)
            guard !Task.isCancelled else { return }

            self.entry = Entry(key: key, data: data, url: url, format: format,
                               expiresAt: Date().addingTimeInterval(self.ttl))
            self.inFlight = nil
            self.onWarmed?()
        }
        inFlight = (key, task)
    }

    /// 只取一个字节，把 DNS / TLS / CDN 首包这些"第一次一定慢"的事情做掉。
    ///
    /// 用 `bytes(for:)` 而不是 `data(for:)`：万一服务器无视 Range 回了整首歌，
    /// 这里读到第一个字节就断开，不会把整首下载下来。
    private nonisolated static func openConnection(_ url: URL) async {
        var request = URLRequest(url: url)
        request.setValue("bytes=0-1", forHTTPHeaderField: "Range")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 8
        let result = try? await URLSession.shared.bytes(for: request)
        guard let result else { return }
        var iterator = result.0.makeAsyncIterator()
        _ = try? await iterator.next()
    }
}
#endif
