import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var store: WatchStore

    var body: some View {
        TabView {
            NavigationStack {
                List {
                    Section("行情") {
                        ForEach(store.stocks) { stock in
                            StockRow(stock: stock, signal: store.signals[stock.code] ?? "观察中")
                        }
                        Text("更新状态：\(store.lastRefresh)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("自选股")
                .refreshable { await store.refresh() }
            }
            .task { await store.refresh() }
            .tabItem { Label("自选", systemImage: "chart.line.uptrend.xyaxis") }

            Text("提醒记录开发中")
                .tabItem { Label("提醒", systemImage: "bell") }

            Text("设置开发中")
                .tabItem { Label("设置", systemImage: "gear") }
        }
    }
}

struct StockRow: View {
    let stock: WatchStock
    let signal: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(stock.name).font(.headline)
                Spacer()
                Text(stock.price > 0 ? String(format: "%.2f", stock.price) : "--")
                    .font(.title3).bold()
                    .foregroundStyle(stock.change >= 0 ? .red : .green)
            }
            HStack {
                Text(stock.code).foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%+.2f%%", stock.change))
                    .foregroundStyle(stock.change >= 0 ? .red : .green)
            }
            Text(stock.cost > 0
                 ? String(format: "成本 %.3f · 支撑 %.2f · 观察 %.2f · 压力 %.2f",
                          stock.cost, stock.support, stock.watchLine, stock.pressure)
                 : String(format: "支撑 %.2f · 观察 %.2f · 压力 %.2f",
                          stock.support, stock.watchLine, stock.pressure))
                .font(.caption).foregroundStyle(.secondary)
            Text(signal)
                .font(.caption)
                .foregroundStyle(stock.price <= stock.support ? .red : .secondary)
        }
    }
}
