import SwiftUI

// Each card reads exactly one store property. The only difference between the
// two dashboards is the store type, so any difference in render counts comes
// from how SwiftUI observes the store.

// MARK: - Before: ObservableObject

struct LegacyDashboard: View {
    @StateObject private var store = LegacyDashboardStore()

    var body: some View {
        VStack(spacing: 14) {
            LegacyWorkspaceCard(store: store)
            LegacyTickerCard(store: store)
            LegacyProjectsCard(store: store)
        }
        .task { await store.startTicking() }
    }
}

struct LegacyWorkspaceCard: View {
    @ObservedObject var store: LegacyDashboardStore

    var body: some View {
        if PrintChanges.enabled {
            // Prints "LegacyWorkspaceCard: _store changed." on every tick.
            let _ = Self._printChanges()
        }
        let renders = RenderCounter.shared.tick("LegacyWorkspaceCard")
        let _ = Workload.simulate(microseconds: 600)

        WorkspaceCardContent(name: store.workspaceName, renders: renders)
    }
}

struct LegacyTickerCard: View {
    @ObservedObject var store: LegacyDashboardStore

    var body: some View {
        let renders = RenderCounter.shared.tick("LegacyTickerCard")
        TickerCardContent(tick: store.tick, renders: renders)
    }
}

struct LegacyProjectsCard: View {
    @ObservedObject var store: LegacyDashboardStore

    var body: some View {
        let renders = RenderCounter.shared.tick("LegacyProjectsCard")
        let _ = Workload.simulate(microseconds: 900)

        ProjectsCardContent(projects: store.projects, renders: renders)
    }
}

// MARK: - After: @Observable

struct ObservableDashboard: View {
    @State private var store = DashboardStore()

    var body: some View {
        VStack(spacing: 14) {
            WorkspaceCard(store: store)
            TickerCard(store: store)
            ProjectsCard(store: store)
        }
        .task { await store.startTicking() }
    }
}

struct WorkspaceCard: View {
    let store: DashboardStore

    var body: some View {
        let renders = RenderCounter.shared.tick("WorkspaceCard")
        let _ = Workload.simulate(microseconds: 600)

        WorkspaceCardContent(name: store.workspaceName, renders: renders)
    }
}

struct TickerCard: View {
    let store: DashboardStore

    var body: some View {
        let renders = RenderCounter.shared.tick("TickerCard")
        TickerCardContent(tick: store.tick, renders: renders)
    }
}

struct ProjectsCard: View {
    let store: DashboardStore

    var body: some View {
        let renders = RenderCounter.shared.tick("ProjectsCard")
        let _ = Workload.simulate(microseconds: 900)

        ProjectsCardContent(projects: store.projects, renders: renders)
    }
}

// MARK: - Shared presentation (plain values in, so both modes look identical)

private struct WorkspaceCardContent: View {
    let name: String
    let renders: Int

    var body: some View {
        CardShell(title: "Workspace", reads: "workspaceName", systemImage: "person.3.fill", tint: .indigo, renders: renders) {
            Text(name)
                .font(.title3.weight(.semibold))
        }
    }
}

private struct TickerCardContent: View {
    let tick: Int
    let renders: Int

    var body: some View {
        CardShell(title: "Ticker", reads: "tick", systemImage: "timer", tint: .blue, renders: renders, expectsUpdates: true) {
            Text(tick, format: .number)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
    }
}

private struct ProjectsCardContent: View {
    let projects: [String]
    let renders: Int

    var body: some View {
        CardShell(title: "Projects", reads: "projects", systemImage: "folder.fill", tint: .teal, renders: renders) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(projects, id: \.self) { project in
                    Text(project)
                        .font(.subheadline)
                }
            }
        }
    }
}

private struct CardShell<Content: View>: View {
    let title: String
    let reads: String
    let systemImage: String
    let tint: Color
    let renders: Int
    var expectsUpdates = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(tint.gradient, in: .rect(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text("reads \(Text(reads).font(.caption.monospaced()))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                RenderBadge(count: renders, isExpected: expectsUpdates)
            }

            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    }
}

/// "N×" render count. Green while a card has rendered once, red when it
/// re-renders without needing to, blue when re-rendering is expected (the ticker).
private struct RenderBadge: View {
    let count: Int
    let isExpected: Bool

    private var tint: Color {
        if count <= 1 { return .green }
        return isExpected ? .blue : .red
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: count <= 1 ? "checkmark" : "arrow.triangle.2.circlepath")
            Text("\(count)×")
                .monospacedDigit()
        }
        .font(.caption.weight(.bold))
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12), in: .capsule)
    }
}
