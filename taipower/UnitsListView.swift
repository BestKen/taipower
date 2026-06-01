import SwiftUI

struct UnitsListView: View {
    @ObservedObject var viewModel: PowerDashboardViewModel
    @State private var searchText = ""
    @State private var selectedType = PowerDashboardViewModel.allTypesTitle

    private var typeOptions: [String] {
        [PowerDashboardViewModel.allTypesTitle] + viewModel.types
    }

    private var filteredUnits: [PowerUnit] {
        viewModel.units(matching: searchText, type: selectedType)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("類型", selection: $selectedType) {
                        ForEach(typeOptions, id: \.self) { type in
                            Text(type).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 2)

                    ForEach(filteredUnits) { unit in
                        NavigationLink {
                            UnitDetailView(unit: unit)
                        } label: {
                            UnitRow(unit: unit, showsType: selectedType == PowerDashboardViewModel.allTypesTitle)
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.plain)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("機組")
            .searchable(text: $searchText, prompt: "搜尋機組名稱")
            .animation(.easeInOut(duration: 0.25), value: selectedType)
            .animation(.easeInOut(duration: 0.2), value: searchText)
        }
    }
}

struct UnitDetailView: View {
    let unit: PowerUnit

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if unit.hasStatus {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(unit.note)
                            .font(.headline)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                }

                UnitRow(unit: unit, showsType: true)

                VStack(alignment: .leading, spacing: 12) {
                    detailRow(title: "機組類型", value: unit.type)
                    detailRow(title: "機組名稱", value: unit.name)
                    detailNumberRow(title: "裝置容量", value: unit.capacity, style: .megawatt)
                    detailNumberRow(title: "淨發電量", value: unit.generation, style: .megawatt)
                    detailNumberRow(title: "使用率", value: unit.usageRate, style: .percent)
                    detailRow(title: "備註", value: unit.note.isEmpty ? "無" : unit.note)
                }
                .padding(14)
                .background(.background, in: RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(.quaternary, lineWidth: 1)
                )
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(unit.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detailRow(title: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    @ViewBuilder
    private func detailNumberRow(title: String, value: Double?, style: AnimatedNumberStyle) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            if let value {
                AnimatedNumberText(value: value, style: style, font: .subheadline.weight(.medium), color: .primary)
            } else {
                Text("無資料")
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
    }
}
