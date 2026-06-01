import Charts
import SwiftUI

private enum ChartAnimation {
    static let duration = 1.1
}

struct EnergyDonutChartView: View {
    let summaries: [EnergySummary]

    @State private var progress = 0.0
    @State private var selectedType: String?

    private var selectedSummary: EnergySummary? {
        guard let selectedType else { return summaries.first }
        return summaries.first { $0.type == selectedType }
    }

    var body: some View {
        ChartCard(title: "能源結構占比", subtitle: "每一度電大概來自哪裡") {
            VStack(spacing: 14) {
                Chart(summaries) { item in
                    SectorMark(
                        angle: .value("發電量", item.generation * progress),
                        innerRadius: .ratio(0.62),
                        angularInset: 1.5
                    )
                    .cornerRadius(3)
                    .foregroundStyle(Color.energyColor(for: item.type))
                    .opacity(selectedType == nil || selectedType == item.type ? 1 : 0.32)
                }
                .chartLegend(.hidden)
                .chartAngleSelection(value: $selectedType)
                .frame(height: 240)
                .chartBackground { _ in
                    VStack(spacing: 3) {
                        Text(selectedSummary?.type ?? "總發電")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        AnimatedNumberText(
                            value: selectedSummary?.generationShare ?? 100,
                            style: .percent,
                            font: .title3.weight(.bold),
                            color: .primary
                        )
                    }
                    .frame(maxWidth: 110)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(summaries.prefix(6)) { item in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.energyColor(for: item.type))
                                .frame(width: 8, height: 8)
                            Text(item.type)
                                .font(.caption)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            AnimatedNumberText(value: item.generationShare, style: .percent, font: .caption.weight(.semibold), color: .secondary)
                        }
                    }
                }
            }
        }
        .onAppear(perform: startAnimation)
        .onChange(of: summaries) { _, _ in startAnimation() }
    }

    private func startAnimation() {
        progress = 0
        withAnimation(.easeOut(duration: ChartAnimation.duration)) {
            progress = 1
        }
    }
}

struct CapacityGenerationComparisonChartView: View {
    let summaries: [EnergySummary]

    @State private var progress = 0.0

    private var rows: [CapacityGenerationRow] {
        summaries.flatMap { item in
            [
                CapacityGenerationRow(type: item.type, metric: "裝置容量", value: item.capacity),
                CapacityGenerationRow(type: item.type, metric: "實際發電", value: item.generation)
            ]
        }
    }

    var body: some View {
        ChartCard(title: "容量與實際發電", subtitle: "看出裝置規模和當下貢獻的差異") {
            Chart(rows) { row in
                BarMark(
                    x: .value("能源", row.type),
                    y: .value("MW", row.value * progress)
                )
                .position(by: .value("指標", row.metric))
                .foregroundStyle(by: .value("指標", row.metric))
                .cornerRadius(4)
            }
            .chartForegroundStyleScale([
                "裝置容量": Color.blue.opacity(0.78),
                "實際發電": Color.orange.opacity(0.86)
            ])
            .chartYAxisLabel("MW")
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel()
                        .font(.caption2)
                }
            }
            .frame(height: 280)
        }
        .onAppear(perform: startAnimation)
        .onChange(of: summaries) { _, _ in startAnimation() }
    }

    private func startAnimation() {
        progress = 0
        withAnimation(.easeOut(duration: ChartAnimation.duration)) {
            progress = 1
        }
    }
}

struct TopUsageChartView: View {
    let units: [PowerUnit]

    @State private var progress = 0.0

    private var chartUnits: [PowerUnit] {
        Array(units.prefix(10).reversed())
    }

    private var maxUsage: Double {
        max(105, units.compactMap(\.usageRate).max() ?? 100)
    }

    var body: some View {
        ChartCard(title: "高負載機組 Top 10", subtitle: "使用率越高，代表越接近滿載運轉") {
            Chart {
                ForEach(chartUnits) { unit in
                    BarMark(
                        x: .value("使用率", (unit.usageRate ?? 0) * progress),
                        y: .value("機組", unit.name)
                    )
                    .foregroundStyle(Color.energyColor(for: unit.type))
                    .cornerRadius(5)
                    .annotation(position: .trailing) {
                        if let usageRate = unit.usageRate {
                            AnimatedNumberText(value: usageRate, style: .percent, font: .caption2.weight(.semibold), color: .secondary)
                        }
                    }
                }

                RuleMark(x: .value("90%", 90))
                    .foregroundStyle(.orange.opacity(0.7))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                RuleMark(x: .value("100%", 100))
                    .foregroundStyle(.red.opacity(0.7))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            .chartXScale(domain: 0...maxUsage)
            .chartXAxisLabel("使用率")
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.caption2)
                }
            }
            .frame(height: 340)
        }
        .onAppear(perform: startAnimation)
        .onChange(of: units) { _, _ in startAnimation() }
    }

    private func startAnimation() {
        progress = 0
        withAnimation(.easeOut(duration: ChartAnimation.duration)) {
            progress = 1
        }
    }
}

struct SupplyMixComparisonChartView: View {
    let summary: PowerSummary

    @State private var progress = 0.0

    private var segments: [SupplySegment] {
        let other = max(summary.totalGeneration - summary.thermalGeneration - summary.renewableGeneration, 0)
        return [
            SupplySegment(name: "火力", value: summary.thermalGeneration, color: .red),
            SupplySegment(name: "再生能源", value: summary.renewableGeneration, color: .green),
            SupplySegment(name: "其它", value: other, color: .indigo)
        ].filter { $0.value > 0 }
    }

    var body: some View {
        ChartCard(title: "火力與綠能即時比較", subtitle: "快速看出目前供電來源的主力") {
            VStack(alignment: .leading, spacing: 12) {
                Chart(segments) { segment in
                    BarMark(
                        x: .value("發電量", segment.value * progress),
                        y: .value("類別", "即時發電")
                    )
                    .foregroundStyle(segment.color)
                    .position(by: .value("類別", segment.name))
                    .annotation(position: .overlay) {
                        Text(segment.name)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .chartXAxisLabel("MW")
                .chartYAxis(.hidden)
                .chartLegend(.hidden)
                .frame(height: 90)

                ForEach(segments) { segment in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(segment.color)
                            .frame(width: 8, height: 8)
                        Text(segment.name)
                            .font(.caption)
                        Spacer()
                        AnimatedNumberText(value: segment.value, style: .megawatt, font: .caption.weight(.semibold), color: .secondary)
                    }
                }
            }
        }
        .onAppear(perform: startAnimation)
        .onChange(of: summary.totalGeneration) { _, _ in startAnimation() }
    }

    private func startAnimation() {
        progress = 0
        withAnimation(.easeOut(duration: ChartAnimation.duration)) {
            progress = 1
        }
    }
}

struct AlertImpactBubbleChartView: View {
    let units: [PowerUnit]

    @State private var progress = 0.0

    private var chartUnits: [PowerUnit] {
        units.filter { $0.capacity != nil && $0.generation != nil }
    }

    var body: some View {
        ChartCard(title: "異常狀態影響", subtitle: "看出哪些維修、故障或停機機組影響較大") {
            if chartUnits.isEmpty {
                Text("目前沒有可視覺化的異常機組資料")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 160)
            } else {
                Chart(chartUnits) { unit in
                    PointMark(
                        x: .value("裝置容量", (unit.capacity ?? 0) * progress),
                        y: .value("淨發電量", (unit.generation ?? 0) * progress)
                    )
                    .foregroundStyle(statusColor(for: unit.note))
                    .symbolSize(symbolSize(for: unit.capacity ?? 0))
                    .annotation(position: .top) {
                        Text(unit.name)
                            .font(.caption2)
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                    }
                }
                .chartXAxisLabel("裝置容量 MW")
                .chartYAxisLabel("淨發電量 MW")
                .frame(height: 260)
            }
        }
        .onAppear(perform: startAnimation)
        .onChange(of: units) { _, _ in startAnimation() }
    }

    private func startAnimation() {
        progress = 0
        withAnimation(.easeOut(duration: ChartAnimation.duration)) {
            progress = 1
        }
    }

    private func statusColor(for note: String) -> Color {
        if note.contains("故障") || note.contains("停機") { return .red }
        if note.contains("歲修") { return .orange }
        if note.contains("檢修") { return .yellow }
        return .blue
    }

    private func symbolSize(for capacity: Double) -> Double {
        min(max(capacity * 0.75, 45), 900)
    }
}

private struct ChartCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            content
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary, lineWidth: 1)
        )
    }
}

private struct CapacityGenerationRow: Identifiable {
    let id = UUID()
    let type: String
    let metric: String
    let value: Double
}

private struct SupplySegment: Identifiable {
    let id = UUID()
    let name: String
    let value: Double
    let color: Color
}
