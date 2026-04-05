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
                    guard let rawData = try await value?.loadTransferable(type: Data.self)
                    else { return }
                    
                    guard let compressed = await Task.detached(operation: {
                        compressImageData(rawData)
                    }).value else { return }
                    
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
    @State private var existingImages: [Data] = []
    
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
                        .contentShape(.rect)
                }
                .buttonStyle(.glass)
                
                if images.isEmpty == false {
                    Button {
                        selectedImages = []
                        existingImages = []
                        onImagesChanged([])
                    } label: {
                        Image(systemName: "xmark")
                            .contentShape(.rect)
                    }
                    .buttonStyle(.glass)
                    .tint(.red)
                }
            }
        }
        .onAppear { existingImages = images }
        .onChange(of: selectedImages) { _, newItems in
            guard newItems.isEmpty == false else { return }
            Task {
                // Load transferable data on the main actor (required by PhotosPickerItem)
                var rawData: [Data] = []
                for item in newItems {
                    guard let data = try await item.loadTransferable(type: Data.self)
                    else { continue }
                    rawData.append(data)
                }
                
                // Compress images concurrently off the main thread
                let compressed = await withTaskGroup(of: Data?.self, returning: [Data].self) { group in
                    for data in rawData {
                        group.addTask {
                            compressImageData(data)
                        }
                    }
                    var results: [Data] = []
                    for await result in group {
                        if let result { results.append(result) }
                    }
                    return results
                }
                
                existingImages = []
                onImagesChanged(compressed)
            }
        }
    }
}

#Preview {
    ImagePicker(data: nil) { _ in }
}
