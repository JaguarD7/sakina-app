import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var compassHandler: IosCompassStreamHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let handler = IosCompassStreamHandler()
    compassHandler = handler
    let compassChannel = FlutterEventChannel(
      name: "com.sakina.app.sakina/compass",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    compassChannel.setStreamHandler(handler)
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
