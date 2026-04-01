//
//  ScreenBackground.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI


import SwiftUI

struct ScreenBackground<Content: View>: View {
    private let skyDelay = Double.random(in: 0...0.5)
    private let sunsetDelay = Double.random(in: 0...0.5)
    
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle()
                .fill(.sky.opacity(0.5))
                .frame(width: 400, height: 400)
                .blur(radius: 50)
                .phaseAnimator([false, true]) { content, phase in
                    content
                        .scaleEffect(phase ? 1.08 : 1.0)
                        .offset(
                            x: phase ? -90 : -100,
                            y: phase ? -90 : -100
                        )
                } animation: { phase in
                        .easeInOut(duration: 4.0).delay(skyDelay)
                }
                .ignoresSafeArea(edges: [.top])
            
            Circle()
                .fill(.sunset.opacity(0.5))
                .frame(width: 250, height: 250)
                .blur(radius: 50)
                .phaseAnimator([false, true]) { content, phase in
                    content
                        .scaleEffect(phase ? 1.12 : 0.98)
                        .offset(
                            x: phase ? -95 : -105,
                            y: phase ? -95 : -105
                        )
                } animation: { phase in
                        .easeInOut(duration: 3.5).delay(sunsetDelay)
                }
                .ignoresSafeArea(edges: [.top])
            
            content()
        }
    }
}

#Preview {
    ScreenBackground { EmptyView() }
}
