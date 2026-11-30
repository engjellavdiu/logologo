import LogologoCore
import SwiftUI

struct PlacementStepView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        HStack(spacing: 0) {
            controls
                .frame(width: 240)
                .padding(20)
            Divider()
            VStack(spacing: 10) {
                PreviewCanvas()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if state.imageURLs.count > 1 {
                    HStack(spacing: 14) {
                        Button { state.previewIndex -= 1 } label: { Image(systemName: "chevron.left") }
                            .disabled(state.previewIndex == 0)
                        Text("\(state.previewIndex + 1) / \(state.imageURLs.count)")
                            .monospacedDigit().foregroundStyle(.secondary)
                        Button { state.previewIndex += 1 } label: { Image(systemName: "chevron.right") }
                            .disabled(state.previewIndex >= state.imageURLs.count - 1)
                    }
                }
            }
            .padding(20)
        }
    }

    private var controls: some View {
        @Bindable var state = state
        return VStack(alignment: .leading, spacing: 16) {
            Text("Position").font(.title2.bold())

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(Preset.allCases) { preset in
                    PresetButton(preset: preset, selected: state.placement.preset == preset) {
                        state.selectPreset(preset)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Size")
                    Spacer()
                    Text("\(Int((state.placement.scale * 100).rounded()))%")
                        .monospacedDigit().foregroundStyle(.secondary)
                }
                Slider(value: $state.placement.scale, in: 0.05...1.0)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Opacity")
                    Spacer()
                    Text("\(Int((state.placement.opacity * 100).rounded()))%")
                        .monospacedDigit().foregroundStyle(.secondary)
                }
                Slider(value: $state.placement.opacity, in: 0.05...1.0)
            }

            Text("Drag the logo in the preview to nudge it.")
                .font(.callout).foregroundStyle(.secondary)

            Button("Reset Size & Position") { state.resetPlacement() }
            Spacer()
        }
    }
}

private struct PresetButton: View {
    let preset: Preset
    let selected: Bool
    let action: () -> Void

    private var symbol: String {
        switch preset {
        case .diagonal: "line.diagonal"
        case .center: "plus.square"
        case .topLeft: "arrow.up.left.square"
        case .topRight: "arrow.up.right.square"
        case .bottomLeft: "arrow.down.left.square"
        case .bottomRight: "arrow.down.right.square"
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.title2)
                Text(preset.title).font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Shows the current image with the logo placed exactly as it will be exported.
private struct PreviewCanvas: View {
    @Environment(AppState.self) private var state
    @State private var preview: CGImage?
    @State private var dragStart: CGPoint?

    var body: some View {
        GeometryReader { geo in
            if let preview, let logo = state.logoImage {
                let imgSize = CGSize(width: preview.width, height: preview.height)
                let fit = min(geo.size.width / imgSize.width, geo.size.height / imgSize.height)
                let shown = CGSize(width: imgSize.width * fit, height: imgSize.height * fit)
                let f = state.placement.frame(
                    imageSize: imgSize, logoSize: CGSize(width: logo.width, height: logo.height))

                ZStack(alignment: .topLeading) {
                    Image(nsImage: preview.nsImage)
                        .resizable()
                        .frame(width: shown.width, height: shown.height)
                    Image(nsImage: logo.nsImage)
                        .resizable()
                        .frame(width: f.size.width * fit, height: f.size.height * fit)
                        .opacity(state.placement.opacity)
                        .rotationEffect(.radians(f.angle))
                        .position(x: f.center.x * fit, y: f.center.y * fit)
                        .gesture(
                            DragGesture()
                                .onChanged { g in
                                    let start = dragStart ?? state.placement.offset
                                    if dragStart == nil { dragStart = start }
                                    state.placement.offset = CGPoint(
                                        x: start.x + g.translation.width / shown.width,
                                        y: start.y + g.translation.height / shown.height)
                                }
                                .onEnded { _ in dragStart = nil }
                        )
                        .onHover { inside in
                            if inside { NSCursor.openHand.push() } else { NSCursor.pop() }
                        }
                }
                .frame(width: shown.width, height: shown.height)
                .clipped()
                .shadow(color: .black.opacity(0.2), radius: 6)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: currentURL) {
            guard let url = currentURL else { return }
            let cg = await Task.detached(priority: .userInitiated) {
                ImageLoader.thumbnail(url, maxPixelSize: 1600)
            }.value
            preview = cg
        }
    }

    private var currentURL: URL? {
        state.imageURLs.indices.contains(state.previewIndex) ? state.imageURLs[state.previewIndex] : nil
    }
}
