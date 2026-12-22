import Flutter
import UIKit
import AlbumPicker

class AtomicAlbumPickerPlugin: NSObject, FlutterStreamHandler {
    private static let channelName = "tencent_chat_uikit/album_picker"
    private static let eventChannelName = "tencent_chat_uikit/album_picker_events"
    
    private var methodChannel: FlutterMethodChannel?
    private var eventChannel: FlutterEventChannel?
    private var albumPickerHandler: AlbumPickerHandler?
    private var eventSink: FlutterEventSink?
    
    init(registrar: FlutterPluginRegistrar) {
        super.init()

        methodChannel = FlutterMethodChannel(
            name: AtomicAlbumPickerPlugin.channelName,
            binaryMessenger: registrar.messenger()
        )

        eventChannel = FlutterEventChannel(
            name: AtomicAlbumPickerPlugin.eventChannelName,
            binaryMessenger: registrar.messenger()
        )

        eventChannel?.setStreamHandler(self)

        albumPickerHandler = AlbumPickerHandler(registrar: registrar,
         eventSink: { [weak self] event in
            self?.eventSink?(event)
        })

        methodChannel?.setMethodCallHandler { [weak self] (call, result) in
            self?.handleMethodCall(call, result: result)
        }
    }

    // MARK: - FlutterStreamHandler
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        print("[ChatUiKit.AlbumPicker] EventChannel onListen")
        self.eventSink = events
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        print("[ChatUiKit.AlbumPicker] EventChannel onCancel")
        self.eventSink = nil
        return nil
    }
    
    // MARK: - MethodChannel Handler
    
    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "pickMedia":
            albumPickerHandler?.handlePickMedia(call: call, result: result)
        case "saveToAlbum":
            albumPickerHandler?.handleSaveToAlbum(call: call, result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    func dispose() {
        methodChannel?.setMethodCallHandler(nil)
        methodChannel = nil
        eventChannel?.setStreamHandler(nil)
        eventChannel = nil
        albumPickerHandler = nil
        eventSink = nil
    }
}
