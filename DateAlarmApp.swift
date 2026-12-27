import SwiftUI
import UserNotifications

@main
struct DateAlarmApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = AlarmStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onAppear {
                    appDelegate.store = store
                    NotificationManager.shared.configureCategories()
                    NotificationManager.shared.requestAuthorization()
                }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    weak var store: AlarmStore?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        let actionId = response.actionIdentifier
        if let idString = userInfo["alarmID"] as? String,
           let id = UUID(uuidString: idString) {
            let snoozeMinutes = userInfo["snoozeMinutes"] as? Int ?? 10
            let targetStore = self.store
            Task { @MainActor in
                switch actionId {
                case NotificationManager.snoozeActionIdentifier:
                    targetStore?.snooze(id: id, minutes: snoozeMinutes)
                case NotificationManager.dismissActionIdentifier:
                    targetStore?.markCompleted(id: id)
                default:
                    break
                }
            }
        }
        completionHandler()
    }
}
