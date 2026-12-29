# 盯盘助手 v2 原生 iOS 源码

## 本版已加入
- 首页、市场状态展示、自选股摘要
- 自选股添加、删除和详情页
- 每只股票自定义上涨/下跌百分比提醒
- 本地提醒记录和系统通知权限申请
- 信号中心、消息中心、服务器地址设置入口
- UserDefaults 本地保存自选股和提醒历史
- GitHub Actions macOS 自动构建未签名 IPA

## 重要限制
当前没有接入任何真实行情、新闻或公告 API。股票价格、涨跌幅均为示例数据；“刷新”仅检查本地示例数据，不会拉取实时行情。设置服务器地址目前只保存地址，不代表接口已连接。锁屏远程推送和后台持续监控尚未实现，需要先确定服务器 API 协议、行情数据来源及 APNs 配置。

## GitHub 编译
将仓库根目录中的 `StockWatcher`、`project.yml`、`.github` 和 `README.md` 上传到仓库根目录。然后打开 Actions，选择 `Build unsigned IPA`，点击 `Run workflow`。成功后从运行记录的 Artifacts 下载 `StockWatcher-IPA`。

部署目标 iOS 16.0。未签名 IPA 供后续 TrollStore 安装流程测试；实际安装兼容性仍需在设备上验证。
