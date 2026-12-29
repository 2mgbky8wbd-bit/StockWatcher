import SwiftUI
import Combine
import UserNotifications

// MARK: - Data model

struct WatchStock: Identifiable, Codable, Equatable {
    var id: String { code }
    var code: String
    var name: String
    var price: Double
    var changePercent: Double
    var upperAlert: Double
    var lowerAlert: Double
    var note: String

    var signal: String {
        if changePercent >= upperAlert { return "达到上涨提醒" }
        if changePercent <= lowerAlert { return "达到下跌提醒" }
        if changePercent >= 5 { return "短线波动较大，勿追涨" }
        if changePercent <= -5 { return "跌幅较大，检查风险" }
        return "观察"
    }

    var signalColor: Color {
        if changePercent >= upperAlert || changePercent >= 5 { return .red }
        if changePercent <= lowerAlert || changePercent <= -5 { return .green }
        return .orange
    }
}

struct SignalRecord: Identifiable, Codable {
    var id = UUID()
    var time: Date
    var code: String
    var name: String
    var title: String
    var detail: String
}

@MainActor
final class WatchStore: ObservableObject {
    @Published var stocks: [WatchStock] = [] { didSet { saveStocks() } }
    @Published var records: [SignalRecord] = [] { didSet { saveRecords() } }
    @Published var lastRefresh: Date?
    @Published var apiBaseURL: String = UserDefaults.standard.string(forKey: "apiBaseURL") ?? ""

    private let stocksKey = "watchStocks_v2"
    private let recordsKey = "signalRecords_v2"
    private var previousSignals: [String: String] = [:]

    init() {
        if let data = UserDefaults.standard.data(forKey: stocksKey),
           let saved = try? JSONDecoder().decode([WatchStock].self, from: data) {
            stocks = saved
        } else {
            // 示例数据：未接入真实行情前仅用于体验界面。
            stocks = [
                WatchStock(code: "300058", name: "蓝色光标", price: 11.30, changePercent: -1.2, upperAlert: 3, lowerAlert: -3, note: "AI营销、出海营销"),
                WatchStock(code: "300063", name: "天龙集团", price: 7.14, changePercent: 0.8, upperAlert: 3, lowerAlert: -3, note: "数字营销"),
                WatchStock(code: "002400", name: "省广集团", price: 8.20, changePercent: -0.6, upperAlert: 3, lowerAlert: -3, note: "广告营销、出海"),
                WatchStock(code: "301717", name: "超纯材料", price: 250.30, changePercent: -0.62, upperAlert: 3, lowerAlert: -3, note: "半导体材料")
            ]
        }
        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let saved = try? JSONDecoder().decode([SignalRecord].self, from: data) {
            records = saved
        }
    }

    private func saveStocks() {
        if let data = try? JSONEncoder().encode(stocks) {
            UserDefaults.standard.set(data, forKey: stocksKey)
        }
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: recordsKey)
        }
    }

    func addStock(code: String, name: String, price: Double, up: Double, down: Double) {
        guard !code.isEmpty, !name.isEmpty, price > 0,
              !stocks.contains(where: { $0.code == code }) else { return }
        stocks.append(WatchStock(code: code, name: name, price: price,
                                 changePercent: 0, upperAlert: abs(up),
                                 lowerAlert: -abs(down), note: "自定义自选股"))
    }

    func removeStock(_ stock: WatchStock) {
        stocks.removeAll { $0.code == stock.code }
    }

    func updateThresholds(for stock: WatchStock, up: Double, down: Double) {
        guard let index = stocks.firstIndex(where: { $0.code == stock.code }) else { return }
        stocks[index].upperAlert = abs(up)
        stocks[index].lowerAlert = -abs(down)
    }

    // 当前版本使用示例行情。接入服务器后，将此处替换为真实行情 API。
    func refreshDemoData() {
        lastRefresh = Date()
        for stock in stocks {
            let title: String
            let detail: String
            if stock.changePercent >= stock.upperAlert {
                title = "触发上涨幅度提醒"
                detail = "\(stock.name) 涨幅 \(String(format: "%.2f", stock.changePercent))%，达到你设置的 +\(String(format: "%.1f", stock.upperAlert))% 提醒线。"
            } else if stock.changePercent <= stock.lowerAlert {
                title = "触发下跌幅度提醒"
                detail = "\(stock.name) 跌幅 \(String(format: "%.2f", stock.changePercent))%，达到你设置的 \(String(format: "%.1f", stock.lowerAlert))% 提醒线。"
            } else {
                continue
            }
            let key = "\(stock.code)-\(title)"
            if previousSignals[key] == nil {
                let record = SignalRecord(time: Date(), code: stock.code, name: stock.name, title: title, detail: detail)
                records.insert(record, at: 0)
                LocalAlert.notify(title: "\(stock.name)：\(title)", body: detail)
                previousSignals[key] = "sent"
            }
        }
    }

    func clearRecords() { records.removeAll() }

    func saveAPIURL() {
        apiBaseURL = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(apiBaseURL, forKey: "apiBaseURL")
    }
}

enum LocalAlert {
    static func requestPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    static func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString,
                                            content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - App

@main
struct StockWatcherApp: App {
    @StateObject private var store = WatchStore()
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView().tabItem { Label("首页", systemImage: "chart.xyaxis.line") }
            WatchlistView().tabItem { Label("自选", systemImage: "star") }
            SignalsView().tabItem { Label("信号", systemImage: "bell.badge") }
            NewsView().tabItem { Label("消息", systemImage: "newspaper") }
            SettingsView().tabItem { Label("设置", systemImage: "gearshape") }
        }
        .tint(Color(red: 0.12, green: 0.35, blue: 0.78))
    }
}

// MARK: - Reusable UI

struct Panel<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.045), radius: 7, y: 3)
    }
}

struct DashboardView: View {
    @EnvironmentObject private var store: WatchStore
    private var weakCount: Int { store.stocks.filter { $0.changePercent < 0 }.count }
    private var strongCount: Int { store.stocks.filter { $0.changePercent > 0 }.count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Panel(title: "市场环境") {
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("行情源状态").font(.caption).foregroundStyle(.secondary)
                                Text("演示数据").font(.title2.bold()).foregroundStyle(.orange)
                            }
                            Spacer()
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 30)).foregroundStyle(.blue)
                        }
                        Divider()
                        HStack {
                            metric("自选上涨", "\(strongCount)", .red)
                            Spacer()
                            metric("自选下跌", "\(weakCount)", .green)
                            Spacer()
                            metric("自选数量", "\(store.stocks.count)", .primary)
                        }
                        Text("尚未连接真实行情接口；此页数据不可用于实际交易决策。")
                            .font(.caption).foregroundStyle(.secondary)
                    }

                    Panel(title: "今日操作提示") {
                        Label("先观察，不因盘中拉升追买", systemImage: "eye")
                            .font(.subheadline.bold()).foregroundStyle(.orange)
                        Text("提示由本地预设规则生成。真实大盘广度、成交额和行业强弱需要接入行情服务后才能计算。")
                            .font(.caption).foregroundStyle(.secondary)
                    }

                    Panel(title: "重点自选") {
                        ForEach(store.stocks.prefix(4)) { stock in
                            StockRow(stock: stock)
                            if stock.code != store.stocks.prefix(4).last?.code { Divider() }
                        }
                        NavigationLink("查看全部自选股") { WatchlistView() }
                            .font(.subheadline)
                    }

                    Panel(title: "最近提醒") {
                        if let record = store.records.first {
                            Text(record.title).font(.subheadline.bold())
                            Text(record.detail).font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("暂无提醒。设置涨跌幅阈值后，触发时会在应用内记录。")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("盯盘助手")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { store.refreshDemoData() } label: { Image(systemName: "arrow.clockwise") }
                }
            }
        }
    }

    private func metric(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.bold()).foregroundStyle(color)
        }
    }
}

struct StockRow: View {
    let stock: WatchStock
    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(stock.name).font(.subheadline.bold())
                Text(stock.code).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(String(format: "%.2f", stock.price)).font(.subheadline.bold())
                Text(String(format: "%+.2f%%", stock.changePercent))
                    .font(.caption.bold()).foregroundStyle(stock.changePercent >= 0 ? .red : .green)
            }
            Text(stock.signal).font(.caption2.bold()).foregroundStyle(stock.signalColor)
                .padding(.horizontal, 8).padding(.vertical, 5)
                .background(stock.signalColor.opacity(0.10))
                .clipShape(Capsule())
        }
    }
}

// MARK: - Watchlist

struct WatchlistView: View {
    @EnvironmentObject private var store: WatchStore
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            List {
                Section("我的自选股") {
                    ForEach(store.stocks) { stock in
                        NavigationLink {
                            StockDetailView(stockCode: stock.code)
                        } label: {
                            StockRow(stock: stock)
                        }
                    }
                    .onDelete { offsets in
                        let items = offsets.map { store.stocks[$0] }
                        items.forEach { store.removeStock($0) }
                    }
                }
                Section {
                    Text("左滑可以删除；点开股票可以调整提醒阈值。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("自选股")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                }
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
            }
            .sheet(isPresented: $showingAdd) { AddStockView() }
        }
    }
}

struct AddStockView: View {
    @EnvironmentObject private var store: WatchStore
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var name = ""
    @State private var price = ""
    @State private var up = "3"
    @State private var down = "3"

    var body: some View {
        NavigationStack {
            Form {
                Section("股票信息") {
                    TextField("股票代码，例如 300058", text: $code).keyboardType(.numberPad)
                    TextField("股票名称", text: $name)
                    TextField("参考价格（演示值）", text: $price).keyboardType(.decimalPad)
                }
                Section("提醒阈值") {
                    TextField("上涨提醒百分比，例如 3", text: $up).keyboardType(.decimalPad)
                    TextField("下跌提醒百分比，例如 3", text: $down).keyboardType(.decimalPad)
                }
                Section {
                    Text("当前添加的是自选信息；价格为手动参考值，不会自动查询实时行情。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("添加自选股")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.addStock(code: code.trimmingCharacters(in: .whitespaces),
                                       name: name.trimmingCharacters(in: .whitespaces),
                                       price: Double(price) ?? 0,
                                       up: Double(up) ?? 3, down: Double(down) ?? 3)
                        dismiss()
                    }
                    .disabled(code.isEmpty || name.isEmpty || (Double(price) ?? 0) <= 0)
                }
            }
        }
    }
}

struct StockDetailView: View {
    @EnvironmentObject private var store: WatchStore
    let stockCode: String
    @State private var up = "3"
    @State private var down = "3"

    private var stock: WatchStock? { store.stocks.first { $0.code == stockCode } }

    var body: some View {
        Form {
            if let stock {
                Section("股票") {
                    LabeledContent("名称", value: stock.name)
                    LabeledContent("代码", value: stock.code)
                    LabeledContent("当前参考价", value: String(format: "%.2f", stock.price))
                    LabeledContent("当前演示涨跌幅", value: String(format: "%+.2f%%", stock.changePercent))
                }
                Section("涨跌幅提醒") {
                    TextField("上涨提醒（%）", text: $up).keyboardType(.decimalPad)
                    TextField("下跌提醒（%）", text: $down).keyboardType(.decimalPad)
                    Button("保存提醒条件") {
                        store.updateThresholds(for: stock, up: Double(up) ?? 3, down: Double(down) ?? 3)
                    }
                }
                Section("规则说明") {
                    Text("达到你设置的涨跌幅阈值时，应用刷新检查后会生成记录并尝试发送本地通知。iOS不会保证应用被系统挂起时持续运行。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Text("该股票已从自选列表移除。")
            }
        }
        .navigationTitle(stock?.name ?? "股票详情")
        .onAppear {
            if let stock {
                up = String(format: "%.1f", stock.upperAlert)
                down = String(format: "%.1f", abs(stock.lowerAlert))
            }
        }
    }
}

// MARK: - Signals

struct SignalsView: View {
    @EnvironmentObject private var store: WatchStore
    var body: some View {
        NavigationStack {
            List {
                Section("当前规则信号") {
                    ForEach(store.stocks) { stock in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text("\(stock.name)（\(stock.code)）").font(.subheadline.bold())
                                Spacer()
                                Text(stock.signal).font(.caption.bold()).foregroundStyle(stock.signalColor)
                            }
                            Text("演示涨跌幅：\(String(format: "%+.2f%%", stock.changePercent))；提醒线：+\(String(format: "%.1f", stock.upperAlert))% / \(String(format: "%.1f", stock.lowerAlert))%")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("规则提示不等于买卖指令；需结合真实行情、公告和个人风险判断。")
                                .font(.caption2).foregroundStyle(.secondary)
                        }.padding(.vertical, 4)
                    }
                }
                Section("提醒历史") {
                    if store.records.isEmpty {
                        Text("暂无触发记录").foregroundStyle(.secondary)
                    } else {
                        ForEach(store.records) { record in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(record.name)：\(record.title)").font(.subheadline.bold())
                                Text(record.detail).font(.caption).foregroundStyle(.secondary)
                                Text(record.time.formatted(date: .numeric, time: .shortened))
                                    .font(.caption2).foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("信号中心")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("清空") { store.clearRecords() }
                }
            }
        }
    }
}

// MARK: - News

struct NewsView: View {
    private let categories = ["政策与宏观", "行业动态", "公司公告", "财报与业绩", "风险提示"]
    var body: some View {
        NavigationStack {
            List {
                Section("消息订阅") {
                    ForEach(categories, id: \.self) { item in
                        Label(item, systemImage: "newspaper")
                    }
                }
                Section("接入状态") {
                    Label("新闻接口尚未配置", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                    Text("这里预留政策新闻、交易所公告、公司公告、业绩预告、减持回购、解禁和行业消息。接入服务器后才会显示真实内容。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("消息分析规则") {
                    Text("每条消息应显示来源、发布时间、涉及公司、利好/利空方向及影响判断；未经核实的传闻不生成交易信号。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("消息中心")
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject private var store: WatchStore
    @State private var permissionText = "尚未请求通知权限"
    @State private var refreshSeconds = "30"

    var body: some View {
        NavigationStack {
            Form {
                Section("行情与服务器") {
                    TextField("服务器 API 地址（https://...）", text: $store.apiBaseURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    Button("保存服务器地址") { store.saveAPIURL() }
                    Text("目前还没有约定服务器 API 数据格式，保存地址不会自动接入行情。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("提醒设置") {
                    HStack {
                        Text("刷新间隔")
                        Spacer()
                        TextField("秒", text: $refreshSeconds)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 70)
                        Text("秒").foregroundStyle(.secondary)
                    }
                    Button("开启系统通知") {
                        LocalAlert.requestPermission { granted in
                            permissionText = granted ? "通知权限已允许" : "通知权限未允许"
                        }
                    }
                    Text(permissionText).font(.caption).foregroundStyle(.secondary)
                }
                Section("功能状态") {
                    statusRow("自选股管理", "已实现")
                    statusRow("本地涨跌幅规则", "已实现（需刷新检查）")
                    statusRow("提醒历史", "已实现")
                    statusRow("真实实时行情", "待接入服务器")
                    statusRow("新闻与公告抓取", "待接入服务器")
                    statusRow("锁屏远程推送", "待配置 APNs 与服务器")
                    statusRow("后台持续监控", "待配置服务器")
                }
                Section("关于") {
                    Text("盯盘助手 · 原生 iOS 原型")
                    Text("只提供信息和规则提醒，不自动交易，不保证信号正确。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
        }
    }

    private func statusRow(_ title: String, _ status: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(status).font(.caption).foregroundStyle(status.hasPrefix("已") ? .green : .orange)
        }
    }
}
