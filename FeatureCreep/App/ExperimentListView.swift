import SwiftUI

struct ExperimentListView: View {
    var body: some View {
        NavigationStack {
            List(Experiment.all) { experiment in
                NavigationLink {
                    experiment.makeView()
                        .navigationTitle(experiment.title)
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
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
