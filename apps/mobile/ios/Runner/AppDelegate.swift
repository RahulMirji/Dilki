import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let verificationVideoEncoder = VerificationVideoEncoder()
  private var verificationVideoChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DilkiVerificationVideoEncoder") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "in.dilki.mobile/verification_video",
      binaryMessenger: registrar.messenger()
    )
    verificationVideoChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterError(code: "VIDEO_PREPARATION_CANCELLED", message: nil, details: nil))
        return
      }
      guard let arguments = call.arguments as? [String: Any],
            let outputPath = arguments["outputPath"] as? String else {
        result(FlutterError(code: "VIDEO_PREPARATION_INVALID_PATH", message: nil, details: nil))
        return
      }
      switch call.method {
      case "prepare":
        guard let inputPath = arguments["inputPath"] as? String else {
          result(FlutterError(code: "VIDEO_PREPARATION_INVALID_PATH", message: nil, details: nil))
          return
        }
        self.verificationVideoEncoder.prepare(inputPath: inputPath, outputPath: outputPath) { outcome in
          switch outcome {
          case .success(let prepared): result(prepared)
          case .failure(let error):
            result(FlutterError(code: error.code, message: nil, details: nil))
          }
        }
      case "cancel":
        self.verificationVideoEncoder.cancel(outputPath: outputPath) { result($0) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
