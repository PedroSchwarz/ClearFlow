//
//  AdaptiveHomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI

struct AdaptiveHomeScreen: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    var body: some View {
        if horizontalSizeClass == .regular {
            SplitHomeScreen()
        } else {
            HomeScreen()
        }
    }
}

#Preview {
    AdaptiveHomeScreen()
}
