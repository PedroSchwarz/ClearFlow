//
//  FullScreenImageCarousel.swift
//  ClearFlow
//

import SwiftUI

struct FullScreenImageCarousel: View {
    let images: [Data]
    @Binding var selectedIndex: Int
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            TabView(selection: $selectedIndex) {
                ForEach(images.indices, id: \.self) { index in
                    ZoomableImageView(data: images[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(.white)
                    }
                }
                
                ToolbarItem(placement: .principal) {
                    Text("\(selectedIndex + 1) / \(images.count)")
                        .foregroundStyle(.white)
                        .font(.subheadline)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .colorScheme(.dark)
    }
}

// MARK: - Zoomable Image View

private struct ZoomableImageView: View {
    let data: Data
    
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    
    var body: some View {
        GeometryReader { geometry in
            if let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .clipShape(.rect(cornerRadius: 12))
                    .scaledToFit()
                    .scaleEffect(scale)
                    .offset(offset)
                    .padding()
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
                    .gesture(
                        MagnifyGesture()
                            .onChanged { value in
                                let newScale = lastScale * value.magnification
                                scale = max(1.0, min(newScale, 5.0))
                            }
                            .onEnded { _ in
                                if scale <= 1.0 {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        scale = 1.0
                                        offset = .zero
                                        lastOffset = .zero
                                    }
                                }
                                lastScale = scale
                            }
                    )
                    .simultaneousGesture(
                        DragGesture()
                            .onChanged { value in
                                guard scale > 1.0 else { return }
                                offset = CGSize(
                                    width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height
                                )
                            }
                            .onEnded { _ in
                                lastOffset = offset
                            }
                    )
            }
        }
    }
}
