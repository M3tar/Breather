import SwiftUI

struct RestOverlayView: View {
    @ObservedObject var settingsStore: SettingsStore
    @ObservedObject var session: RestOverlaySession
    @State private var lockFailed = false
    let onSnooze: () -> Void
    let onSkip: () -> Void
    let onRecent: () -> Void

    var body: some View {
        let settings = settingsStore.settings
        let onLock: (() -> Void)? = session.showsLockButton ? { lockScreen() } : nil
        RestOverlayShell(
            session: session,
            actions: .rest(snoozeDuration: settings.snoozeDuration,
                           canSnooze: !settings.strictMode,
                           canSkip: settings.allowSkip && !settings.strictMode,
                           onSnooze: onSnooze, onSkip: onSkip, onRecent: onRecent,
                           onLock: onLock)
        )
        .alert(L.tr("无法锁屏，请按 Control-Command-Q 锁屏。"), isPresented: $lockFailed) {
            Button(L.tr("好")) {}
        }
    }

    private func lockScreen() {
        lockFailed = !ComputerActivityMonitor.requestScreenLock()
    }
}

struct RestOverlayPreviewView: View {
    @ObservedObject var session: RestOverlaySession
    let onClose: () -> Void

    var body: some View {
        RestOverlayShell(session: session,
                         actions: .preview(onClose: onClose))
    }
}
