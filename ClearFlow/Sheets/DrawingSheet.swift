//
//  DrawingSheet.swift
//  ClearFlow
//

import SwiftUI
import PencilKit

struct DrawingSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    @Binding var drawingData: Data?
    
    @State private var canvasDrawingData: Data?
    @State private var canvasView: PKCanvasView?
    
    var body: some View {
        NavigationStack {
            DrawingCanvasView(drawingData: $canvasDrawingData) { canvas in
                canvasView = canvas
            }
            .background(Color(.systemBackground))
            .navigationTitle("Drawing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("Undo", systemImage: "arrow.uturn.backward") {
                        canvasView?.undoManager?.undo()
                    }
                    .disabled(canvasView?.undoManager?.canUndo != true)
                    
                    Button("Redo", systemImage: "arrow.uturn.forward") {
                        canvasView?.undoManager?.redo()
                    }
                    .disabled(canvasView?.undoManager?.canRedo != true)
                    
                    Button("Clear", systemImage: "trash") {
                        canvasDrawingData = nil
                    }
                    .tint(.red)
                    .disabled(canvasDrawingData == nil)
                    
                    Button("Done") {
                        drawingData = canvasDrawingData
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            canvasDrawingData = drawingData
        }
    }
}

#Preview {
    DrawingSheet(drawingData: .constant(nil))
}
