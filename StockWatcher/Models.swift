import Foundation
struct WatchStock: Identifiable, Codable, Equatable { let id: String; var name: String; var code: String; var price: Double; var cost: Double; var support: Double; var watchLine: Double; var pressure: Double; var change: Double = 0; var updatedAt: String = "" }
