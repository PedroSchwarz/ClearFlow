//
//  UIImage+Extensions.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import Foundation
import UIKit

extension UIImage {
    func resized(maxDimension: CGFloat) -> UIImage {
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return self }
        
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    
    func compressedData(
        maxDimension: CGFloat = 800,
        compressionQuality: CGFloat = 0.75
    ) -> Data? {
        let resizedImage = resized(maxDimension: maxDimension)
        return resizedImage.jpegData(compressionQuality: compressionQuality)
    }
}

/// Compresses raw image data using CoreGraphics — safe to call off the main thread.
/// Uses CGImageSourceCreateThumbnailAtIndex with kCGImageSourceCreateThumbnailWithTransform
/// to automatically apply EXIF orientation, so the output always matches the visual orientation.
nonisolated func compressImageData(
    _ data: Data,
    maxDimension: CGFloat = 800,
    compressionQuality: CGFloat = 0.75
) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    
    // Create a resized thumbnail that respects EXIF orientation automatically
    let thumbnailOptions: [CFString: Any] = [
        kCGImageSourceThumbnailMaxPixelSize: maxDimension,
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true
    ]
    
    guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary)
    else { return nil }
    
    // Strip alpha channel — JPEG doesn't support transparency,
    // and passing an alpha image causes a warning and doubles decode memory.
    let width = thumbnail.width
    let height = thumbnail.height
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else { return nil }
    
    context.draw(thumbnail, in: CGRect(x: 0, y: 0, width: width, height: height))
    guard let cgImage = context.makeImage() else { return nil }
    
    // Encode as JPEG with the desired compression quality
    let destinationData = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(
        destinationData as CFMutableData,
        "public.jpeg" as CFString,
        1,
        nil
    ) else { return nil }
    
    let encodingOptions: [CFString: Any] = [
        kCGImageDestinationLossyCompressionQuality: compressionQuality
    ]
    CGImageDestinationAddImage(destination, cgImage, encodingOptions as CFDictionary)
    
    guard CGImageDestinationFinalize(destination) else { return nil }
    
    return destinationData as Data
}
