////
////  ScreenBackground.swift
////  ClearFlow
////
////  Created by Pedro Schwarz Rodrigues on 01/04/26.
////

import SwiftUI

struct ScreenBackground<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    
    private let skyDelay = Double.random(in: 0...0.5)
    private let sunsetDelay = Double.random(in: 0...0.5)
    
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        ZStack(alignment: .topLeading) {
//            Circle()
//                .fill(.sky.opacity(colorScheme == .dark ? 0.5 : 0.2))
//                .frame(width: 400, height: 400)
//                .blur(radius: 50)
//                .phaseAnimator([false, true]) { content, phase in
//                    content
//                        .scaleEffect(phase ? 1.08 : 1.0)
//                        .offset(
//                            x: phase ? -90 : -100,
//                            y: phase ? -90 : -100
//                        )
//                } animation: { phase in
//                        .easeInOut(duration: 4.0).delay(skyDelay)
//                }
//                .ignoresSafeArea(edges: [.top])
//            
//            Circle()
//                .fill(.sunset.opacity(0.5))
//                .frame(width: 250, height: 250)
//                .blur(radius: 50)
//                .phaseAnimator([false, true]) { content, phase in
//                    content
//                        .scaleEffect(phase ? 1.12 : 0.98)
//                        .offset(
//                            x: phase ? -95 : -105,
//                            y: phase ? -95 : -105
//                        )
//                } animation: { phase in
//                        .easeInOut(duration: 3.5).delay(sunsetDelay)
//                }
//                .ignoresSafeArea(edges: [.top])
            
            content()
        }
        .readableScrollContent()
    }
}

#Preview {
    ScreenBackground { EmptyView() }
}

import SwiftUI

// MARK: - Animated Shape Model

private struct BackgroundShape: Identifiable {
    let id = UUID()
    let kind: ShapeKind
    let color: Color
    let size: CGFloat
    let blurRadius: CGFloat
    let opacity: Double
    let anchorX: CGFloat   // 0–1 relative to screen width
    let anchorY: CGFloat   // 0–1 relative to screen height
    let animDuration: Double
    let animDelay: Double
    let scaleMin: CGFloat
    let scaleMax: CGFloat
    let offsetDX: CGFloat  // delta applied on phase=true
    let offsetDY: CGFloat
    
    enum ShapeKind {
        case circle, ellipse, roundedRect(cornerRadius: CGFloat)
    }
    
    static func randomSet(count: Int, palette: [Color]) -> [BackgroundShape] {
        (0..<count).map { index in
            let size = CGFloat.random(in: 100...300)
            let (anchorX, anchorY) = edgeAnchor(for: index, total: count)
            return BackgroundShape(
                kind: randomKind(),
                color: palette.randomElement() ?? .blue,
                size: size,
                blurRadius: CGFloat.random(in: 30...60),
                opacity: Double.random(in: 0.25...0.45),
                anchorX: anchorX,
                anchorY: anchorY,
                animDuration: Double.random(in: 3.0...6.0),
                animDelay: Double.random(in: 0.0...1.0),
                scaleMin: CGFloat.random(in: 0.90...1.00),
                scaleMax: CGFloat.random(in: 1.05...1.15),
                offsetDX: CGFloat.random(in: -15...15),
                offsetDY: CGFloat.random(in: -15...15)
            )
        }
    }
    
    /// Distributes shapes across the 4 edges so they stay near borders.
    private static func edgeAnchor(for index: Int, total: Int) -> (CGFloat, CGFloat) {
        // Cycle through edges: top, bottom, left, right
        let edge = index % 4
        switch edge {
        case 0: // top edge — random X, Y near 0
            return (CGFloat.random(in: 0.1...0.9), CGFloat.random(in: 0.0...0.15))
        case 1: // bottom edge — random X, Y near 1
            return (CGFloat.random(in: 0.1...0.9), CGFloat.random(in: 0.85...1.0))
        case 2: // left edge — X near 0, random Y
            return (CGFloat.random(in: 0.0...0.15), CGFloat.random(in: 0.1...0.9))
        default: // right edge — X near 1, random Y
            return (CGFloat.random(in: 0.85...1.0), CGFloat.random(in: 0.1...0.9))
        }
    }
    
    private static func randomKind() -> ShapeKind {
        switch Int.random(in: 0...2) {
        case 0: return .circle
        case 1: return .ellipse
        default: return .roundedRect(cornerRadius: CGFloat.random(in: 30...80))
        }
    }
}

// MARK: - Single Animated Blob

private struct AnimatedBlob: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    let shape: BackgroundShape
    
    var body: some View {
        GeometryReader { geo in
            let x = shape.anchorX * geo.size.width
            let y = shape.anchorY * geo.size.height
            
            blobShape
                .fill(shape.color.opacity(shape.opacity))
                .frame(width: shape.size, height: shape.size)
                .blur(radius: shape.blurRadius)
                .phaseAnimator(reduceMotion ? [false] : [false, true]) { content, phase in
                    content
                        .scaleEffect(phase ? shape.scaleMax : shape.scaleMin)
                        .offset(
                            x: x - shape.size / 2 + (phase ? shape.offsetDX : 0),
                            y: y - shape.size / 2 + (phase ? shape.offsetDY : 0)
                        )
                } animation: { _ in
                        .easeInOut(duration: shape.animDuration).delay(shape.animDelay)
                }
        }
    }
    
    private var blobShape: AnyShape {
        switch shape.kind {
        case .circle:
            AnyShape(Circle())
        case .ellipse:
            AnyShape(Ellipse())
        case .roundedRect(let r):
            AnyShape(RoundedRectangle(cornerRadius: r, style: .continuous))
        }
    }
}

// MARK: - Screen Background

struct GeometricScreenBackground<Content: View>: View {
    /// Change or extend this palette to match your app's brand colours.
    private let palette: [Color] = [.sky, .sunset, .career, .places, .goods]
    
    /// Shapes are captured once at init so they stay stable across re-renders.
    private let shapes: [BackgroundShape]
    
    @ViewBuilder let content: () -> Content
    
    init(extraShapeCount: Int = 4, @ViewBuilder content: @escaping () -> Content) {
        // 2 original shapes + N random extras
        shapes = BackgroundShape.randomSet(count: 1 + extraShapeCount, palette: [.sky, .sunset, .career, .places, .goods])
        self.content = content
    }
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            // Render every blob below content
            ForEach(shapes) { shape in
                AnimatedBlob(shape: shape)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            
            content()
        }
    }
}

// MARK: - Preview

#Preview {
    GeometricScreenBackground {
        VStack {
            Text("ClearFlow")
                .font(.largeTitle.bold())
                .padding()
            Spacer()
        }
    }
}
