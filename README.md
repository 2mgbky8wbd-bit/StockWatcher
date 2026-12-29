# 盯盘助手原生iOS第一版

这是SwiftUI原生iOS原型，目标是通过TrollStore安装。仓库包含GitHub Actions自动构建配置。推送到GitHub后，打开 Actions，运行 `Build unsigned IPA`，完成后在构建任务的 Artifacts 下载 IPA，再用TrollStore安装。

当前包含：大盘环境卡片、自选股卡片、规则提示、消息区域和手动刷新入口。

后续需要接入服务器接口后，再加入真实行情、锁屏推送、新闻和公告抓取、提醒设置及信号历史。

应用只做提醒和信息整理，不自动下单。当前源码中的价格是界面演示数据。
