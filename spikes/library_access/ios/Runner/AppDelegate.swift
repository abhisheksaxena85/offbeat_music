import Flutter
import MediaPlayer
import UIKit

// WI-019 spike (throwaway): the smallest method channel that proves ADR-005
// on iOS. Media library permission, MPMediaQuery.songs() (first N items that
// have an assetURL) and one artwork. No error recovery beyond returning the
// error to Dart; WI-022 builds the real scanner.

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var libraryChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SpikeLibrary")
    else { return }
    let channel = FlutterMethodChannel(
      name: "offbeat.spike/library", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    libraryChannel = channel
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "platformInfo":
      result([
        "os": "iOS \(UIDevice.current.systemVersion)",
        "device": "\(UIDevice.current.model) (\(Self.modelIdentifier()))",
        "permission": "NSAppleMusicUsageDescription",
      ])
    case "requestAccess":
      requestAccess(result)
    case "queryTracks":
      let limit = (args?["limit"] as? NSNumber)?.intValue ?? 50
      onWorker(result) { Self.queryTracks(limit: limit) }
    case "artwork":
      let id = (args?["id"] as? NSNumber)?.int64Value ?? 0
      onWorker(result) { Self.artwork(persistentID: UInt64(bitPattern: id)) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func requestAccess(_ result: @escaping FlutterResult) {
    switch MPMediaLibrary.authorizationStatus() {
    case .authorized:
      result(true)
    case .notDetermined:
      MPMediaLibrary.requestAuthorization { status in
        DispatchQueue.main.async { result(status == .authorized) }
      }
    default:
      // .denied or .restricted: only the Settings app can change it.
      result(false)
    }
  }

  /// Runs [work] off the main thread and answers on the main thread.
  private func onWorker(_ result: @escaping FlutterResult, _ work: @escaping () -> Any?) {
    DispatchQueue.global(qos: .userInitiated).async {
      let value = work()
      DispatchQueue.main.async { result(value) }
    }
  }

  /// All songs, timed; keeps the first [limit] that have an assetURL. Items
  /// without one (DRM-protected or cloud-only) are counted as skipped.
  private static func queryTracks(limit: Int) -> [String: Any] {
    let started = DispatchTime.now().uptimeNanoseconds
    let items = MPMediaQuery.songs().items ?? []
    var tracks: [[String: Any]] = []
    var playable = 0
    var skipped = 0
    for item in items {
      guard let url = item.assetURL else {
        skipped += 1
        continue
      }
      playable += 1
      if tracks.count < limit {
        tracks.append([
          // persistentID is a UInt64; the codec carries Int64, so keep the bits.
          "id": Int64(bitPattern: item.persistentID),
          "title": item.title ?? "",
          "artist": item.artist ?? "",
          "album": item.albumTitle ?? "",
          "durationMs": Int(item.playbackDuration * 1000),
          "uri": url.absoluteString,
        ])
      }
    }
    let elapsedMs = Double(DispatchTime.now().uptimeNanoseconds - started) / 1_000_000
    return [
      "total": playable,
      "skipped": skipped,
      "elapsedMs": elapsedMs,
      "tracks": tracks,
    ]
  }

  /// Artwork of one item as JPEG, or null bytes when it has none.
  private static func artwork(persistentID: UInt64) -> [String: Any] {
    let started = DispatchTime.now().uptimeNanoseconds
    let query = MPMediaQuery.songs()
    query.addFilterPredicate(
      MPMediaPropertyPredicate(
        value: NSNumber(value: persistentID),
        forProperty: MPMediaItemPropertyPersistentID))
    let image = query.items?.first?.artwork?.image(at: CGSize(width: 300, height: 300))
    let data = image?.jpegData(compressionQuality: 0.9)
    let elapsedMs = Double(DispatchTime.now().uptimeNanoseconds - started) / 1_000_000
    return [
      "bytes": data.map { FlutterStandardTypedData(bytes: $0) } ?? NSNull(),
      "elapsedMs": elapsedMs,
    ]
  }

  /// Hardware model such as "iPhone18,1" (simulators report their host).
  private static func modelIdentifier() -> String {
    var info = utsname()
    uname(&info)
    return withUnsafeBytes(of: &info.machine) { raw in
      String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
    }
  }
}
