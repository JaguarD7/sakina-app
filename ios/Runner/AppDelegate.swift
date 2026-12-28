import AVFoundation
import CoreLocation
import Flutter
import MediaPlayer
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var compassHandler: IosCompassStreamHandler?
  private var mosqueHandler: IosMosqueSilentHandler?
  private var mediaHandler: IosQuranMediaHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    // Handle Sakina's native iOS Mosque Guard notifications directly so they always appear in foreground.
    if notification.request.identifier == "sakina_mosque_status_alert" {
      let hasSound = notification.request.content.sound != nil
      if #available(iOS 14.0, *) {
        completionHandler(hasSound ? [.banner, .list, .badge, .sound] : [.banner, .list, .badge])
      } else {
        completionHandler(hasSound ? [.alert, .badge, .sound] : [.alert, .badge])
      }
      return
    }
    // Forward all Flutter local notifications (Adhan, Takbeer, Athkar, Hadith, Spiritual) to flutter_local_notifications.
    super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    // 1. Native True-North Qibla compass
    let compass = IosCompassStreamHandler()
    compassHandler = compass
    let compassChannel = FlutterEventChannel(
      name: "com.sakina.app.sakina/compass",
      binaryMessenger: messenger
    )
    compassChannel.setStreamHandler(compass)

    // 2. Native iOS Mosque Guard (geofencing, entry/exit alerts, maps & Focus guidance)
    let mosque = IosMosqueSilentHandler()
    mosqueHandler = mosque
    let mosqueChannel = FlutterMethodChannel(
      name: "com.sakina.app.sakina/mosque_silent",
      binaryMessenger: messenger
    )
    mosqueChannel.setMethodCallHandler(mosque.handle)

    // 3. Native iOS Lock-Screen & Control Center Quran media controls
    let mediaChannel = FlutterMethodChannel(
      name: "com.sakina.app.sakina/quran_media",
      binaryMessenger: messenger
    )
    let media = IosQuranMediaHandler(channel: mediaChannel)
    mediaHandler = media
    mediaChannel.setMethodCallHandler(media.handle)

    // 4. Native iOS WidgetKit bridge (dynamic App Group + atomic snapshot + reload)
    let widgetChannel = FlutterMethodChannel(
      name: "com.sakina.app.sakina/lockscreen_widget",
      binaryMessenger: messenger
    )
    widgetChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "getAppGroupId":
        result(SakinaAppGroupResolver.resolve())
      case "saveSnapshot":
        guard let args = call.arguments as? [String: Any] else {
          result(false)
          return
        }
        let saved = SakinaAppGroupResolver.saveSnapshot(args)
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(saved)
      case "refresh", "cancel":
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Signer-agnostic runtime App Group resolver matching SakinaWidget.swift so widgets keep
/// working even when sideloaders (iloader / SideStore / AltStore) rewrite the App Group ID.
private enum SakinaAppGroupResolver {
  static let fallbackAppGroupId = "group.com.sakina.app.sakina"
  static let snapshotFileName = "sakina_widget_snapshot.json"

  static func resolve() -> String? {
    var candidates: [String] = []
    var seen = Set<String>()

    func appendCandidate(_ raw: String) {
      let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !trimmed.isEmpty, !trimmed.contains("*"), !seen.contains(trimmed) else { return }
      seen.insert(trimmed)
      candidates.append(trimmed)
    }

    // 1. Parse com.apple.security.application-groups from embedded.mobileprovision
    let profileURL = Bundle.main.bundleURL.appendingPathComponent("embedded.mobileprovision")
    for group in parseAppGroups(fromProvisionAt: profileURL).sorted() {
      appendCandidate(group)
    }

    // 2. Check ALTAppGroups injected by AltStore / SideStore
    if let altGroups = Bundle.main.infoDictionary?["ALTAppGroups"] as? [String] {
      for group in altGroups { appendCandidate(group) }
    }

    // 3. Derive group.<bundleId>
    if let bundleId = Bundle.main.bundleIdentifier, !bundleId.isEmpty {
      appendCandidate("group.\(bundleId)")
    }

    // 4. Hardcoded default fallback
    appendCandidate(fallbackAppGroupId)

    let fm = FileManager.default
    for candidate in candidates {
      if fm.containerURL(forSecurityApplicationGroupIdentifier: candidate) != nil {
        return candidate
      }
    }
    return nil
  }

  static func saveSnapshot(_ incoming: [String: Any]) -> Bool {
    guard let groupId = resolve() else { return false }

    let defaults = UserDefaults(suiteName: groupId)
    for (key, value) in incoming {
      if value is NSNull {
        defaults?.removeObject(forKey: key)
      } else {
        defaults?.set(value, forKey: key)
      }
    }
    defaults?.synchronize()

    guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupId) else {
      return false
    }

    let fileURL = containerURL.appendingPathComponent(snapshotFileName)
    var merged: [String: Any] = [:]
    if let existingData = try? Data(contentsOf: fileURL),
       let existingJson = try? JSONSerialization.jsonObject(with: existingData, options: []) as? [String: Any] {
      merged = existingJson
    }

    for (key, value) in incoming {
      if value is NSNull {
        merged.removeValue(forKey: key)
      } else if JSONSerialization.isValidJSONObject(["v": value]) {
        merged[key] = value
      }
    }

    guard JSONSerialization.isValidJSONObject(merged),
          let outData = try? JSONSerialization.data(withJSONObject: merged, options: [])
    else {
      return false
    }

    do {
      try outData.write(to: fileURL, options: .atomic)
      return true
    } catch {
      return false
    }
  }

  private static func parseAppGroups(fromProvisionAt url: URL) -> [String] {
    guard let rawData = try? Data(contentsOf: url) else { return [] }
    let startMarker = Data("<plist".utf8)
    let endMarker = Data("</plist>".utf8)
    guard let startRange = rawData.range(of: startMarker),
          let endRange = rawData.range(of: endMarker, in: startRange.lowerBound..<rawData.endIndex)
    else { return [] }

    let plistData = rawData.subdata(in: startRange.lowerBound..<endRange.upperBound)
    guard let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
          let entitlements = plist["Entitlements"] as? [String: Any],
          let groups = entitlements["com.apple.security.application-groups"] as? [String]
    else { return [] }

    return groups
  }
}

/// Native iOS True-North Qibla compass powered by CoreLocation's hardware-fused heading.
final class IosCompassStreamHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()
  private var eventSink: FlutterEventSink?

  override init() {
    super.init()
    locationManager.delegate = self
    locationManager.headingFilter = 0.5
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    guard CLLocationManager.headingAvailable() else {
      return FlutterError(
        code: "NO_SENSOR",
        message: "Compass heading unavailable on this iOS device",
        details: nil
      )
    }
    locationManager.requestWhenInUseAuthorization()
    locationManager.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    locationManager.stopUpdatingHeading()
    eventSink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    let rawHeading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    let accuracyDegrees = newHeading.headingAccuracy
    let mappedAccuracy: Int
    if accuracyDegrees < 0 {
      mappedAccuracy = 0
    } else if accuracyDegrees <= 15 {
      mappedAccuracy = 3
    } else if accuracyDegrees <= 30 {
      mappedAccuracy = 2
    } else {
      mappedAccuracy = 1
    }

    eventSink?([
      "heading": rawHeading,
      "accuracy": mappedAccuracy,
      "fused": true,
    ])
  }

  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
    return true
  }
}

/// Shared cross-platform Mosque Guard backend for iOS.
/// Uses real CoreLocation CLCircularRegion geofencing (up to 20 closest mosques)
/// and fires instant high-priority entry/exit notifications + tracks silent state.
/// Note: iOS restricts third-party apps from flipping the system mute/DND switch directly;
/// users can pair Sakina's Mosque Guard with Apple Shortcuts Focus Automation for full auto-DND.
final class IosMosqueSilentHandler: NSObject, CLLocationManagerDelegate {
  private static let regionPrefix = "sakina_mosque_"
  private static let keyEnabled = "sakina_mosque_enabled"
  private static let keySilenced = "sakina_mosque_silenced"
  private static let keyActiveName = "sakina_mosque_active_name"
  private static let keyNotificationId = "sakina_mosque_status_alert"
  private static let maxIosRegions = 20

  private let locationManager = CLLocationManager()
  private let defaults = UserDefaults.standard

  override init() {
    super.init()
    locationManager.delegate = self
    locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    locationManager.pausesLocationUpdatesAutomatically = true
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getStatus":
      result(currentStatus())
    case "openDndSettings", "openAppSettings":
      openIosSettings()
      result(true)
    case "openExternalMap":
      let args = call.arguments as? [String: Any]
      let lat = (args?["lat"] as? NSNumber)?.doubleValue ?? 0.0
      let lng = (args?["lng"] as? NSNumber)?.doubleValue ?? 0.0
      let label = (args?["label"] as? String) ?? "Mosque"
      openMap(lat: lat, lng: lng, label: label)
      result(true)
    case "syncConfig":
      let args = call.arguments as? [String: Any]
      let enabled = (args?["enabled"] as? Bool) ?? false
      let radiusMeters = (args?["radiusMeters"] as? NSNumber)?.doubleValue ?? 45.0
      let mosquesJson = (args?["mosquesJson"] as? String) ?? "[]"
      syncRegions(enabled: enabled, defaultRadius: radiusMeters, mosquesJson: mosquesJson)
      result(true)
    case "enterSilentNow":
      let args = call.arguments as? [String: Any]
      let name = (args?["mosqueName"] as? String) ?? "المسجد"
      setSilencedState(true, mosqueName: name, notify: true)
      result(true)
    case "restoreSoundNow":
      setSilencedState(false, mosqueName: nil, notify: true)
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func hasAlwaysAuthorization() -> Bool {
    if #available(iOS 14.0, *) {
      return locationManager.authorizationStatus == .authorizedAlways
    }
    return CLLocationManager.authorizationStatus() == .authorizedAlways
  }

  private func currentStatus() -> [String: Any] {
    let enabled = defaults.bool(forKey: Self.keyEnabled)
    let silenced = defaults.bool(forKey: Self.keySilenced)
    let activeName = defaults.string(forKey: Self.keyActiveName)
    let hasRegions = locationManager.monitoredRegions.contains {
      $0.identifier.hasPrefix(Self.regionPrefix)
    }
    return [
      "hasDndPermission": true,
      "isServiceRunning": enabled && (hasRegions || hasAlwaysAuthorization()),
      "isSilencedBySakina": silenced,
      "activeMosqueName": activeName as Any,
      "ringerMode": silenced ? 0 : 2,
      "platform": "ios",
    ]
  }

  private func openIosSettings() {
    DispatchQueue.main.async {
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
      }
    }
  }

  private func openMap(lat: Double, lng: Double, label: String) {
    let encoded = label.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Mosque"
    DispatchQueue.main.async {
      if let gUrl = URL(string: "comgooglemaps://?q=\(lat),\(lng)&center=\(lat),\(lng)"),
         UIApplication.shared.canOpenURL(gUrl) {
        UIApplication.shared.open(gUrl, options: [:], completionHandler: nil)
        return
      }
      if let aUrl = URL(string: "http://maps.apple.com/?ll=\(lat),\(lng)&q=\(encoded)") {
        UIApplication.shared.open(aUrl, options: [:], completionHandler: nil)
      }
    }
  }

  private func syncRegions(enabled: Bool, defaultRadius: Double, mosquesJson: String) {
    defaults.set(enabled, forKey: Self.keyEnabled)

    for region in locationManager.monitoredRegions {
      if region.identifier.hasPrefix(Self.regionPrefix) {
        locationManager.stopMonitoring(for: region)
      }
    }

    guard enabled else {
      locationManager.allowsBackgroundLocationUpdates = false
      if defaults.bool(forKey: Self.keySilenced) {
        setSilencedState(false, mosqueName: nil, notify: false)
      }
      return
    }

    locationManager.allowsBackgroundLocationUpdates = true
    locationManager.requestAlwaysAuthorization()

    guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self),
          let data = mosquesJson.data(using: .utf8),
          let parsed = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
    else {
      return
    }

    struct Candidate {
      let id: String
      let name: String
      let lat: Double
      let lng: Double
      let radius: Double
      let distance: Double
    }

    let userLoc = locationManager.location
    var candidates: [Candidate] = []
    for item in parsed {
      guard let lat = (item["latitude"] as? NSNumber)?.doubleValue,
            let lng = (item["longitude"] as? NSNumber)?.doubleValue
      else { continue }

      let id = (item["id"] as? String) ?? "\(lat)_\(lng)"
      let nameAr = (item["nameAr"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      let nameEn = (item["nameEn"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      let displayName = !nameAr.isEmpty ? nameAr : (!nameEn.isEmpty ? nameEn : "مسجد قريب")

      var effectiveRadius = (item["customRadiusMeters"] as? NSNumber)?.doubleValue ?? defaultRadius
      if let poly = item["polygon"] as? [[String: Any]], poly.count >= 3 {
        let centerLoc = CLLocation(latitude: lat, longitude: lng)
        var maxDist = effectiveRadius
        for pt in poly {
          if let pLat = (pt["lat"] as? NSNumber)?.doubleValue,
             let pLng = (pt["lng"] as? NSNumber)?.doubleValue {
            let d = centerLoc.distance(from: CLLocation(latitude: pLat, longitude: pLng))
            if d > maxDist { maxDist = d }
          }
        }
        effectiveRadius = maxDist + 8.0
      }

      let clampedRadius = min(max(effectiveRadius, 30.0), 250.0)
      let dist = userLoc?.distance(from: CLLocation(latitude: lat, longitude: lng)) ?? 0.0
      candidates.append(
        Candidate(id: id, name: displayName, lat: lat, lng: lng, radius: clampedRadius, distance: dist)
      )
    }

    if userLoc != nil {
      candidates.sort { $0.distance < $1.distance }
    }

    for candidate in candidates.prefix(Self.maxIosRegions) {
      let center = CLLocationCoordinate2D(latitude: candidate.lat, longitude: candidate.lng)
      let region = CLCircularRegion(
        center: center,
        radius: candidate.radius,
        identifier: "\(Self.regionPrefix)\(candidate.name)"
      )
      region.notifyOnEntry = true
      region.notifyOnExit = true
      locationManager.startMonitoring(for: region)
    }
  }

  private func setSilencedState(_ silenced: Bool, mosqueName: String?, notify: Bool) {
    defaults.set(silenced, forKey: Self.keySilenced)
    if let name = mosqueName, silenced {
      defaults.set(name, forKey: Self.keyActiveName)
    } else {
      defaults.removeObject(forKey: Self.keyActiveName)
    }

    guard notify else { return }
    let center = UNUserNotificationCenter.current()
    center.removeDeliveredNotifications(withIdentifiers: [Self.keyNotificationId])
    center.removePendingNotificationRequests(withIdentifiers: [Self.keyNotificationId])

    let content = UNMutableNotificationContent()
    if silenced {
      let name = mosqueName ?? "المسجد"
      content.title = "حارس المسجد • \(name)"
      content.body = "تم تفعيل وضع المسجد داخل سكينة. يُرجى كتم الجوال أو تفعيل وضع عدم الإزعاج للصلاة."
      content.sound = nil
    } else {
      content.title = "غادرت المسجد"
      content.body = "تقبّل الله صلاتك — يمكنك إعادة صوت الجوال الآن."
      content.sound = .default
    }

    let request = UNNotificationRequest(
      identifier: Self.keyNotificationId,
      content: content,
      trigger: nil
    )
    center.add(request, withCompletionHandler: nil)
  }

  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
    guard region.identifier.hasPrefix(Self.regionPrefix) else { return }
    let name = String(region.identifier.dropFirst(Self.regionPrefix.count))
    setSilencedState(true, mosqueName: name, notify: true)
  }

  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
    guard region.identifier.hasPrefix(Self.regionPrefix) else { return }
    setSilencedState(false, mosqueName: nil, notify: true)
  }
}

/// Native iOS Lock-Screen / Control Center / AirPods media controls for Quran playback.
final class IosQuranMediaHandler {
  private let channel: FlutterMethodChannel
  private var configured = false

  init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "updatePlayback":
      let args = call.arguments as? [String: Any]
      let title = (args?["title"] as? String) ?? "القرآن الكريم"
      let subtitle = (args?["subtitle"] as? String) ?? "سكينة"
      let isPlaying = (args?["isPlaying"] as? Bool) ?? false
      ensureConfigured()
      updateNowPlaying(title: title, subtitle: subtitle, isPlaying: isPlaying)
      result(true)
    case "stop":
      clearNowPlaying()
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func ensureConfigured() {
    guard !configured else { return }
    configured = true

    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .default)
      try session.setActive(true)
    } catch {
      // Keep running even if audio session activation is deferred.
    }

    let commands = MPRemoteCommandCenter.shared()
    commands.playCommand.isEnabled = true
    commands.playCommand.addTarget { [weak self] _ in
      self?.emit("playPause")
      return .success
    }
    commands.pauseCommand.isEnabled = true
    commands.pauseCommand.addTarget { [weak self] _ in
      self?.emit("playPause")
      return .success
    }
    commands.togglePlayPauseCommand.isEnabled = true
    commands.togglePlayPauseCommand.addTarget { [weak self] _ in
      self?.emit("playPause")
      return .success
    }
    commands.nextTrackCommand.isEnabled = true
    commands.nextTrackCommand.addTarget { [weak self] _ in
      self?.emit("next")
      return .success
    }
    commands.previousTrackCommand.isEnabled = true
    commands.previousTrackCommand.addTarget { [weak self] _ in
      self?.emit("previous")
      return .success
    }
    commands.stopCommand.isEnabled = true
    commands.stopCommand.addTarget { [weak self] _ in
      self?.emit("stop")
      return .success
    }
  }

  private func emit(_ action: String) {
    DispatchQueue.main.async { [weak self] in
      self?.channel.invokeMethod("onMediaAction", arguments: ["action": action])
    }
  }

  private func updateNowPlaying(title: String, subtitle: String, isPlaying: Bool) {
    var info: [String: Any] = [
      MPMediaItemPropertyTitle: title,
      MPMediaItemPropertyArtist: subtitle,
      MPMediaItemPropertyAlbumTitle: "سكينة • Sakina",
      MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
    ]
    if let current = MPNowPlayingInfoCenter.default().nowPlayingInfo,
       let elapsed = current[MPNowPlayingInfoPropertyElapsedPlaybackTime] {
      info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
    }
    MPNowPlayingInfoCenter.default().nowPlayingInfo = info
  }

  private func clearNowPlaying() {
    MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
  }
}
