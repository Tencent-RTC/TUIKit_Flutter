import Flutter
import UIKit

final class ScreenWakeLockPlugin: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "room_kit/screen_wake_lock",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(ScreenWakeLockPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "enable":
      UIApplication.shared.isIdleTimerDisabled = true
      result(nil)
    case "disable":
      UIApplication.shared.isIdleTimerDisabled = false
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
