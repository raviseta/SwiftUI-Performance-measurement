import SwiftUI

/// One screen, one issue: a store with three properties, three cards that each
/// read one of them, and a `tick` that changes 60 times a second.
///
/// Every card shows how many times its body has run. With `ObservableObject`
/// all three counters climb; with `@Observable` only the ticker's does.
struct ContentView: View {
    @State private var kind: StoreKind = .observableObject

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header

                Picker("Store type", selection: Binding(
                    get: { kind },
                    set: { newKind in
                        // Clear counts before the new cards render for the first time.
                        RenderCounter.shared.reset()
                        kind = newKind
                    }
                )) {
                    ForEach(StoreKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)

                Group {
                    switch kind {
                    case .observableObject: LegacyDashboard()
                    case .observable: ObservableDashboard()
                    }
                }
                .id(kind) // fresh store and fresh counts per mode

                ExplanationCard(kind: kind)
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .animation(.snappy, value: kind)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Redraw Lab")
                .font(.largeTitle.bold())
            Text("Only `tick` changes. Which views re-render?")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }
}

enum StoreKind: String, CaseIterable, Identifiable {
    case observableObject
    case observable

    var id: Self { self }

    var title: String {
        switch self {
        case .observableObject: "ObservableObject"
        case .observable: "@Observable"
        }
    }
}

private struct ExplanationCard: View {
    let kind: StoreKind

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: kind == .observableObject ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(kind == .observableObject ? .orange : .green)

            VStack(alignment: .leading, spacing: 6) {
                Text(kind == .observableObject ? "Every view re-renders" : "Only the ticker re-renders")
                    .font(.headline)
                Text(kind == .observableObject
                     ? "`ObservableObject` sends one `objectWillChange` for the whole store. Every view that holds the store runs its body again, even the two that never read `tick`."
                     : "`@Observable` tracks which properties each body reads. Only the ticker reads `tick`, so the other two cards render once and stay put.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            (kind == .observableObject ? Color.orange : Color.green).opacity(0.1),
            in: .rect(cornerRadius: 20)
        )
    }
}

#Preview {
    ContentView()
}
