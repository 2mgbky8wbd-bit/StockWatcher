import Foundation
import SwiftUI
@MainActor final class WatchStore: ObservableObject {
 @Published var stocks: [WatchStock] = [
  .init(id:"002472",name:"双环传动",code:"002472",price:0,cost:55.013,support:54,watchLine:54.5,pressure:55),
  .init(id:"301717",name:"超捷应材",code:"301717",price:0,cost:251.85,support:240,watchLine:245,pressure:248),
  .init(id:"300454",name:"深信服",code:"300454",price:0,cost:0,support:167,watchLine:172,pressure:180),
  .init(id:"301391",name:"卡莱特",code:"301391",price:0,cost:0,support:52.5,watchLine:53.2,pressure:54.3),
  .init(id:"002261",name:"拓维信息",code:"002261",price:0,cost:0,support:21.8,watchLine:22.3,pressure:23.5),
  .init(id:"300339",name:"润和软件",code:"300339",price:0,cost:0,support:31.8,watchLine:32.5,pressure:34.5)
 ]
 @Published var lastRefresh = "尚未刷新"
 @Published var signals: [String:String] = [:]
 let service = MarketService()
 func refresh() async { do { let q = try await service.fetch(); for i in stocks.indices { if let x=q[stocks[i].code] { stocks[i].price=x.price; stocks[i].change=(x.price-x.prev)/x.prev*100; stocks[i].updatedAt=x.time; signals[stocks[i].code] = signal(for: stocks[i]) } }; lastRefresh = Date().formatted(date:.omitted,time:.standard) } catch { lastRefresh = "连接失败" } }
 private func signal(for s: WatchStock) -> String {
  if s.price <= s.support { return "跌破支撑，暂不加仓" }
  if s.price >= s.watchLine && s.price < s.pressure { return "站上观察线，继续观察" }
  if s.price >= s.pressure { return "接近压力位，不追涨" }
  return "观察中"
 }
}
