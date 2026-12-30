import Foundation
struct QuoteResponse: Codable { let updatedAt: String; let quotes: [String: Quote] }
struct Quote: Codable { let name: String; let code: String; let price: Double; let prev: Double; let open: Double; let high: Double; let low: Double; let time: String }
final class MarketService {
    // Replace with your server URL. The server proxies the public quote feed.
    var baseURL = "http://1.15.88.54:8080"
    func fetch() async throws -> [String: Quote] {
        let (data, _) = try await URLSession.shared.data(from: URL(string: baseURL + "/api/quotes")!)
        return try JSONDecoder().decode(QuoteResponse.self, from: data).quotes
    }
}
