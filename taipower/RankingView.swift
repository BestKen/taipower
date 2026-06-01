import SwiftUI

enum RankingMode: String, CaseIterable, Identifiable {
    case generation = "發電量"
    case usage = "使用率"
    case zero = "零發電"

    var id: String { rawValue }
}

struct RankingView: View {
    @ObservedObject var viewModel: PowerDashboardViewModel
    @State private var mode: RankingMode = .generation

    private var units: [PowerUnit] {
        switch mode {
        case .generation:
            return viewModel.topGenerationUnits
        case .usage:
            return viewModel.topUsageUnits
        case .zero:
            return viewModel.zeroGenerationUnits
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("排行", selection: $mode) {
                        ForEach(RankingMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if mode == .usage {
                        TopUsageChartView(units: viewModel.topUsageUnits)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    ForEach(Array(units.enumerated()), id: \.element.id) { index, unit in
                        HStack(alignment: .top, spacing: 12) {
                            AnimatedNumberText(
                                value: Double(index + 1),
                                style: .integer,
                                font: .headline.weight(.bold),
                                color: .secondary
                            )
                            .frame(width: 34, alignment: .leading)

                            UnitRow(unit: unit, showsType: true)
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("排行")
            .animation(.easeInOut(duration: 0.25), value: mode)
        }
    }
}
