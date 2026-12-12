import SwiftUI

@main
struct ShunJiLedgerApp: App {
    @StateObject private var store = LedgerStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .preferredColorScheme(store.appearance.colorScheme)
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var selectedTab = 0
    @State private var showTextSheet = false
    @State private var showImageSheet = false

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selectedTab) {
                LedgerHomeView(
                    onOpenTextRecognition: { showTextSheet = true },
                    onOpenImageRecognition: { showImageSheet = true }
                )
                .tabItem {
                    Label("账单", systemImage: "list.bullet.rectangle.portrait")
                }
                .tag(0)

                StatsView()
                    .tabItem {
                        Label("统计", systemImage: "chart.pie.fill")
                    }
                    .tag(1)

                ShortcutsGuideView()
                    .tabItem {
                        Label("快捷指令", systemImage: "bolt.fill")
                    }
                    .tag(2)

                SettingsView()
                    .tabItem {
                        Label("设置", systemImage: "gearshape.fill")
                    }
                    .tag(3)
            }

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.86), in: Capsule())
                    .shadow(radius: 10)
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(99)
            }
        }
        .animation(.spring(response: 0.3), value: store.toastMessage)
        .sheet(isPresented: $store.showQuickAddSheet, onDismiss: {
            store.editingTransaction = nil
            store.pendingPrefill = nil
        }) {
            QuickAddSheet(
                existing: store.editingTransaction,
                prefill: store.pendingPrefill,
                onSwitchToText: {
                    store.showQuickAddSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { showTextSheet = true }
                },
                onSwitchToImage: {
                    store.showQuickAddSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { showImageSheet = true }
                }
            )
            .environmentObject(store)
        }
        .sheet(isPresented: $showTextSheet) {
            TextRecognitionSheet { parsed in
                showTextSheet = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    store.presentQuickAdd(prefill: parsed)
                }
            }
        }
        .sheet(isPresented: $showImageSheet) {
            ImageRecognitionSheet { parsed in
                showImageSheet = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    store.presentQuickAdd(prefill: parsed)
                }
            }
        }
    }
}
