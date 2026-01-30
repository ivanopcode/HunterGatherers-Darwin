import Foundation

#if canImport(UIKit)
import UIKit
#endif

#if canImport(AudioToolbox)
import AudioToolbox
#endif

#if canImport(UserNotifications)
import UserNotifications
#endif

@MainActor
enum TurnFeedbackService {
    private static let didRequestNotificationsKey = "turnFeedback.didRequestNotifications"

    static func requestNotificationPermissionIfNeeded(isEnabled: Bool) async {
        guard isEnabled else { return }

#if canImport(UserNotifications)
        guard !UserDefaults.standard.bool(forKey: didRequestNotificationsKey) else { return }

        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            // Ignore — user can manage permissions in system settings.
        }

        UserDefaults.standard.set(true, forKey: didRequestNotificationsKey)
#endif
    }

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
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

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
}
