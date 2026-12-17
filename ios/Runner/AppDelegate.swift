import CoreMotion
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterStreamHandler {
  private let pedometer = CMPedometer()
  private var stepSink: FlutterEventSink?
  private var isTracking = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let methodChannel = FlutterMethodChannel(
        name: "com.glowcycle.glow_cycle/sensors",
        binaryMessenger: controller.binaryMessenger
      )
      methodChannel.setMethodCallHandler { [weak self] call, result in
        self?.handleSensorCall(call, result: result)
      }

      let eventChannel = FlutterEventChannel(
        name: "com.glowcycle.glow_cycle/step_stream",
        binaryMessenger: controller.binaryMessenger
      )
      eventChannel.setStreamHandler(self)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handleSensorCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isStepSensorAvailable":
      result(CMPedometer.isStepCountingAvailable())
    case "sensorType":
      result(CMPedometer.isStepCountingAvailable() ? "core_motion" : "none")
    case "hasActivityPermission":
      if #available(iOS 11.0, *) {
        result(CMPedometer.authorizationStatus() == .authorized)
      } else {
        result(CMPedometer.isStepCountingAvailable())
      }
    case "requestActivityPermission":
      guard CMPedometer.isStepCountingAvailable() else {
        result(false)
        return
      }
      let start = Calendar.current.startOfDay(for: Date())
      pedometer.queryPedometerData(from: start, to: Date()) { _, error in
        DispatchQueue.main.async {
          if #available(iOS 11.0, *) {
            result(error == nil && CMPedometer.authorizationStatus() == .authorized)
          } else {
            result(error == nil)
          }
        }
      }
    case "startBackgroundTracking":
      startPedometerUpdates()
      result(CMPedometer.isStepCountingAvailable())
    case "stopBackgroundTracking":
      pedometer.stopUpdates()
      isTracking = false
      result(true)
    case "isBackgroundTrackingRunning":
      result(isTracking)
    case "isBatteryOptimizationIgnored":
      result(true)
    case "openBatteryOptimizationSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
      }
      result(true)
    case "getTodaySteps":
      let start = Calendar.current.startOfDay(for: Date())
      pedometer.queryPedometerData(from: start, to: Date()) { data, _ in
        DispatchQueue.main.async {
          let steps = data?.numberOfSteps.intValue ?? 0
          let fmt = DateFormatter()
          fmt.dateFormat = "yyyy-MM-dd"
          result([
            "dateKey": fmt.string(from: Date()),
            "steps": steps,
            "activeSeconds": Int(Double(steps) * 0.6),
            "syncStatus": 0
          ])
        }
      }
    case "getStepHistory":
      let args = call.arguments as? [String: Any]
      let days = min((args?["days"] as? Int) ?? 7, 7)
      queryHistoryDays(days: days, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func queryHistoryDays(days: Int, result: @escaping FlutterResult) {
    let cal = Calendar.current
    let fmt = DateFormatter()
    fmt.dateFormat = "yyyy-MM-dd"
    let group = DispatchGroup()
    var rows: [[String: Any]] = []
    let lock = NSLock()

    for offset in 0..<days {
      guard let dayDate = cal.date(byAdding: .day, value: -offset, to: Date()) else { continue }
      let start = cal.startOfDay(for: dayDate)
      let end = offset == 0 ? Date() : (cal.date(byAdding: .day, value: 1, to: start) ?? Date())
      group.enter()
      pedometer.queryPedometerData(from: start, to: end) { data, _ in
        let steps = data?.numberOfSteps.intValue ?? 0
        lock.lock()
        rows.append([
          "dateKey": fmt.string(from: start),
          "steps": steps,
          "activeSeconds": Int(Double(steps) * 0.6),
          "syncStatus": 0,
          "updatedAt": Int(Date().timeIntervalSince1970 * 1000)
        ])
        lock.unlock()
        group.leave()
      }
    }

    group.notify(queue: .main) {
      result(rows)
    }
  }

  private func startPedometerUpdates() {
    guard CMPedometer.isStepCountingAvailable() else { return }
    let start = Calendar.current.startOfDay(for: Date())
    isTracking = true
    pedometer.startUpdates(from: start) { [weak self] data, _ in
      guard let data = data else { return }
      DispatchQueue.main.async {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let steps = data.numberOfSteps.intValue
        self?.stepSink?([
          "type": "sqlite_sync",
          "dateKey": fmt.string(from: Date()),
          "steps": steps,
          "activeSeconds": Int(Double(steps) * 0.6)
        ])
      }
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    stepSink = events
    startPedometerUpdates()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    stepSink = nil
    return nil
  }
}
