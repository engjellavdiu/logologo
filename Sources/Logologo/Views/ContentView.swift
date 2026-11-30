import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(spacing: 0) {
            StepIndicator(current: state.step)
                .padding(.vertical, 14)
            Divider()

            Group {
                switch state.step {
                case .images: SourceStepView()
                case .logo: LogoStepView()
                case .position: PlacementStepView()
                case .export: ExportView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()
            HStack {
                if state.step != .images {
                    Button("Back") { state.back() }
                        .disabled(state.isExporting)
                        .keyboardShortcut(.leftArrow, modifiers: .command)
                }
                Spacer()
                if state.step != .export {
                    Button("Next") { state.next() }
                        .disabled(!state.canGoNext)
                        .keyboardShortcut(.defaultAction)
                }
            }
            .controlSize(.large)
            .padding(14)
        }
    }
}

private struct StepIndicator: View {
    let current: Step

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Step.allCases, id: \.self) { step in
                let active = step.rawValue <= current.rawValue
                HStack(spacing: 6) {
                    Text("\(step.rawValue + 1)")
                        .font(.caption.bold())
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(active ? Color.accentColor : Color.secondary.opacity(0.25)))
                        .foregroundStyle(active ? .white : .secondary)
                    Text(step.title)
                        .fontWeight(step == current ? .semibold : .regular)
                        .foregroundStyle(step == current ? .primary : .secondary)
                }
                if step != Step.allCases.last {
                    Rectangle().fill(Color.secondary.opacity(0.3)).frame(width: 28, height: 1)
                }
            }
        }
    }
}
