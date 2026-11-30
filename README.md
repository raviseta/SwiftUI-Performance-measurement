# Redraw Lab: why my SwiftUI view re-renders when nothing changed

A one-screen demo for a blog post on finding wasted SwiftUI redraws with Xcode Instruments. It's inspired by Antoine van der Lee's [SwiftUI Performance: Find Redraws in Xcode Instruments](https://www.avanderlee.com/swiftui/swiftui-performance-xcode-instruments/).

It shows **one** issue: a store observed with `ObservableObject` re-renders every view that holds it, even views that never read the property that changed. Switching the store to `@Observable` fixes it.

Requires Xcode 26 or later and iOS 26 or later. No dependencies.

## The setup

One store, three properties, three cards. Each card reads exactly one property:

| Card | Reads |
|------|-------|
| Workspace | `workspaceName` |
| Ticker | `tick` (changes about 60 times a second) |
| Projects | `projects` |

Only `tick` ever changes. Each card shows how many times its body has run, so you can see the answer without opening Instruments.

## The problem: `ObservableObject`

```swift
final class LegacyDashboardStore: ObservableObject {
    @Published var workspaceName = "Acme Design Team"
    @Published var projects = ["Onboarding revamp", "Billing v2", "Dark mode polish"]
    @Published var tick = 0
}

struct LegacyWorkspaceCard: View {
    @ObservedObject var store: LegacyDashboardStore

    var body: some View {
        Text(store.workspaceName) // never reads `tick`…
    }
}
```

Every `@Published` change fires the store's single `objectWillChange` publisher. SwiftUI only knows that *the store* changed, not *which property*. So every view holding the store runs its body again: about 60 times a second for all three cards, including the two that never read `tick`.

## The fix: `@Observable`

```swift
@Observable
final class DashboardStore {
    var workspaceName = "Acme Design Team"
    var projects = ["Onboarding revamp", "Billing v2", "Dark mode polish"]
    var tick = 0
}

struct WorkspaceCard: View {
    let store: DashboardStore

    var body: some View {
        Text(store.workspaceName) // only depends on workspaceName
    }
}
```

With `@Observable`, SwiftUI records which properties each body reads. A change to `tick` only invalidates the Ticker card. Workspace and Projects render once and stay at **1×**.

| | Workspace | Ticker | Projects |
|---|---|---|---|
| `ObservableObject` | re-renders ~60×/s 🔴 | re-renders ~60×/s | re-renders ~60×/s 🔴 |
| `@Observable` | 1× ✅ | re-renders ~60×/s (expected) | 1× ✅ |

## Confirming it in Instruments

1. **Profile a Release build.** Press **⌘I** and choose the **SwiftUI** template. The shared scheme profiles in Release; Debug builds distort timings. In the trace, the Module column should say `RedrawLab`, not `RedrawLab.debug.dylib`. If it says the latter, Instruments attached to an app started with ⌘R; quit it and use ⌘I instead. Use a real device for timings if you can.
2. **Record one interaction.** Leave `ObservableObject` selected for about 6 seconds, tap `@Observable`, wait another 6 seconds, then stop. One trace now holds both the before and the after.
3. **Read the timeline.** The **Long View Body Updates** lane is busy until the switch and empty after it.

   ![Instruments timeline: the Long View Body Updates lane is busy with ObservableObject and goes empty after switching to @Observable](https://github.com/user-attachments/assets/dbc44f67-0932-47d1-b0ad-2f0f45668afc)

   *Each tick, `LegacyWorkspaceCard` (~0.6 ms) and `LegacyProjectsCard` (~0.9 ms) re-run their bodies, though neither reads `tick`. After the switch to `@Observable` (dashed line), the Long View Body Updates lane goes empty.*

4. **Compare the views.** Select a range on **View Body Updates** and open the table (**⌘4**).
   - Before the switch, `LegacyWorkspaceCard` and `LegacyProjectsCard` run on every tick, though neither reads `tick`.
   - After it, only the ticker's views appear.
5. **Ask why.** Read the **Root Causes** column.
   - With `ObservableObject` it's an anonymous `<transaction>`: SwiftUI only knows the store changed.
   - With `@Observable` it names the store, for example `@Observable DashboardStore.(Int)`. Release builds show the property's type instead of its name; Debug builds show `.tick`.

### Measured (Release build, one tick)

| | `ObservableObject` | `@Observable` |
|---|---|---|
| Views whose body runs | 13 (dashboard + all three cards and their children) | 4 (ticker card and its children) |
| `WorkspaceCard` body | ~615 µs | not run |
| `ProjectsCard` body | ~915 µs | not run |
| Ticker card body | ~13 µs | ~40 µs |
| Root cause | `<transaction>` | `@Observable DashboardStore.(Int)` |

Your numbers will differ by device. The Workspace and Projects cards' 0.6 ms and 0.9 ms are deliberate: their bodies call `Workload.simulate`, a busy-wait that stands in for real layout, formatting or image work. That makes the wasted re-renders big enough to see as time, not just as counts. The ticker's ~13 µs vs ~40 µs is run-to-run noise at that scale, not an effect of the fix.

### Bonus: `Self._printChanges()`

In **Product → Scheme → Edit Scheme → Run → Arguments**, tick `-printChanges YES` and run a Debug build (⌘R). With `ObservableObject` selected, the console prints `LegacyWorkspaceCard: _store changed.` on every tick, even though the card never reads `tick`.

## Project layout

```
RedrawLab/
├── RedrawLabApp.swift
├── ContentView.swift       the screen: header, switch, cards, explanation
├── Stores.swift            ObservableObject store vs @Observable store
├── Dashboards.swift        the three cards for each store, and the render badge
└── Instrumentation.swift   render counter and simulated work
```
