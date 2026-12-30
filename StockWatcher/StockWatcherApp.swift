import SwiftUI

@main
struct StockWatcherApp: App {
    @StateObject private var store = WatchStore()
    var body: some Scene { WindowGroup { MainTabView().environmentObject(store) } }
}
