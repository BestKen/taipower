import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PowerDashboardViewModel()

    var body: some View {
        TabView {
            OverviewView(viewModel: viewModel)
                .tabItem {
                    Label("總覽", systemImage: "chart.bar.fill")
                }

            EnergyTypesView(viewModel: viewModel)
                .tabItem {
                    Label("類型", systemImage: "circle.hexagongrid.fill")
                }

            UnitsListView(viewModel: viewModel)
                .tabItem {
                    Label("機組", systemImage: "list.bullet.rectangle.fill")
                }

            StatusView(viewModel: viewModel)
                .tabItem {
                    Label("狀態", systemImage: "exclamationmark.triangle.fill")
                }

            RankingView(viewModel: viewModel)
                .tabItem {
                    Label("排行", systemImage: "trophy.fill")
                }
        }
    }
}

#Preview {
    ContentView()
}
