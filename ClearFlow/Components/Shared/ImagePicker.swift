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
                .accessibilityLabel("Remove Image")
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
        .onChange(of: selectedImages) { _, newItems in
            guard newItems.isEmpty == false else { return }
            Task {
                var rawData: [Data] = []
                for item in newItems {
                    guard let data = try await item.loadTransferable(type: Data.self)
                    else { continue }
                    rawData.append(data)
                }
                
                let compressed = await Task.detached {
                    await withTaskGroup(of: Data?.self, returning: [Data].self) { group in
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
                }.value
                
                selectedImages = []
                onImagesChanged(images + compressed)
            }
        }
    }
}


struct MultiImagePickerCircularButton: View {
    @State private var selectedImages: [PhotosPickerItem] = []
    
    let images: [Data]
    let onImagesChanged: ([Data]) -> Void
    
    var body: some View {
        PhotosPicker(
            selection: $selectedImages,
            maxSelectionCount: 10,
            matching: .images,
            photoLibrary: .shared()
        ) {
            Label("Attach images", systemImage: "photo")
                .labelStyle(.iconOnly)
                .contentShape(.circle)
        }
        .buttonBorderShape(.circle)
        .buttonStyle(.glass)
        .controlSize(.large)
        .onChange(of: selectedImages) { _, newItems in
            guard newItems.isEmpty == false else { return }
            Task {
                var rawData: [Data] = []
                for item in newItems {
                    guard let data = try await item.loadTransferable(type: Data.self)
                    else { continue }
                    rawData.append(data)
                }
                
                let compressed = await Task.detached {
                    await withTaskGroup(of: Data?.self, returning: [Data].self) { group in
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
                }.value
                
                selectedImages = []
                onImagesChanged(images + compressed)
            }
        }
    }
}

struct MultiImagePickerToolbarItem: View {
    @State private var selectedImages: [PhotosPickerItem] = []
    
    let images: [Data]
    let onImagesChanged: ([Data]) -> Void
    
    var body: some View {
        PhotosPicker(
            selection: $selectedImages,
            maxSelectionCount: 10,
            matching: .images,
            photoLibrary: .shared()
        ) {
            Label("Attach images", systemImage: "photo")
                .labelStyle(.iconOnly)
                .contentShape(.circle)
        }
        .onChange(of: selectedImages) { _, newItems in
            guard newItems.isEmpty == false else { return }
            Task {
                var rawData: [Data] = []
                for item in newItems {
                    guard let data = try await item.loadTransferable(type: Data.self)
                    else { continue }
                    rawData.append(data)
                }
                
                let compressed = await Task.detached {
                    await withTaskGroup(of: Data?.self, returning: [Data].self) { group in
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
                }.value
                
                selectedImages = []
                onImagesChanged(images + compressed)
            }
        }
    }
}


#Preview {
    ImagePicker(data: nil) { _ in }
}
