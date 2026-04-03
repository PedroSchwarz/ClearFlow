//
//  ImagePicker.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import PhotosUI

struct ImagePicker: View {
    @State private var selectedImage: PhotosPickerItem? = nil
    
    let data: Data?
    let onImageSelected: (Data?) -> Void
    
    var body: some View {
        HStack {
            PhotosPicker(
                selection: $selectedImage,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Text("Select an Image")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .onChange(of: selectedImage) { _, value in
                Task {
                    guard let data = try await value?.loadTransferable(type: Data.self),
                          let uiImage = UIImage(data: data),
                          let compressed = uiImage.compressedData()
                    else { return }
                    
                    onImageSelected(compressed)
                }
            }
            
            if data != nil || selectedImage != nil {
                Button {
                    selectedImage = nil
                    onImageSelected(nil)
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.glass)
                .tint(.red)
            }
        }
        .onChange(of: data, { oldValue, newValue in
            if newValue == nil && selectedImage != nil {
                selectedImage = nil
            }
        })
    }
}

struct MultiImagePicker: View {
    @State private var selectedImages: [PhotosPickerItem] = []
    
    let images: [Data]
    let onImagesChanged: ([Data]) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                PhotosPicker(
                    selection: $selectedImages,
                    maxSelectionCount: 10,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Text("Select Images")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                
                if images.isEmpty == false {
                    Button {
                        selectedImages = []
                        onImagesChanged([])
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(.glass)
                    .tint(.red)
                }
            }
        }
        .onChange(of: selectedImages) { _, newItems in
            Task {
                var compressed: [Data] = []
                for item in newItems {
                    guard let data = try await item.loadTransferable(type: Data.self),
                          let uiImage = UIImage(data: data),
                          let compressedData = uiImage.compressedData()
                    else { continue }
                    compressed.append(compressedData)
                }
                onImagesChanged(compressed)
            }
        }
    }
}

#Preview {
    ImagePicker(data: nil) { _ in }
}
