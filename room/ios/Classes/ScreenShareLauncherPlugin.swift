import Flutter
import ReplayKit
import UIKit

public final class ScreenShareLauncherPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  static let shared = ScreenShareLauncherPlugin()

  private var eventSink: FlutterEventSink?
  private var isCapturing = false
  private var stopWorkItem: DispatchWorkItem?
  private var picker: RPSystemBroadcastPickerView?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = shared
    let method = FlutterMethodChannel(
      name: "room_kit/screen_share",
      binaryMessenger: registrar.messenger()
    )
    let events = FlutterEventChannel(
      name: "room_kit/screen_share_state",
      binaryMessenger: registrar.messenger()
    )
    events.setStreamHandler(instance)
    registrar.addMethodCallDelegate(instance, channel: method)
    NotificationCenter.default.addObserver(
      instance,
      selector: #selector(handleCapturedDidChange),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "launchBroadcastPicker":
      result(launchBroadcastPicker())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  public func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  private func launchBroadcastPicker() -> Bool {
    guard #available(iOS 12.0, *) else { return false }
    let view = RPSystemBroadcastPickerView(
      frame: CGRect(x: 0, y: 0, width: 44, height: 44)
    )
    view.showsMicrophoneButton = false
    view.preferredExtension = broadcastExtensionBundleID
    picker = view
    for subview in view.subviews {
      guard let button = subview as? UIButton else { continue }
      button.sendActions(for: .touchUpInside)
      break
    }
    return true
  }

  private var broadcastExtensionBundleID: String? {
    guard let pluginsURL = Bundle.main.builtInPlugInsURL,
          let items = try? FileManager.default.contentsOfDirectory(atPath: pluginsURL.path)
    else { return nil }
    for item in items where item.hasSuffix(".appex") {
      guard let bundle = Bundle(url: pluginsURL.appendingPathComponent(item)),
            let ext = bundle.infoDictionary?["NSExtension"] as? [String: Any],
            let point = ext["NSExtensionPointIdentifier"] as? String,
            point == "com.apple.broadcast-services-upload"
      else { continue }
      return bundle.bundleIdentifier
    }
    return nil
  }

  @objc private func handleCapturedDidChange() {
    if UIScreen.main.isCaptured {
      stopWorkItem?.cancel()
      stopWorkItem = nil
      guard !isCapturing else { return }
      isCapturing = true
      eventSink?(true)
      return
    }
    guard isCapturing else { return }
    let work = DispatchWorkItem { [weak self] in
      guard let self = self, !UIScreen.main.isCaptured else { return }
      self.isCapturing = false
      self.eventSink?(false)
    }
    stopWorkItem = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
  }
}
