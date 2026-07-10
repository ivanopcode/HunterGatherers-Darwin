import Foundation

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

#if canImport(AudioToolbox)
import AudioToolbox
#endif

#if canImport(UserNotifications)
import UserNotifications
#endif

@MainActor
enum TurnFeedbackService {
    enum NotificationAuthorization: Equatable, Sendable {
        case notSupported
        case notDetermined
        case denied
        case authorized
        case provisional
        case ephemeral
    }

    static func notificationAuthorization() async -> NotificationAuthorization {
#if canImport(UserNotifications)
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return map(settings.authorizationStatus)
#else
        return .notSupported
#endif
    }

    static func requestNotificationAuthorizationIfNeeded() async -> NotificationAuthorization {
#if canImport(UserNotifications)
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        guard settings.authorizationStatus == .notDetermined else {
            return map(settings.authorizationStatus)
        }

        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            // Ignore — user can manage permissions in system settings.
        }

        let updatedSettings = await center.notificationSettings()
        return map(updatedSettings.authorizationStatus)
#else
        return .notSupported
#endif
    }

#if canImport(UIKit)
    static func openNotificationSettings() {
        let urlString: String
        if #available(iOS 16.0, *) {
            urlString = UIApplication.openNotificationSettingsURLString
        } else {
            urlString = UIApplication.openSettingsURLString
        }

        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }
#elseif canImport(AppKit)
    static func openNotificationSettings() {
        // Open the Notifications pane of System Settings.
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") else { return }
        NSWorkspace.shared.open(url)
    }
#endif

    static func signalLocalTurnStart(
        hapticsEnabled: Bool,
        soundEnabled: Bool,
        notificationsEnabled: Bool,
        notificationBody: String?
    ) async {
#if canImport(UIKit)
        let appState = UIApplication.shared.applicationState

        if appState == .active {
            if hapticsEnabled {
                playTurnHaptic()
            }
            if soundEnabled {
                playTurnSound()
            }
        }

        if notificationsEnabled {
            await scheduleTurnNotificationIfBackgrounded(appState: appState, body: notificationBody)
        }
#else
        _ = hapticsEnabled
        _ = soundEnabled
        _ = notificationsEnabled
        _ = notificationBody
#endif
    }

#if canImport(UIKit)
    private static func playTurnHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }

    private static func playTurnSound() {
#if canImport(AudioToolbox)
        AudioServicesPlaySystemSound(1104)
#endif
    }

    private static func scheduleTurnNotificationIfBackgrounded(appState: UIApplication.State, body: String?) async {
        guard appState != .active else { return }

#if canImport(UserNotifications)
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let status = settings.authorizationStatus
        guard status == .authorized || status == .provisional || status == .ephemeral else { return }

        let trimmedBody = body?.trimmingCharacters(in: .whitespacesAndNewlines)
        let content = UNMutableNotificationContent()
        content.title = "Your turn"
        content.body = (trimmedBody?.isEmpty == false) ? (trimmedBody ?? "") : "It's your turn in Tundra Clans."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "turn-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
        } catch {
            // Ignore scheduling errors.
        }
#endif
    }
#endif

#if canImport(UserNotifications)
    private static func map(_ status: UNAuthorizationStatus) -> NotificationAuthorization {
        switch status {
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        case .authorized:
            return .authorized
        case .provisional:
            return .provisional
        case .ephemeral:
            return .ephemeral
        @unknown default:
            return .denied
        }
    }
#endif
}
