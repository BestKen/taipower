import SwiftUI

struct StatusView: View {
    @ObservedObject var viewModel: PowerDashboardViewModel

    var groupedUnits: [(String, [PowerUnit])] {
        Dictionary(grouping: viewModel.alertUnits, by: \.type)
            .map { ($0.key, $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.0 < $1.0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ConnectionStatusCard(status: viewModel.connectionStatus, dataUpdatedAt: viewModel.updatedAt)

                    MetricCard(
                        title: "需關注機組",
                        value: Double(viewModel.alertUnits.count),
                        style: .integer,
                        systemImage: "wrench.and.screwdriver.fill",
                        tint: .orange
                    )

                    AlertImpactBubbleChartView(units: viewModel.alertUnits)

                    ForEach(groupedUnits, id: \.0) { type, units in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(type)
                                    .font(.headline)
                                Spacer()
                                AnimatedNumberText(value: Double(units.count), style: .integer, font: .caption.weight(.semibold), color: .secondary)
                            }

                            ForEach(units) { unit in
                                UnitRow(unit: unit, showsType: false)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("狀態")
        }
    }
}
