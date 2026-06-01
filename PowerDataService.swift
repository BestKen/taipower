import Foundation

struct PowerDataCacheSnapshot {
    let response: PowerDataResponse
    let cachedAt: Date
}

struct PowerDataFetchResult {
    let response: PowerDataResponse
    let fetchedAt: Date
    let cacheWriteError: Error?
}

enum PowerDataServiceError: LocalizedError {
    case invalidResponse
    case serverStatus(Int)
    case emptyPayload
    case cacheUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "伺服器回應格式無法辨識"
        case .serverStatus(let statusCode):
            return "伺服器回應失敗（HTTP \(statusCode)）"
        case .emptyPayload:
            return "線上資料內容為空"
        case .cacheUnavailable:
            return "沒有可用的快取資料"
        }
    }
}

actor PowerDataService {
    private struct CachedPowerData: Codable {
        let payload: Data
        let dateTime: String
        let cachedAt: Date
    }

    private let apiURL = URL(string: "https://service.taipower.com.tw/data/opendata/apply/file/d006001/001.json")!
    private let cacheURL: URL
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init(fileManager: FileManager = .default) {
        let directory = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        cacheURL = directory.appendingPathComponent("taipower-live-data-cache.json")
    }

    func fetchRemote() async throws -> PowerDataFetchResult {
        let (data, response) = try await URLSession.shared.data(from: apiURL)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PowerDataServiceError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw PowerDataServiceError.serverStatus(httpResponse.statusCode)
        }

        guard !data.isEmpty else {
            throw PowerDataServiceError.emptyPayload
        }

        let decoded = try decoder.decode(PowerDataResponse.self, from: data)
        let fetchedAt = Date()
        let cacheWriteError: Error?

        do {
            try writeCache(data: data, dateTime: decoded.dateTime, cachedAt: fetchedAt)
            cacheWriteError = nil
        } catch {
            cacheWriteError = error
        }

        return PowerDataFetchResult(response: decoded, fetchedAt: fetchedAt, cacheWriteError: cacheWriteError)
    }

    func loadCache() async throws -> PowerDataCacheSnapshot {
        do {
            let data = try Data(contentsOf: cacheURL)
            let cached = try decoder.decode(CachedPowerData.self, from: data)
            let decoded = try decoder.decode(PowerDataResponse.self, from: cached.payload)
            return PowerDataCacheSnapshot(response: decoded, cachedAt: cached.cachedAt)
        } catch {
            throw PowerDataServiceError.cacheUnavailable
        }
    }

    private func writeCache(data: Data, dateTime: String, cachedAt: Date) throws {
        let cached = CachedPowerData(payload: data, dateTime: dateTime, cachedAt: cachedAt)
        let encoded = try encoder.encode(cached)
        try encoded.write(to: cacheURL, options: [.atomic])
    }
}
