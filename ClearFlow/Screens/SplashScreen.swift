//
//  SplashScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI

struct SplashScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @State var isInitialState: Bool = true
    
    let colors: [Color] = [
        .black.opacity(0.4),
        .black,
        .black.opacity(0.4)
    ]
    
    var startPoint: UnitPoint {
        return isInitialState ?
            .init(x: -1, y: 1) :
            .init(x: 1, y: 1)
    }
    
    var endPoint: UnitPoint {
        return isInitialState ?
            .init(x: 0, y: 0) :
            .init(x: 1.3, y: 1.3)
    }
    
    var body: some View {
        VStack {
            Text("ClearFlow")
                .font(.largeTitle)
                .bold()
                .mask {
                    if reduceMotion {
                        Rectangle()
                    } else {
                        LinearGradient(
                            gradient: .init(
                                colors: colors
                            ),
                            startPoint: startPoint,
                            endPoint: endPoint
                        )
                    }
                }
            
            Text("Minimalist Daily Tasks Tracker")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .onAppear() {
            guard reduceMotion == false else { return }
            withAnimation(.linear(duration: 2.5).delay(0.25).repeatForever(autoreverses: false)) {
                isInitialState = false
            }
        }
    }
}

#Preview {
    SplashScreen()
}
