import AppKit
import SwiftUI

public struct VisualEffectBlurView: NSViewRepresentable {
    public let material: NSVisualEffectView.Material
    public let blendingMode: NSVisualEffectView.BlendingMode

    public init(
        material: NSVisualEffectView.Material = .fullScreenUI,
        blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    ) {
        self.material = material
        self.blendingMode = blendingMode
    }

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = true
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

private struct LaunchpadAppCell: View {
    let app: AppItem
    let icon: NSImage
    let onLaunch: () -> Void
    let onRevealInFinder: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onLaunch) {
            VStack(spacing: 9) {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 80, height: 80)
                    .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
                    .scaleEffect(isHovered ? 1.08 : 1.0)
                    .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isHovered)

                Text(app.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .shadow(color: .black.opacity(0.65), radius: 3, y: 1)
            }
            .frame(width: 114, height: 116)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .contextMenu {
            Button("打开", action: onLaunch)
            Button("在访达中显示", action: onRevealInFinder)
        }
    }
}

public struct LaunchpadView: View {
    @Bindable var viewModel: LaunchpadViewModel
    let onDismiss: () -> Void

    @FocusState private var isSearchFocused: Bool

    public init(viewModel: LaunchpadViewModel, onDismiss: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onDismiss = onDismiss
    }

    public var body: some View {
        ZStack {
            VisualEffectBlurView(material: .fullScreenUI, blendingMode: .behindWindow)
                .ignoresSafeArea()

            RadialGradient(
                colors: [Color.black.opacity(0.14), Color.black.opacity(0.46)],
                center: .center,
                startRadius: 140,
                endRadius: 960
            )
            .ignoresSafeArea()
            .onTapGesture {
                onDismiss()
            }

            VStack(spacing: 28) {
                searchBar
                    .padding(.top, 46)

                if viewModel.currentPageApps.isEmpty {
                    emptyStateView
                } else {
                    appGrid
                }

                pageIndicator
                    .padding(.bottom, 38)
            }
            .padding(.horizontal, 72)
        }
        .onAppear {
            isSearchFocused = true
        }
        .onKeyPress(.escape) {
            onDismiss()
            return .handled
        }
        .onKeyPress(.leftArrow) {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                viewModel.previousPage()
            }
            return .handled
        }
        .onKeyPress(.rightArrow) {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                viewModel.nextPage()
            }
            return .handled
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.white.opacity(0.78))
                .font(.system(size: 13, weight: .medium))

            TextField("搜索", text: $viewModel.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .focused($isSearchFocused)

            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.white.opacity(0.68))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .frame(width: 268)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(.white.opacity(0.13))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(.white.opacity(0.26), lineWidth: 0.8)
                )
        )
    }

    private var appGrid: some View {
        let gridColumns = Array(
            repeating: GridItem(.flexible(minimum: 96, maximum: 144), spacing: 24),
            count: viewModel.columns
        )

        return LazyVGrid(columns: gridColumns, spacing: 28) {
            ForEach(viewModel.currentPageApps) { app in
                LaunchpadAppCell(
                    app: app,
                    icon: AppIconCache.shared.icon(for: app),
                    onLaunch: {
                        viewModel.launch(app, onDismiss: onDismiss)
                    },
                    onRevealInFinder: {
                        viewModel.revealInFinder(app)
                        onDismiss()
                    }
                )
            }
        }
        .frame(maxWidth: 1200, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: viewModel.currentPage)
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.grid.3x3")
                .font(.system(size: 42))
                .foregroundStyle(.white.opacity(0.45))
            Text("未找到匹配的应用")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.72))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var pageIndicator: some View {
        HStack(spacing: 10) {
            ForEach(0..<viewModel.pageCount, id: \.self) { index in
                Circle()
                    .fill(index == viewModel.currentPage ? Color.white : Color.white.opacity(0.32))
                    .frame(width: 8, height: 8)
                    .scaleEffect(index == viewModel.currentPage ? 1.12 : 1.0)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            viewModel.goToPage(index)
                        }
                    }
            }
        }
    }
}
