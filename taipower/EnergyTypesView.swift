import SwiftUI

enum EnergyMetric: String, CaseIterable, Identifiable {
    case generation = "淨發電量"
    case capacity = "裝置容量"

    var id: String { rawValue }
}

struct EnergyTypesView: View {
    @ObservedObject var viewModel: PowerDashboardViewModel
    @State private var selectedMetric: EnergyMetric = .generation

    var sortedSummaries: [EnergySummary] {
        switch selectedMetric {
        case .generation:
            return viewModel.energySummaries.sorted { $0.generation > $1.generation }
        case .capacity:
            return viewModel.energySummaries.sorted { $0.capacity > $1.capacity }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CapacityGenerationComparisonChartView(summaries: viewModel.energySummaries)

                    Picker("指標", selection: $selectedMetric) {
                        ForEach(EnergyMetric.allCases) { metric in
                            Text(metric.rawValue).tag(metric)
                        }
                    }
                    .pickerStyle(.segmented)
                    .animation(.easeInOut(duration: 0.25), value: selectedMetric)

                    ForEach(sortedSummaries) { item in
                        EnergyBar(
                            title: item.type,
                            value: selectedMetric == .generation ? item.generation : item.capacity,
                            share: selectedMetric == .generation ? item.generationShare : item.capacityShare,
                            tint: .energyColor(for: item.type),
                            style: .megawatt
                        )
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("能源類型")
            .animation(.easeInOut(duration: 0.25), value: selectedMetric)
        }
    }
}
