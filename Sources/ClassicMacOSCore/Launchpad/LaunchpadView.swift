import AppKit
import SwiftUI

private struct LaunchpadEntryFrames: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]

    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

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
    let isEditing: Bool
    let canUninstall: Bool
    let isDropTargeted: Bool
    let onLaunch: () -> Void
    let onEnterEditMode: () -> Void
    let onRequestUninstall: () -> Void
    let onRevealInFinder: () -> Void
    let extraContextMenu: (() -> AnyView)?

    @State private var isHovered = false
    @State private var jiggleAngle: Double = 0

    var body: some View {
        ZStack(alignment: .topLeading) {
            Button {
                if !isEditing {
                    onLaunch()
                }
            } label: {
                VStack(spacing: 9) {
                    ZStack {
                        if isDropTargeted {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(.white.opacity(0.22))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(.white.opacity(0.65), lineWidth: 1.5)
                                )
                                .frame(width: 90, height: 90)
                        }

                        Image(nsImage: icon)
                            .resizable()
                            .interpolation(.high)
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 80, height: 80)
                            .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
                            .scaleEffect(isHovered && !isEditing ? 1.08 : 1.0)
                            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isHovered)
                    }
                    .frame(width: 90, height: 90)

                    Text(app.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .shadow(color: .black.opacity(0.65), radius: 3, y: 1)
                }
                .frame(width: 114, height: 120)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .rotationEffect(.degrees(isEditing ? jiggleAngle : 0))
            .onLongPressGesture(minimumDuration: 0.55) {
                onEnterEditMode()
            }

            if isEditing && canUninstall {
                Button(action: onRequestUninstall) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.black.opacity(0.85))
                        .frame(width: 22, height: 22)
                        .background(
                            Circle()
                                .fill(Color(white: 0.88))
                                .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        )
                }
                .buttonStyle(.plain)
                .offset(x: 10, y: 2)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .onChange(of: isEditing) { _, editing in
            if editing {
                jiggleAngle = -1.8
                withAnimation(.easeInOut(duration: 0.12).repeatForever(autoreverses: true)) {
                    jiggleAngle = 1.8
                }
            } else {
                withAnimation(.easeOut(duration: 0.12)) {
                    jiggleAngle = 0
                }
            }
        }
        .onAppear {
            if isEditing {
                jiggleAngle = -1.8
                withAnimation(.easeInOut(duration: 0.12).repeatForever(autoreverses: true)) {
                    jiggleAngle = 1.8
                }
            }
        }
        .contextMenu {
            Button("打开", action: onLaunch)
            Button("在访达中显示", action: onRevealInFinder)
            if let extraContextMenu {
                extraContextMenu()
            }
            Divider()
            Button(isEditing ? "完成编辑" : "整理与卸载…", action: onEnterEditMode)
            if canUninstall {
                Button("移到废纸篓…", role: .destructive, action: onRequestUninstall)
            }
        }
    }
}

private struct LaunchpadFolderCell: View {
    let folder: AppFolder
    let apps: [AppItem]
    let isDropTargeted: Bool
    let onOpen: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onOpen) {
            VStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.white.opacity(isDropTargeted ? 0.34 : 0.20))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(.white.opacity(isDropTargeted ? 0.75 : 0.32), lineWidth: isDropTargeted ? 1.5 : 0.8)
                        )
                        .frame(width: 78, height: 78)
                        .shadow(color: .black.opacity(0.30), radius: 10, y: 5)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(18), spacing: 4), count: 3),
                        spacing: 4
                    ) {
                        ForEach(Array(apps.prefix(9))) { app in
                            Image(nsImage: AppIconCache.shared.icon(for: app))
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 18, height: 18)
                        }
                    }
                    .frame(width: 64, height: 64)
                }
                .frame(width: 90, height: 90)
                .scaleEffect(isHovered ? 1.07 : 1.0)
                .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isHovered)

                Text(folder.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .shadow(color: .black.opacity(0.65), radius: 3, y: 1)
            }
            .frame(width: 114, height: 120)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

public struct LaunchpadView: View {
    @Bindable var viewModel: LaunchpadViewModel
    let onDismiss: () -> Void

    @FocusState private var isSearchFocused: Bool
    @GestureState private var isDragging = false
    @State private var draggedAppID: String?
    @State private var dragSourceFolderID: String?
    @State private var dragTranslation = CGSize.zero
    @State private var entryFrames: [String: CGRect] = [:]
    @State private var dropTargetEntryID: String?
    @State private var editingFolderName: String = ""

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
                if viewModel.openedFolderID != nil {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                        viewModel.openedFolderID = nil
                    }
                } else if viewModel.isEditing {
                    withAnimation(.easeOut(duration: 0.16)) {
                        viewModel.isEditing = false
                    }
                } else {
                    onDismiss()
                }
            }

            VStack(spacing: 24) {
                topBar
                    .padding(.top, 42)

                if viewModel.currentPageEntries.isEmpty {
                    emptyStateView
                } else {
                    appGrid
                        .blur(radius: viewModel.openedFolder != nil ? 10 : 0)
                        .opacity(viewModel.openedFolder != nil ? 0.35 : 1)
                        .allowsHitTesting(viewModel.openedFolder == nil)
                }

                pageIndicator
                    .padding(.bottom, 34)
                    .opacity(viewModel.openedFolder != nil ? 0 : 1)
            }
            .padding(.horizontal, 72)

            if let folder = viewModel.openedFolder {
                folderOverlay(folder)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }

            if let draggedAppID,
               let app = viewModel.appsByID[draggedAppID],
               let frame = entryFrames["app:\(draggedAppID)"] {
                VStack(spacing: 9) {
                    Image(nsImage: AppIconCache.shared.icon(for: app))
                        .resizable()
                        .frame(width: 80, height: 80)
                        .frame(width: 90, height: 90)
                    Text(app.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .frame(width: 114, height: 120)
                .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
                .position(
                    x: frame.midX + dragTranslation.width,
                    y: frame.midY + dragTranslation.height
                )
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .coordinateSpace(name: "launchpad")
        .onPreferenceChange(LaunchpadEntryFrames.self) { entryFrames = $0 }
        .onChange(of: isDragging) { _, dragging in
            if !dragging { clearDrag() }
        }
        .onChange(of: viewModel.currentPage) { _, _ in clearDrag() }
        .onChange(of: viewModel.searchText) { _, _ in clearDrag() }
        .onChange(of: viewModel.openedFolderID) { _, _ in clearDrag() }
        .onDisappear { clearDrag() }
        .alert(
            "移到废纸篓",
            isPresented: Binding(
                get: { viewModel.pendingUninstallApp != nil },
                set: { if !$0 { viewModel.pendingUninstallApp = nil } }
            ),
            presenting: viewModel.pendingUninstallApp
        ) { _ in
            Button("移到废纸篓", role: .destructive) {
                viewModel.confirmUninstall()
            }
            Button("取消", role: .cancel) {
                viewModel.pendingUninstallApp = nil
            }
        } message: { app in
            Text("确定要将“\(app.name)”移到废纸篓吗？你可以随时从废纸篓恢复。")
        }
        .onAppear {
            isSearchFocused = true
        }
        .onKeyPress(.escape) {
            if viewModel.openedFolderID != nil {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                    viewModel.openedFolderID = nil
                }
            } else if viewModel.isEditing {
                withAnimation(.easeOut(duration: 0.16)) {
                    viewModel.isEditing = false
                }
            } else if !viewModel.searchText.isEmpty {
                viewModel.searchText = ""
            } else {
                onDismiss()
            }
            return .handled
        }
        .onKeyPress(.return) {
            if viewModel.isSearching {
                viewModel.launchFirstSearchResult(onDismiss: onDismiss)
                return .handled
            }
            return .ignored
        }
        .onKeyPress(.leftArrow) {
            guard viewModel.openedFolderID == nil else { return .ignored }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                viewModel.previousPage()
            }
            return .handled
        }
        .onKeyPress(.rightArrow) {
            guard viewModel.openedFolderID == nil else { return .ignored }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                viewModel.nextPage()
            }
            return .handled
        }
    }

    private var topBar: some View {
        ZStack {
            searchBar

            HStack {
                Spacer()
                if viewModel.isEditing {
                    Button("完成") {
                        withAnimation(.easeOut(duration: 0.16)) {
                            viewModel.isEditing = false
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.white.opacity(0.22)))
                }
            }
            .frame(maxWidth: 1200)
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

        return LazyVGrid(columns: gridColumns, spacing: 24) {
            ForEach(viewModel.currentPageEntries) { entry in
                entryView(for: entry)
                    .background {
                        GeometryReader { geometry in
                            Color.clear.preference(
                                key: LaunchpadEntryFrames.self,
                                value: [entry.id: geometry.frame(in: .named("launchpad"))]
                            )
                        }
                    }
            }
        }
        .frame(maxWidth: 1200, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: viewModel.currentPage)
    }

    @ViewBuilder
    private func entryView(for entry: LaunchpadEntry) -> some View {
        switch entry {
        case .app(let appID):
            if let app = viewModel.appsByID[appID] {
                LaunchpadAppCell(
                    app: app,
                    icon: AppIconCache.shared.icon(for: app),
                    isEditing: viewModel.isEditing,
                    canUninstall: viewModel.canUninstall(app),
                    isDropTargeted: dropTargetEntryID == entry.id,
                    onLaunch: {
                        viewModel.launch(app, onDismiss: onDismiss)
                    },
                    onEnterEditMode: {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            viewModel.isEditing.toggle()
                        }
                    },
                    onRequestUninstall: {
                        viewModel.requestUninstall(app)
                    },
                    onRevealInFinder: {
                        viewModel.revealInFinder(app)
                        onDismiss()
                    },
                    extraContextMenu: nil
                )
                .opacity(draggedAppID == app.id ? 0.25 : 1)
                .highPriorityGesture(appDragGesture(for: app.id))
            }

        case .folder(let folder):
            let folderApps = folder.appIDs.compactMap { viewModel.appsByID[$0] }
            LaunchpadFolderCell(
                folder: folder,
                apps: folderApps,
                isDropTargeted: dropTargetEntryID == entry.id,
                onOpen: {
                    editingFolderName = folder.name
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                        viewModel.openedFolderID = folder.id
                    }
                }
            )
        }
    }

    private func appDragGesture(for appID: String, inFolder folderID: String? = nil) -> some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named("launchpad"))
            .updating($isDragging) { _, dragging, _ in dragging = true }
            .onChanged { value in
                guard !viewModel.isSearching, viewModel.openedFolderID == folderID else { return }
                draggedAppID = appID
                dragSourceFolderID = folderID
                dragTranslation = value.translation
                if folderID == nil {
                    dropTargetEntryID = LaunchpadDropTarget.entryID(
                        at: value.location, sourceAppID: appID, frames: entryFrames
                    )
                }
            }
            .onEnded { value in
                defer { clearDrag() }
                // Folder contents can't be reordered. A recognized drag of one always extracts it,
                // regardless of where the pointer is released or when SwiftUI resets GestureState.
                guard !viewModel.isSearching else { return }
                if let folderID {
                    if viewModel.removeAppFromFolder(appID: appID, folderID: folderID) {
                        viewModel.openedFolderID = nil
                    }
                } else if viewModel.openedFolderID == nil,
                          let targetID = LaunchpadDropTarget.entryID(
                        at: value.location, sourceAppID: appID, frames: entryFrames
                      ) {
                    _ = viewModel.mergeApp(sourceAppID: appID, ontoTargetEntryID: targetID)
                }
            }
    }

    private func clearDrag() {
        draggedAppID = nil
        dragSourceFolderID = nil
        dragTranslation = .zero
        dropTargetEntryID = nil
    }

    private func folderOverlay(_ folder: AppFolder) -> some View {
        let folderApps = folder.appIDs.compactMap { viewModel.appsByID[$0] }
        let columns = Array(repeating: GridItem(.flexible(minimum: 100, maximum: 130), spacing: 20), count: 4)

        return VStack(spacing: 24) {
            TextField("文件夹名称", text: $editingFolderName)
                .textFieldStyle(.plain)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
                .onSubmit {
                    viewModel.renameFolder(folderID: folder.id, newName: editingFolderName)
                }
                .onChange(of: editingFolderName) { _, newValue in
                    viewModel.renameFolder(folderID: folder.id, newName: newValue)
                }

            ScrollView {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(folderApps) { app in
                        folderAppCell(app, in: folder)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 24)
            }
            .frame(width: 620, height: 420)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.white.opacity(0.16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(.white.opacity(0.28), lineWidth: 1)
                    )
            )
            .shadow(color: .black.opacity(0.45), radius: 32, y: 12)
            .overlay(alignment: .bottom) {
                if dragSourceFolderID == folder.id {
                    Text("松手即可移出文件夹")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.bottom, 10)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func folderAppCell(_ app: AppItem, in folder: AppFolder) -> some View {
        LaunchpadAppCell(
            app: app,
            icon: AppIconCache.shared.icon(for: app),
            isEditing: viewModel.isEditing,
            canUninstall: viewModel.canUninstall(app),
            isDropTargeted: false,
            onLaunch: {
                viewModel.launch(app, onDismiss: onDismiss)
            },
            onEnterEditMode: {
                withAnimation(.easeInOut(duration: 0.16)) {
                    viewModel.isEditing.toggle()
                }
            },
            onRequestUninstall: {
                viewModel.requestUninstall(app)
            },
            onRevealInFinder: {
                viewModel.revealInFinder(app)
                onDismiss()
            },
            extraContextMenu: {
                AnyView(
                    Button("移出文件夹") {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                            _ = viewModel.removeAppFromFolder(appID: app.id, folderID: folder.id)
                        }
                    }
                )
            }
        )
        .background {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: LaunchpadEntryFrames.self,
                    value: ["app:\(app.id)": geometry.frame(in: .named("launchpad"))]
                )
            }
        }
        .opacity(draggedAppID == app.id ? 0.25 : 1)
        .highPriorityGesture(appDragGesture(for: app.id, inFolder: folder.id))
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
