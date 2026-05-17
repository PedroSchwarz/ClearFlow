//
//  UnlockAppScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI

struct UnlockAppScreen: View {
    let onUnlock: () -> Void
    
    @State private var unlockTrigger = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Tap the **Unlock App** button to access your data")
                .multilineTextAlignment(.center)
                .tracking(1)
            
            Button {
                unlockTrigger.toggle()
                onUnlock()
            } label: {
                Text("Unlock App")
                    .font(.title3)
                    .padding(.horizontal)
            }
            .buttonStyle(.glass)
            .sensoryFeedback(.impact(weight: .medium), trigger: unlockTrigger)
        }
        .padding()
    }
}

#Preview {
    UnlockAppScreen { }
}
