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
nonisolated func compressImageData(
    _ data: Data,
    maxDimension: CGFloat = 800,
    compressionQuality: CGFloat = 0.75
) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
          let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { return nil }
    
    let width = CGFloat(cgImage.width)
    let height = CGFloat(cgImage.height)
    let maxSide = max(width, height)
    
    let scale = maxSide > maxDimension ? maxDimension / maxSide : 1.0
    let newWidth = Int(width * scale)
    let newHeight = Int(height * scale)
    
    guard let colorSpace = cgImage.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
              data: nil,
              width: newWidth,
              height: newHeight,
              bitsPerComponent: 8,
              bytesPerRow: 0,
              space: colorSpace,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          )
    else { return nil }
    
    context.interpolationQuality = .high
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: newWidth, height: newHeight))
    
    guard let resized = context.makeImage() else { return nil }
    
    let destinationData = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(
        destinationData as CFMutableData,
        "public.jpeg" as CFString,
        1,
        nil
    ) else { return nil }
    
    let options: [CFString: Any] = [
        kCGImageDestinationLossyCompressionQuality: compressionQuality
    ]
    CGImageDestinationAddImage(destination, resized, options as CFDictionary)
    
    guard CGImageDestinationFinalize(destination) else { return nil }
    
    return destinationData as Data
}
