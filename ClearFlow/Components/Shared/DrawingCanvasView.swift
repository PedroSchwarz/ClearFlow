//
//  DrawingCanvasView.swift
//  ClearFlow
//

import SwiftUI
import PencilKit

struct DrawingCanvasView: UIViewRepresentable {
    @Binding var drawingData: Data?
    var onCanvasReady: ((PKCanvasView) -> Void)?
    
    func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        canvasView.drawingPolicy = .anyInput
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.delegate = context.coordinator
        
        // Load existing drawing
        if let data = drawingData, let drawing = try? PKDrawing(data: data) {
            canvasView.drawing = drawing
        }
        
        // Set up tool picker
        let toolPicker = PKToolPicker()
        toolPicker.setVisible(true, forFirstResponder: canvasView)
        toolPicker.addObserver(canvasView)
        canvasView.becomeFirstResponder()
        context.coordinator.toolPicker = toolPicker
        
        onCanvasReady?(canvasView)
        
        return canvasView
    }
    
    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        // Handle external clear
        if let data = drawingData,
           let drawing = try? PKDrawing(data: data) {
            
            // Avoid infinite update cycles
            if uiView.drawing.dataRepresentation() != data {
                uiView.drawing = drawing
            }
        } else if !uiView.drawing.strokes.isEmpty {
            uiView.drawing = PKDrawing()
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(drawingData: $drawingData)
    }
    
    class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawingData: Binding<Data?>
        var toolPicker: PKToolPicker?
        
        init(drawingData: Binding<Data?>) {
            self.drawingData = drawingData
        }
        
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            let drawing = canvasView.drawing
            if drawing.strokes.isEmpty {
                drawingData.wrappedValue = nil
            } else {
                drawingData.wrappedValue = drawing.dataRepresentation()
            }
        }
    }
}
