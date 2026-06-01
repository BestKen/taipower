import Foundation

nonisolated struct PowerDataResponse: Decodable, Sendable {
    let dateTime: String
    let units: [PowerUnit]

    enum CodingKeys: String, CodingKey {
        case dateTime = "DateTime"
        case units = "aaData"
    }
}

nonisolated struct PowerUnit: Decodable, Identifiable, Hashable, Sendable {
    let id = UUID()
    let rawType: String
    let name: String
    let capacityText: String
    let generationText: String
    let usageRateText: String
    let noteText: String

    enum CodingKeys: String, CodingKey {
        case rawType = "機組類型"
        case name = "機組名稱"
        case capacityText = "裝置容量(MW)"
        case generationText = "淨發電量(MW)"
        case usageRateText = "淨發電量/裝置容量比(%)"
        case noteText = "備註"
    }

    var type: String {
        rawType.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isSubtotal: Bool {
        name.contains("小計")
    }

    var capacity: Double? {
        Self.numericValue(from: capacityText)
    }

    var generation: Double? {
        Self.numericValue(from: generationText)
    }

    var usageRate: Double? {
        Self.numericValue(from: usageRateText)
    }

    var capacityShare: Double? {
        Self.percentageInsideParentheses(from: capacityText)
    }

    var generationShare: Double? {
        Self.percentageInsideParentheses(from: generationText)
    }

    var note: String {
        noteText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasStatus: Bool {
        !note.isEmpty
    }

    var isMaintenanceOrAlert: Bool {
        ["歲修", "檢修", "故障", "停機"].contains { note.contains($0) }
    }

    private static func numericValue(from text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned != "-", cleaned.uppercased() != "N/A" else { return nil }
        let leading = cleaned.components(separatedBy: "(").first ?? cleaned
        let number = leading.replacingOccurrences(of: "%", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(number)
    }

    private static func percentageInsideParentheses(from text: String) -> Double? {
        guard let open = text.firstIndex(of: "("), let close = text.firstIndex(of: ")"), open < close else {
            return nil
        }
        let value = text[text.index(after: open)..<close]
            .replacingOccurrences(of: "%", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(value)
    }
}

enum PowerConnectionStatus: Equatable, Sendable {
    case loading(message: String)
    case online(fetchedAt: Date, message: String)
    case cached(cachedAt: Date, message: String)
    case failed(message: String)

    var title: String {
        switch self {
        case .loading:
            return "載入中"
        case .online:
            return "線上成功"
        case .cached:
            return "使用快取"
        case .failed:
            return "連線失敗"
        }
    }

    var message: String {
        switch self {
        case .loading(let message), .online(_, let message), .cached(_, let message), .failed(let message):
            return message
        }
    }

    var timestampText: String? {
        switch self {
        case .loading, .failed:
            return nil
        case .online(let fetchedAt, _):
            return Self.format(date: fetchedAt)
        case .cached(let cachedAt, _):
            return Self.format(date: cachedAt)
        }
    }

    private static func format(date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_TW")
        formatter.dateFormat = "yyyy/MM/dd HH:mm:ss"
        return formatter.string(from: date)
    }
}

struct PowerSummary: Sendable {
    static let empty = PowerSummary(
        totalGeneration: 0,
        totalCapacity: 0,
        usageRate: 0,
        maintenanceCount: 0,
        renewableGeneration: 0,
        thermalGeneration: 0
    )

    let totalGeneration: Double
    let totalCapacity: Double
    let usageRate: Double
    let maintenanceCount: Int
    let renewableGeneration: Double
    let thermalGeneration: Double
}

struct EnergySummary: Identifiable, Hashable, Sendable {
    let id = UUID()
    let type: String
    let capacity: Double
    let capacityShare: Double
    let generation: Double
    let generationShare: Double
}
