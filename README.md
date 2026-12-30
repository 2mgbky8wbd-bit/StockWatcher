# StockWatcher 原生重建版 v2

以 StockWatcher-v2 IPA 的页面结构为参考，使用 SwiftUI 重建。

已包含：
- 自选股列表
- 双环传动、超捷应材、深信服、卡莱特、拓维信息、润和软件
- 公开行情接口读取
- 15秒刷新基础
- 成本价、支撑位、观察线、压力位
- 跌破支撑、站上观察线、接近压力位提醒状态

把 `MarketService.baseURL` 改成你的行情服务器地址后，在 Xcode 中加入 `StockWatcher` 目录即可编译。
