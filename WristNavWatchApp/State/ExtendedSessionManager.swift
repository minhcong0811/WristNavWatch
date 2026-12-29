import Foundation
import Combine
import WatchKit

/// App-scoped `WKExtendedRuntimeSession` manager so navigation stays alive when wrist drops on Apple Watch SE.
@MainActor
final class ExtendedSessionManager: NSObject, ObservableObject, WKExtendedRuntimeSessionDelegate {
    @Published var isActive: Bool = false
    private var session: WKExtendedRuntimeSession?

    func start() {
        if let existing = session, existing.state == .running || existing.state == .scheduled {
            return
        }
        let newSession = WKExtendedRuntimeSession()
        newSession.delegate = self
        newSession.start()
        self.session = newSession
    }

    func stop() {
        session?.invalidate()
        session = nil
        isActive = false
    }

    nonisolated func extendedRuntimeSessionDidStart(_ extendedRuntimeSession: WKExtendedRuntimeSession) {
        Task { @MainActor in
            self.isActive = true
        }
    }

    nonisolated func extendedRuntimeSessionWillExpire(_ extendedRuntimeSession: WKExtendedRuntimeSession) {
        Task { @MainActor in
            self.isActive = false
        }
    }

    nonisolated func extendedRuntimeSession(
        _ extendedRuntimeSession: WKExtendedRuntimeSession,
        didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason,
        error: Error?
    ) {
        Task { @MainActor in
            self.isActive = false
            self.session = nil
        }
    }
}
