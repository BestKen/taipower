import SwiftUI

struct OverviewView: View {
    @ObservedObject var viewModel: PowerDashboardViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    LazyVGrid(columns: columns, spacing: 12) {
                        MetricCard(title: "總淨發電量", value: viewModel.summary.totalGeneration, style: .megawatt, systemImage: "bolt.fill", tint: .orange)
                        MetricCard(title: "總裝置容量", value: viewModel.summary.totalCapacity, style: .megawatt, systemImage: "building.2.fill", tint: .blue)
                        MetricCard(title: "整體使用率", value: viewModel.summary.usageRate, style: .percent, systemImage: "gauge.with.dots.needle.bottom.50percent", tint: .green)
                        MetricCard(title: "維修與異常", value: Double(viewModel.summary.maintenanceCount), style: .integer, systemImage: "exclamationmark.triangle.fill", tint: .red)
                    }

                    EnergyDonutChartView(summaries: viewModel.energySummaries)

                    comparison

                    SupplyMixComparisonChartView(summary: viewModel.summary)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("能源類型發電占比")
                            .font(.headline)
                        ForEach(viewModel.energySummaries.prefix(6)) { item in
                            EnergyBar(
                                title: item.type,
                                value: item.generation,
                                share: item.generationShare,
                                tint: .energyColor(for: item.type),
                                style: .megawatt
                            )
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("台電即時總覽")
        }
    }

    private var header: some View {
        ConnectionStatusCard(status: viewModel.connectionStatus, dataUpdatedAt: viewModel.updatedAt)
    }

    private var comparison: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("火力與綠能比較")
                .font(.headline)
            HStack(spacing: 12) {
                MetricCard(title: "火力發電", value: viewModel.summary.thermalGeneration, style: .megawatt, systemImage: "flame.fill", tint: .red)
                MetricCard(title: "再生能源", value: viewModel.summary.renewableGeneration, style: .megawatt, systemImage: "leaf.fill", tint: .green)
            }
        }
    }
}
