import SwiftUI

public struct ClassicTrafficLightsView: View {
    public let diameter: CGFloat
    public let spacing: CGFloat
    public let isActive: Bool
    public let alwaysShowGlyphs: Bool
    public let availableKinds: Set<TrafficLightKind>
    public let onPress: (TrafficLightKind) -> Void

    @State private var isHoveringGroup = false
    @State private var pressedKind: TrafficLightKind?

    public init(
        diameter: CGFloat = 12,
        spacing: CGFloat = 8,
        isActive: Bool = true,
        alwaysShowGlyphs: Bool = false,
        availableKinds: Set<TrafficLightKind> = Set(TrafficLightKind.allCases),
        onPress: @escaping (TrafficLightKind) -> Void
    ) {
        self.diameter = diameter
        self.spacing = spacing
        self.isActive = isActive
        self.alwaysShowGlyphs = alwaysShowGlyphs
        self.availableKinds = availableKinds
        self.onPress = onPress
    }

    public var body: some View {
        HStack(spacing: spacing) {
            ForEach(TrafficLightKind.allCases, id: \.self) { kind in
                if availableKinds.contains(kind) {
                    buttonDot(for: kind)
                }
            }
        }
        .padding(2)
        .onHover { hovering in
            isHoveringGroup = hovering
        }
    }

    private func buttonDot(for kind: TrafficLightKind) -> some View {
        let showGlyph = isHoveringGroup || alwaysShowGlyphs
        let isPressed = pressedKind == kind
        let palette = paletteFor(kind: kind, isActive: isActive)

        return Button {
            onPress(kind)
        } label: {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [palette.top, palette.bottom],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.white.opacity(isActive ? 0.34 : 0.12), .clear],
                                    center: UnitPoint(x: 0.5, y: 0.84),
                                    startRadius: 0,
                                    endRadius: diameter * 0.65
                                )
                            )
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(isActive ? 0.45 : 0.2), palette.border],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 0.75
                            )
                    )
                    .brightness(isPressed ? -0.14 : 0)

                if showGlyph {
                    glyphView(for: kind)
                        .foregroundStyle(palette.glyph)
                }
            }
            .frame(width: diameter, height: diameter)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressedKind = kind }
                .onEnded { _ in pressedKind = nil }
        )
    }

    @ViewBuilder
    private func glyphView(for kind: TrafficLightKind) -> some View {
        let iconSize = max(6, diameter * 0.52)
        switch kind {
        case .close:
            Image(systemName: "xmark")
                .font(.system(size: iconSize, weight: .bold))
        case .minimize:
            Image(systemName: "minus")
                .font(.system(size: iconSize, weight: .bold))
        case .zoom:
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.system(size: iconSize * 0.88, weight: .bold))
        }
    }

    private struct DotPalette {
        let top: Color
        let bottom: Color
        let border: Color
        let glyph: Color
    }

    private func paletteFor(kind: TrafficLightKind, isActive: Bool) -> DotPalette {
        guard isActive else {
            return DotPalette(
                top: Color(red: 0.62, green: 0.62, blue: 0.64),
                bottom: Color(red: 0.50, green: 0.50, blue: 0.52),
                border: Color.black.opacity(0.22),
                glyph: Color.black.opacity(0.45)
            )
        }

        switch kind {
        case .close:
            return DotPalette(
                top: Color(red: 1.00, green: 0.42, blue: 0.38),
                bottom: Color(red: 0.96, green: 0.29, blue: 0.26),
                border: Color(red: 0.78, green: 0.16, blue: 0.14),
                glyph: Color(red: 0.34, green: 0.04, blue: 0.02)
            )
        case .minimize:
            return DotPalette(
                top: Color(red: 1.00, green: 0.78, blue: 0.24),
                bottom: Color(red: 0.96, green: 0.66, blue: 0.08),
                border: Color(red: 0.78, green: 0.50, blue: 0.04),
                glyph: Color(red: 0.42, green: 0.24, blue: 0.01)
            )
        case .zoom:
            return DotPalette(
                top: Color(red: 0.22, green: 0.85, blue: 0.30),
                bottom: Color(red: 0.11, green: 0.71, blue: 0.18),
                border: Color(red: 0.07, green: 0.52, blue: 0.12),
                glyph: Color(red: 0.02, green: 0.28, blue: 0.04)
            )
        }
    }
}
