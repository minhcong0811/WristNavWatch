import Foundation
import Combine
import WatchConnectivity

@MainActor
final class WatchConnectivityReceiver: NSObject, ObservableObject {
    @Published var isReachable: Bool = false

    var onSnapshot: ((NavigationSnapshot) -> Void)?
    var onRoute: ((RoutePayload) -> Void)?
    var onDisplaySettings: ((DisplaySettings) -> Void)?
    var onHapticSettings: ((HapticSettings) -> Void)?
    var onCommand: ((WatchCommand) -> Void)?
    var onRecentPlaces: (([SavedPlace]) -> Void)?

    private var session: WCSession? {
        WCSession.isSupported() ? WCSession.default : nil
    }

    override init() {
        super.init()
        if let session = session {
            session.delegate = self
            session.activate()
            isReachable = session.isReachable
        }
    }

    func sendCommand(_ command: WatchCommand) {
        guard let data = WatchConnectivityCodec.encode(command),
              let session = session,
              session.activationState == .activated else { return }
        if session.isReachable {
            session.sendMessage([WatchConnectivityCodec.Keys.command: data], replyHandler: nil, errorHandler: nil)
        } else {
            session.transferUserInfo([WatchConnectivityCodec.Keys.command: data])
        }
    }

    func sendLiveMetrics(_ metrics: LiveMetrics) {
        guard let data = WatchConnectivityCodec.encode(metrics),
              let session = session,
              session.activationState == .activated else { return }
        if session.isReachable {
            session.sendMessage([WatchConnectivityCodec.Keys.liveMetrics: data], replyHandler: nil, errorHandler: nil)
        }
    }

    private func handleIncoming(_ payload: [String: Any]) {
        if let settings = WatchConnectivityCodec.decode(DisplaySettings.self, from: payload, key: WatchConnectivityCodec.Keys.displaySettings) {
            onDisplaySettings?(settings)
        }
        if let haptics = WatchConnectivityCodec.decode(HapticSettings.self, from: payload, key: WatchConnectivityCodec.Keys.hapticSettings) {
            onHapticSettings?(haptics)
        }
        if let route = WatchConnectivityCodec.decode(RoutePayload.self, from: payload, key: WatchConnectivityCodec.Keys.route) {
            onRoute?(route)
        }
        if let snap = WatchConnectivityCodec.decode(NavigationSnapshot.self, from: payload, key: WatchConnectivityCodec.Keys.snapshot) {
            onSnapshot?(snap)
        }
        if let places = WatchConnectivityCodec.decode([SavedPlace].self, from: payload, key: WatchConnectivityCodec.Keys.recentPlaces) {
            onRecentPlaces?(places)
        }
        if let cmd = WatchConnectivityCodec.decode(WatchCommand.self, from: payload, key: WatchConnectivityCodec.Keys.command) {
            onCommand?(cmd)
        }
    }
}

extension WatchConnectivityReceiver: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.isReachable = session.isReachable
            let ctx = session.receivedApplicationContext
            if !ctx.isEmpty {
                self.handleIncoming(ctx)
            }
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isReachable = session.isReachable
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            self.handleIncoming(message)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in
            self.handleIncoming(applicationContext)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in
            self.handleIncoming(userInfo)
        }
    }
}
