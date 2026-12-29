import Foundation
import WatchConnectivity
import Combine

@MainActor
final class PhoneConnectivityManager: NSObject, ObservableObject {
    @Published var isSupported: Bool = WCSession.isSupported()
    @Published var isPaired: Bool = false
    @Published var isWatchAppInstalled: Bool = false
    @Published var isReachable: Bool = false
    @Published var latestWatchMetrics: LiveMetrics?

    var onCommandReceived: ((WatchCommand) -> Void)?

    private var session: WCSession? {
        WCSession.isSupported() ? WCSession.default : nil
    }

    private var lastContext: [String: Any] = [:]

    override init() {
        super.init()
        if let session = session {
            session.delegate = self
            session.activate()
            refreshSessionFlags(session)
        }
    }

    func connectionStatusKey() -> String {
        if !isSupported || !isPaired {
            return "watch_disconnected"
        }
        if !isWatchAppInstalled {
            return "watch_not_installed"
        }
        return isReachable ? "watch_connected" : "watch_paired_bg"
    }

    private func refreshSessionFlags(_ session: WCSession) {
        isPaired = session.isPaired
        isWatchAppInstalled = session.isWatchAppInstalled
        isReachable = session.isReachable
    }

    private func sendPayload(key: String, data: Data, updateContext: Bool = true, liveMessage: Bool = true) {
        guard let session = session, session.activationState == .activated, session.isPaired else { return }

        if updateContext {
            lastContext[key] = data
            try? session.updateApplicationContext(lastContext)
        }

        if liveMessage && session.isReachable {
            session.sendMessage([key: data], replyHandler: nil, errorHandler: nil)
        }
    }

    func sendSnapshot(_ snapshot: NavigationSnapshot) {
        guard let data = WatchConnectivityCodec.encode(snapshot) else { return }
        sendPayload(key: WatchConnectivityCodec.Keys.snapshot, data: data, updateContext: true, liveMessage: true)
    }

    func sendRoute(_ payload: RoutePayload) {
        guard let data = WatchConnectivityCodec.encode(payload) else { return }
        sendPayload(key: WatchConnectivityCodec.Keys.route, data: data, updateContext: true, liveMessage: true)
    }

    func sendSettings(display: DisplaySettings, haptic: HapticSettings) {
        if let dData = WatchConnectivityCodec.encode(display) {
            lastContext[WatchConnectivityCodec.Keys.displaySettings] = dData
        }
        if let hData = WatchConnectivityCodec.encode(haptic) {
            lastContext[WatchConnectivityCodec.Keys.hapticSettings] = hData
        }
        guard let session = session, session.activationState == .activated, session.isPaired else { return }
        try? session.updateApplicationContext(lastContext)
        if session.isReachable {
            var msg: [String: Any] = [:]
            if let dData = lastContext[WatchConnectivityCodec.Keys.displaySettings] {
                msg[WatchConnectivityCodec.Keys.displaySettings] = dData
            }
            if let hData = lastContext[WatchConnectivityCodec.Keys.hapticSettings] {
                msg[WatchConnectivityCodec.Keys.hapticSettings] = hData
            }
            if !msg.isEmpty {
                session.sendMessage(msg, replyHandler: nil, errorHandler: nil)
            }
        }
    }

    func sendCommand(_ command: WatchCommand) {
        guard let data = WatchConnectivityCodec.encode(command) else { return }
        guard let session = session, session.activationState == .activated, session.isPaired else { return }
        if session.isReachable {
            session.sendMessage([WatchConnectivityCodec.Keys.command: data], replyHandler: nil, errorHandler: nil)
        } else {
            session.transferUserInfo([WatchConnectivityCodec.Keys.command: data])
        }
    }

    func sendRecentPlaces(_ places: [SavedPlace]) {
        guard let data = WatchConnectivityCodec.encode(Array(places.prefix(8))) else { return }
        sendPayload(key: WatchConnectivityCodec.Keys.recentPlaces, data: data, updateContext: true, liveMessage: false)
    }

    private func handleIncoming(_ payload: [String: Any]) {
        if let metrics = WatchConnectivityCodec.decode(LiveMetrics.self, from: payload, key: WatchConnectivityCodec.Keys.liveMetrics) {
            latestWatchMetrics = metrics
        }
        if let command = WatchConnectivityCodec.decode(WatchCommand.self, from: payload, key: WatchConnectivityCodec.Keys.command) {
            onCommandReceived?(command)
        }
    }
}

extension PhoneConnectivityManager: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.refreshSessionFlags(session)
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {
        Task { @MainActor in
            self.refreshSessionFlags(session)
        }
    }

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
        Task { @MainActor in
            self.refreshSessionFlags(session)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.refreshSessionFlags(session)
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
