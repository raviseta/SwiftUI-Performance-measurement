import Combine
import SwiftUI

// The two stores are identical except for how SwiftUI observes them.
// This is the before/after snippet for the blog post.

// MARK: - Before: ObservableObject

final class LegacyDashboardStore: ObservableObject {
    @Published var workspaceName = "Acme Design Team"
    @Published var projects = ["Onboarding revamp", "Billing v2", "Dark mode polish"]
    @Published var tick = 0

    func startTicking() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(16)) // ~60 Hz
            tick += 1
        }
    }
}

// MARK: - After: @Observable

@Observable
final class DashboardStore {
    var workspaceName = "Acme Design Team"
    var projects = ["Onboarding revamp", "Billing v2", "Dark mode polish"]
    var tick = 0

    func startTicking() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(16)) // ~60 Hz
            tick += 1
        }
    }
}
