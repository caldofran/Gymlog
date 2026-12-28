import Foundation
import UserNotifications

@MainActor
final class RestNotifications: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private let identifier = "rest-timer"
    private var desiredEnd: Date?
    private var syncTask: Task<Void, Never>?

    override init() {
        super.init()
        center.delegate = self
    }

    func synchronize(endingAt end: Date?) {
        desiredEnd = end
        guard syncTask == nil else { return }
        syncTask = Task {
            var updatedEnd: Date?
            repeat {
                updatedEnd = desiredEnd
                await updateNotification(endingAt: updatedEnd)
            } while updatedEnd != desiredEnd
            syncTask = nil
        }
    }

    private func updateNotification(endingAt end: Date?) async {
        guard let end, end > .now else {
            cancelPendingNotification()
            return
        }

        let settings = await center.notificationSettings()
        guard desiredEnd == end else { return }
        if settings.authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }

        let status = await center.notificationSettings().authorizationStatus
        guard desiredEnd == end else { return }
        let seconds = end.timeIntervalSinceNow
        guard seconds > 0, status == .authorized || status == .provisional || status == .ephemeral else {
            cancelPendingNotification()
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Descanso terminado"
        content.body = "Puedes empezar la siguiente serie."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        do {
            try await center.add(request)
        } catch {
            cancelPendingNotification()
        }
    }

    private func cancelPendingNotification() {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
