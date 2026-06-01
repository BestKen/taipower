import Combine
import Foundation

@MainActor
final class PowerDashboardViewModel: ObservableObject {
    @Published private(set) var updatedAt = "載入中"
    @Published private(set) var units: [PowerUnit] = []
    @Published private(set) var normalUnits: [PowerUnit] = []
    @Published private(set) var energySummaries: [EnergySummary] = []
    @Published private(set) var summary = PowerSummary.empty
    @Published private(set) var alertUnits: [PowerUnit] = []
    @Published private(set) var topGenerationUnits: [PowerUnit] = []
    @Published private(set) var topUsageUnits: [PowerUnit] = []
    @Published private(set) var zeroGenerationUnits: [PowerUnit] = []
    @Published private(set) var types: [String] = []
    @Published private(set) var connectionStatus: PowerConnectionStatus = .loading(message: "正在取得台電即時資料")

    static let allTypesTitle = "全部"

    private let service: PowerDataService
    private var refreshTask: Task<Void, Never>?
    private var isRefreshing = false
    private var rawDateTime = ""

    init(service: PowerDataService = PowerDataService()) {
        self.service = service
        refreshTask = Task { [weak self] in
            await self?.loadInitialDataAndStartRefresh()
        }
    }

    deinit {
        refreshTask?.cancel()
    }

    func units(matching searchText: String, type selectedType: String) -> [PowerUnit] {
        normalUnits.filter { unit in
            let matchesType = selectedType == Self.allTypesTitle || unit.type == selectedType
            let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = keyword.isEmpty || unit.name.localizedCaseInsensitiveContains(keyword)
            return matchesType && matchesSearch
        }
    }

    private func loadInitialDataAndStartRefresh() async {
        await refreshFromNetwork(allowsCacheFallback: true, showsLoading: true)

        while !Task.isCancelled {
            do {
                try await Task.sleep(for: .seconds(60))
            } catch {
                break
            }
            await refreshFromNetwork(allowsCacheFallback: true, showsLoading: false)
        }
    }

    private func refreshFromNetwork(allowsCacheFallback: Bool, showsLoading: Bool) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        if showsLoading || units.isEmpty {
            connectionStatus = .loading(message: units.isEmpty ? "正在取得台電即時資料" : "正在更新資料")
        }

        do {
            let result = try await service.fetchRemote()
            if result.response.dateTime != rawDateTime || units.isEmpty {
                apply(response: result.response)
            }

            if let cacheWriteError = result.cacheWriteError {
                connectionStatus = .online(
                    fetchedAt: result.fetchedAt,
                    message: "線上資料已更新，但快取寫入失敗：\(Self.message(for: cacheWriteError))"
                )
            } else {
                connectionStatus = .online(
                    fetchedAt: result.fetchedAt,
                    message: "線上資料已更新"
                )
            }
        } catch {
            await handleNetworkFailure(error, allowsCacheFallback: allowsCacheFallback)
        }
    }

    private func handleNetworkFailure(_ error: Error, allowsCacheFallback: Bool) async {
        let message = Self.message(for: error)

        guard allowsCacheFallback else {
            connectionStatus = .failed(message: message)
            return
        }

        do {
            let snapshot = try await service.loadCache()
            if snapshot.response.dateTime != rawDateTime || units.isEmpty {
                apply(response: snapshot.response)
            }
            connectionStatus = .cached(cachedAt: snapshot.cachedAt, message: "線上更新失敗，顯示上次快取：\(message)")
        } catch {
            connectionStatus = .failed(message: message)
        }
    }

    private func apply(response: PowerDataResponse) {
        rawDateTime = response.dateTime
        updatedAt = Self.formatDateTime(response.dateTime)
        units = response.units
        normalUnits = response.units.filter { !$0.isSubtotal }
        energySummaries = Self.makeEnergySummaries(from: response.units)
        summary = Self.makeSummary(units: response.units, energySummaries: energySummaries)
        alertUnits = normalUnits.filter { $0.isMaintenanceOrAlert }
        topGenerationUnits = normalUnits
            .filter { $0.generation != nil }
            .sorted { ($0.generation ?? 0) > ($1.generation ?? 0) }
            .prefix(10)
            .map { $0 }
        topUsageUnits = normalUnits
            .filter { $0.usageRate != nil && $0.capacity != nil }
            .sorted { ($0.usageRate ?? 0) > ($1.usageRate ?? 0) }
            .prefix(10)
            .map { $0 }
        zeroGenerationUnits = normalUnits
            .filter { ($0.generation ?? -1) == 0 && ($0.capacity ?? 0) > 0 }
            .sorted { $0.type < $1.type }
        types = Array(Set(normalUnits.map(\.type))).sorted()
    }

    private static func makeEnergySummaries(from units: [PowerUnit]) -> [EnergySummary] {
        units.filter(\.isSubtotal).compactMap { unit in
            guard let capacity = unit.capacity, let generation = unit.generation else { return nil }
            return EnergySummary(
                type: unit.type,
                capacity: capacity,
                capacityShare: unit.capacityShare ?? 0,
                generation: generation,
                generationShare: unit.generationShare ?? 0
            )
        }
        .sorted { $0.generation > $1.generation }
    }

    private static func makeSummary(units: [PowerUnit], energySummaries: [EnergySummary]) -> PowerSummary {
        let totalGeneration = energySummaries.reduce(0) { $0 + $1.generation }
        let totalCapacity = energySummaries.reduce(0) { $0 + $1.capacity }
        let usageRate = totalCapacity > 0 ? totalGeneration / totalCapacity * 100 : 0
        let alerts = units.filter { !$0.isSubtotal && $0.isMaintenanceOrAlert }.count
        let renewableTypes = ["太陽能", "風力", "水力", "其它再生能源"]
        let thermalTypes = ["燃氣", "民營電廠-燃氣", "燃煤", "民營電廠-燃煤", "燃料油", "汽電共生"]
        let renewable = energySummaries
            .filter { renewableTypes.contains($0.type) }
            .reduce(0) { $0 + $1.generation }
        let thermal = energySummaries
            .filter { thermalTypes.contains($0.type) }
            .reduce(0) { $0 + $1.generation }

        return PowerSummary(
            totalGeneration: totalGeneration,
            totalCapacity: totalCapacity,
            usageRate: usageRate,
            maintenanceCount: alerts,
            renewableGeneration: renewable,
            thermalGeneration: thermal
        )
    }

    private static func formatDateTime(_ rawValue: String) -> String {
        let input = DateFormatter()
        input.locale = Locale(identifier: "en_US_POSIX")
        input.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"

        guard let date = input.date(from: rawValue) else {
            return rawValue.isEmpty ? "無資料" : rawValue
        }

        let output = DateFormatter()
        output.locale = Locale(identifier: "zh_TW")
        output.dateFormat = "yyyy/MM/dd HH:mm"
        return output.string(from: date)
    }

    private static func message(for error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription {
            return description
        }
        return error.localizedDescription
    }
}
