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
