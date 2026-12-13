//
//  View+Extensions.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI

extension View {
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }

    /// Limits scroll content to a readable width on wide windows (iPad, unfolded iPhone)
    /// by adding horizontal content margins, so List swipe actions keep working.
    func readableScrollContent(maxWidth: CGFloat = 720) -> some View {
        modifier(ReadableScrollContentModifier(maxWidth: maxWidth))
    }
}

private struct ReadableScrollContentModifier: ViewModifier {
    let maxWidth: CGFloat

    @State private var containerWidth: CGFloat = 0

    private var horizontalMargin: CGFloat {
        max(0, (containerWidth - maxWidth) / 2)
    }

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, horizontalMargin, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { containerWidth = $0 }
    }
}

extension View {
    /// Gives a split view's sidebar column the app's plain background, in
    /// place of the system's grey sidebar color, so the task and project
    /// lists look the same as on iPhone.
    func sidebarColumnBackground() -> some View {
        containerBackground(Color(uiColor: .systemBackground), for: .navigation)
    }
}

extension View {
    /// Colors the view like `foregroundStyle(color)`, and moves the color toward
    /// the label color when Increase Contrast is on, so small tinted text stays legible.
    func contrastAwareForeground(_ color: Color) -> some View {
        modifier(ContrastAwareForegroundModifier(color: color))
    }
}

private struct ContrastAwareForegroundModifier: ViewModifier {
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    let color: Color

    func body(content: Content) -> some View {
        content
            .foregroundStyle(colorSchemeContrast == .increased ? color.mix(with: .primary, by: 0.4) : color)
    }
}
