import Foundation
import CoreFoundation

struct QuoteResponse: Codable { let updatedAt: String; let quotes: [String: Quote] }
struct Quote: Codable { let name: String; let code: String; let price: Double; let prev: Double; let open: Double; let high: Double; let low: Double; let time: String }

final class MarketService {
    // 自建行情服务器地址（备用）。直连腾讯公开行情失败时走这里。
    var baseURL = "http://1.15.88.54:8080"
    let codes = ["002472", "301717", "300454", "301391", "002261", "300339"]

    func fetch() async throws -> [String: Quote] {
        // 1) 优先直连腾讯公开行情（不需要服务器，手机有网即可）
        if let q = try? await fetchTencent(), !q.isEmpty { return q }
        // 2) 兜底：自建行情服务器 /api/quotes
        var req = URLRequest(url: URL(string: baseURL + "/api/quotes")!)
        req.timeoutInterval = 8
        let (data, _) = try await URLSession.shared.data(for: req)
        return try JSONDecoder().decode(QuoteResponse.self, from: data).quotes
    }

    private func txCode(_ c: String) -> String {
        return (c.hasPrefix("6") || c.hasPrefix("9") ? "sh" : "sz") + c
    }

    private func fetchTencent() async throws -> [String: Quote] {
        let url = "https://qt.gtimg.cn/q=" + codes.map(txCode).joined(separator: ",")
        var req = URLRequest(url: URL(string: url)!)
        req.timeoutInterval = 8
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                     forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: req)
        let gbk = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        let text = String(data: data, encoding: gbk) ?? String(decoding: data, as: UTF8.self)
        var result: [String: Quote] = [:]
        for line in text.split(separator: ";") {
            guard let q1 = line.firstIndex(of: "\""),
                  let q2 = line.lastIndex(of: "\""), q1 < q2 else { continue }
            let payload = line[line.index(after: q1)..<q2]
            let f = payload.split(separator: "~", omittingEmptySubsequences: false).map(String.init)
            guard f.count > 34, let price = Double(f[3]), let prev = Double(f[4]) else { continue }
            let code = f[2]
            let ts = f[30]
            let time: String
            if ts.count >= 14 {
                let t = Array(ts)
                time = "\(String(t[8..<10])):\(String(t[10..<12])):\(String(t[12..<14]))"
            } else { time = "" }
            result[code] = Quote(name: f[1], code: code, price: price, prev: prev,
                                 open: Double(f[5]) ?? 0, high: Double(f[33]) ?? 0,
                                 low: Double(f[34]) ?? 0, time: time)
        }
        return result
    }
}
