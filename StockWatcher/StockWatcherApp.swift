import SwiftUI

@main
struct StockWatcherApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct Stock: Identifiable {
    let id = UUID()
    var code: String
    var name: String
    var price: Double
    var change: Double
    var signal: String
    var reason: String
}

struct ContentView: View {
    @State private var market = "震荡偏弱"
    @State private var lastUpdate = "等待更新"
    @State private var stocks: [Stock] = [
        Stock(code: "300058", name: "蓝色光标", price: 11.30, change: -3.42, signal: "不追涨", reason: "大盘偏弱，短线资金流出"),
        Stock(code: "301717", name: "超纯材料", price: 250.30, change: -0.62, signal: "暂不加仓", reason: "观察成本线和成交量变化"),
        Stock(code: "300063", name: "天龙集团", price: 7.14, change: 0.00, signal: "观察", reason: "等待放量和趋势确认")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    marketCard
                    Text("自选股").font(.title3.bold()).padding(.top, 4)
                    ForEach(stocks) { stock in stockCard(stock) }
                    newsCard
                    Text("提示仅依据公开行情和预设规则生成，不自动交易，也不保证盈利。")
                        .font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4)
                }.padding()
            }
            .navigationTitle("盯盘助手")
            .toolbar { Button("刷新") { refresh() } }
        }
    }

    var marketCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日市场").font(.headline)
            HStack { Text(market).font(.largeTitle.bold()).foregroundStyle(.orange); Spacer(); Text("刚刚更新").font(.caption).foregroundStyle(.secondary) }
            Text("买入信号谨慎，优先控制风险").foregroundStyle(.secondary)
            Divider()
            HStack { Text("上证指数  3,554.24"); Spacer(); Text("+0.02%").foregroundStyle(.red) }
            HStack { Text("成交额 5,084.90亿"); Spacer(); Text("上涨2315 · 下跌2756").foregroundStyle(.secondary) }
        }.padding().background(.background).clipShape(RoundedRectangle(cornerRadius: 18)).shadow(color: .black.opacity(0.06), radius: 5)
    }

    func stockCard(_ stock: Stock) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { VStack(alignment: .leading) { Text("\(stock.name)  \(stock.code)").font(.headline); Text("现价 \(stock.price, specifier: "%.2f")").font(.title2.bold()) }; Spacer(); Text("\(stock.change >= 0 ? "+" : "")\(stock.change, specifier: "%.2f")%").foregroundStyle(stock.change >= 0 ? .red : .green).font(.title3.bold()) }
            Text(stock.signal).font(.headline).foregroundStyle(.orange)
            Text("依据：\(stock.reason)").font(.subheadline).foregroundStyle(.secondary)
        }.padding().background(.background).clipShape(RoundedRectangle(cornerRadius: 18)).shadow(color: .black.opacity(0.06), radius: 5)
    }

    var newsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("消息与公告").font(.headline)
            Text("• 工信部继续推进国产算力适配和智算集群建设").font(.subheadline)
            Text("• 题材股波动较大，消息需要结合成交量和业绩确认").font(.subheadline)
            Text(lastUpdate).font(.caption).foregroundStyle(.secondary)
        }.padding().background(.background).clipShape(RoundedRectangle(cornerRadius: 18)).shadow(color: .black.opacity(0.06), radius: 5)
    }

    func refresh() { lastUpdate = "最近刷新：" + Date().formatted(date: .omitted, time: .shortened) }
}
