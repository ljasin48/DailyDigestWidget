import SwiftUI
import EventKit

@main
struct DailyDigestApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

enum DigestPermissions {
    static func request() async {
        let store = EKEventStore()
        if #available(iOS 17.0, *) {
            _ = try? await store.requestFullAccessToEvents()
            _ = try? await store.requestFullAccessToReminders()
        } else {
            _ = try? await store.requestAccess(to: .event)
            _ = try? await store.requestAccess(to: .reminder)
        }
        await MainActor.run {
            DigestLocationProvider.shared.requestPermission()
        }
        _ = await DigestLocationProvider.shared.currentPlace()
    }
}
