//
//  SplashScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI

struct SplashScreen: View {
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
                    LinearGradient(
                        gradient: .init(
                            colors: colors
                        ),
                        startPoint: startPoint,
                        endPoint: endPoint
                    )
                }
            
            Text("Minimalist Daily Tasks Tracker")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .onAppear() {
            withAnimation(.linear(duration: 2.5).delay(0.25).repeatForever(autoreverses: false)) {
                isInitialState = false
            }
        }
    }
}

#Preview {
    SplashScreen()
}
