import SwiftUI

struct ContentView: View {
    @State private var snapshot = DigestStore.load() ?? SampleDigest.snapshot()
    @State private var isRefreshing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                DigestDashboardView(snapshot: snapshot)
                    .padding(16)
            }
            .background(DigestTheme.background.ignoresSafeArea())
            .navigationTitle("Daily Digest")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await refresh() }
                    } label: {
                        if isRefreshing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(isRefreshing)
                }
            }
            .task { await refresh() }
            .refreshable { await refresh() }
        }
    }

    private func refresh() async {
        isRefreshing = true
        await DigestPermissions.request()
        snapshot = await DigestFetcher.shared.refresh()
        isRefreshing = false
    }
}
