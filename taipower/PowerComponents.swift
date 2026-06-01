import SwiftUI

enum AnimatedNumberStyle {
    case integer
    case megawatt
    case percent

    func text(for value: Double) -> String {
        switch self {
        case .integer:
            return String(format: "%.0f", value)
        case .megawatt:
            return String(format: "%.1f MW", value)
        case .percent:
            return String(format: "%.1f%%", value)
        }
    }
}

struct AnimatedNumberText: View {
    let value: Double
    let style: AnimatedNumberStyle
    var font: Font = .title2.weight(.bold)
    var color: Color = .primary

    @State private var animatedValue = 0.0

    var body: some View {
        TextValue(value: animatedValue, style: style)
            .font(font)
            .foregroundStyle(color)
            .monospacedDigit()
            .onAppear {
                animatedValue = 0
                withAnimation(.easeOut(duration: 1.1)) {
                    animatedValue = value
                }
            }
            .onChange(of: value) { _, newValue in
                animatedValue = 0
                withAnimation(.easeOut(duration: 1.1)) {
                    animatedValue = newValue
                }
            }
    }
}

private struct TextValue: View, Animatable {
    var value: Double
    let style: AnimatedNumberStyle

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(style.text(for: value))
    }
}

struct MetricCard: View {
    let title: String
    let value: Double
    let style: AnimatedNumberStyle
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                Spacer()
            }

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            AnimatedNumberText(value: value, style: style, font: .title3.weight(.bold), color: .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 138, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary, lineWidth: 1)
        )
    }
}

struct ConnectionStatusCard: View {
    let status: PowerConnectionStatus
    let dataUpdatedAt: String

    private var tint: Color {
        switch status {
        case .loading:
            return .blue
        case .online:
            return .green
        case .cached:
            return .orange
        case .failed:
            return .red
        }
    }

    private var systemImage: String {
        switch status {
        case .loading:
            return "arrow.triangle.2.circlepath"
        case .online:
            return "wifi"
        case .cached:
            return "externaldrive.fill"
        case .failed:
            return "wifi.exclamationmark"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text(status.title)
                        .font(.subheadline.weight(.semibold))
                    Text(status.message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                if case .loading = status {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("資料時間：\(dataUpdatedAt)")
                if let timestampText = status.timestampText {
                    Text("最近取得：\(timestampText)")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(tint.opacity(0.35), lineWidth: 1)
        )
    }
}

struct EnergyBar: View {
    let title: String
    let value: Double
    let share: Double
    let tint: Color
    let style: AnimatedNumberStyle

    @State private var animatedShare = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Circle()
                    .fill(tint)
                    .frame(width: 9, height: 9)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 12)
                AnimatedNumberText(value: value, style: style, font: .subheadline.weight(.semibold), color: .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(tint.opacity(0.13))
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * min(animatedShare / 100, 1))
                }
            }
            .frame(height: 9)

            HStack {
                Text("占比")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                AnimatedNumberText(value: share, style: .percent, font: .caption.weight(.semibold), color: .secondary)
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary, lineWidth: 1)
        )
        .onAppear {
            animatedShare = 0
            withAnimation(.easeOut(duration: 1.0)) {
                animatedShare = share
            }
        }
        .onChange(of: share) { _, newValue in
            animatedShare = 0
            withAnimation(.easeOut(duration: 1.0)) {
                animatedShare = newValue
            }
        }
    }
}

struct StatusBadge: View {
    let text: String

    var body: some View {
        if !text.isEmpty {
            Text(text)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(color.opacity(0.12), in: Capsule())
        }
    }

    private var color: Color {
        if text.contains("故障") || text.contains("停機") {
            return .red
        }
        if text.contains("歲修") || text.contains("檢修") {
            return .orange
        }
        return .blue
    }
}

struct UnitRow: View {
    let unit: PowerUnit
    var showsType = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(unit.name)
                        .font(.headline)
                    if showsType {
                        Text(unit.type)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 12)
                StatusBadge(text: unit.note)
            }

            HStack(spacing: 14) {
                numberColumn(title: "發電", value: unit.generation, style: .megawatt)
                numberColumn(title: "容量", value: unit.capacity, style: .megawatt)
                numberColumn(title: "使用率", value: unit.usageRate, style: .percent)
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func numberColumn(title: String, value: Double?, style: AnimatedNumberStyle) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            if let value {
                AnimatedNumberText(value: value, style: style, font: .caption.weight(.semibold), color: .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            } else {
                Text("無資料")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension Color {
    static func energyColor(for type: String) -> Color {
        if type.contains("燃氣") { return .blue }
        if type.contains("燃煤") { return .gray }
        if type.contains("太陽能") { return .yellow }
        if type.contains("風力") { return .cyan }
        if type.contains("水力") { return .teal }
        if type.contains("儲能") { return .purple }
        if type.contains("燃料油") { return .brown }
        if type.contains("再生") { return .green }
        return .indigo
    }
}
