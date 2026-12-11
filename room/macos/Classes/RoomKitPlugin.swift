import Cocoa
import FlutterMacOS
import QuartzCore

public class PlatformPanelPlugin: NSObject, FlutterPlugin {

    private weak var hostWindow: NSWindow?

    private init(hostWindow: NSWindow?) {
        self.hostWindow = hostWindow
        super.init()
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "platform_panel",
            binaryMessenger: registrar.messenger
        )
        let instance = PlatformPanelPlugin(hostWindow: registrar.view?.window)
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getHostWindowState":
            result(hostWindowState())
        case "setHostWindowFrame":
            setHostWindowFrame(call, result: result)
        case "maximizeHostWindow":
            maximizeHostWindow(result: result)
        case "restoreHostWindow":
            restoreHostWindow(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func hostWindowState() -> [String: Any]? {
        guard let window = hostWindow,
              let screen = window.screen ?? NSScreen.main else {
            return nil
        }
        return [
            "frame": Self.topLeftRect(window.frame),
            "workArea": Self.topLeftRect(screen.visibleFrame),
            "isMaximized": window.isZoomed,
            "isFullScreen": window.styleMask.contains(.fullScreen),
            "isMinimized": window.isMiniaturized,
        ]
    }

    private func setHostWindowFrame(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let window = hostWindow,
              let args = call.arguments as? [String: Any],
              let left = args["left"] as? Double,
              let top = args["top"] as? Double,
              let width = args["width"] as? Double,
              let height = args["height"] as? Double else {
            result(argError(call.method))
            return
        }
        let minSize = window.frameRect(
            forContentRect: NSRect(origin: .zero, size: window.contentMinSize)
        ).size
        let frameWidth = max(CGFloat(width), minSize.width)
        let frameHeight = max(CGFloat(height), minSize.height)
        let frame = NSRect(
            x: CGFloat(left),
            y: Self.primaryScreenTop() - CGFloat(top) - frameHeight,
            width: frameWidth,
            height: frameHeight
        )
        let duration = (args["durationMs"] as? Double ?? 0) / 1000
        Self.animate(window, to: frame, duration: duration) { result(nil) }
    }

    private func maximizeHostWindow(result: @escaping FlutterResult) {
        guard let window = hostWindow, !window.isZoomed,
              let screen = window.screen ?? NSScreen.main else {
            result(nil)
            return
        }
        frameBeforeMaximize = window.frame
        Self.animate(window, to: screen.visibleFrame, duration: Self.windowDuration) {
            result(nil)
        }
    }

    private func restoreHostWindow(result: @escaping FlutterResult) {
        if let window = hostWindow, window.isMiniaturized {
            window.deminiaturize(nil)
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            result(nil)
            return
        }
        guard let window = hostWindow, window.isZoomed else {
            result(nil)
            return
        }
        guard let frame = frameBeforeMaximize else {
            window.zoom(nil)
            result(nil)
            return
        }
        frameBeforeMaximize = nil
        Self.animate(window, to: frame, duration: Self.windowDuration) {
            result(nil)
        }
    }

    private var frameBeforeMaximize: NSRect?

    private static var windowDuration: TimeInterval {
        return NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.4
    }

    private static func animate(
        _ window: NSWindow,
        to frame: NSRect,
        duration: TimeInterval,
        completion: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            guard duration > 0 else {
                window.setFrame(frame, display: true, animate: false)
                completion()
                return
            }
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(
                    controlPoints: 0.22, 1, 0.36, 1
                )
                window.animator().setFrame(frame, display: true)
            }, completionHandler: completion)
        }
    }

    private static func topLeftRect(_ rect: NSRect) -> [String: Double] {
        return [
            "left": Double(rect.minX),
            "top": Double(primaryScreenTop() - rect.maxY),
            "width": Double(rect.width),
            "height": Double(rect.height),
        ]
    }

    private static func primaryScreenTop() -> CGFloat {
        return NSScreen.screens.first?.frame.maxY ?? 0
    }

    private func argError(_ method: String) -> FlutterError {
        return FlutterError(code: "bad_args", message: "Invalid arguments for \(method)", details: nil)
    }
}

public class RoomKitPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        PlatformPanelPlugin.register(with: registrar)
    }
}
