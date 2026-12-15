import SwiftUI

struct ExperimentListView: View {
    @State private var router = AppRouter.shared

    var body: some View {
        NavigationStack(path: $router.path) {
            List(Experiment.all) { experiment in
                NavigationLink(value: experiment.id) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(experiment.title)
                            Text(experiment.summary)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: experiment.systemImage)
                    }
                }
            }
            .navigationTitle("Feature Creep")
            .navigationDestination(for: String.self) { id in
                if let experiment = Experiment.all.first(where: { $0.id == id }) {
                    experiment.makeView()
                        .navigationTitle(experiment.title)
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Text(BuildInfo.description)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
            }
        }
    }
}

enum BuildInfo {
    static var description: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "Version \(version) (build \(build))"
    }
}

#Preview {
    ExperimentListView()
}
