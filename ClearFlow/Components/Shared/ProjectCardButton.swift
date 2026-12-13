//
//  ProjectCardButton.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 29/06/26.
//

import SwiftUI

struct ProjectCardButton: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let project: Project
    let onTap: () -> Void
    
    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: project.icon)
                        .font(.headline)
                        .foregroundStyle(project.color)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(project.color.opacity(0.15))
                        )
                        .glassEffect(in: .circle)
                        .accessibilityHidden(true)
                    
                    Spacer()
                    
                    Text("\(project.completedTasksCount)/\(project.totalTasksCount)")
                        .font(.body.monospaced())
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                
                Spacer(minLength: 16)
                
                Text(project.name)
                    .font(.title3.bold())
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                ProgressView(value: project.progress)
                    .tint(project.color)
                    .accessibilityHidden(true)
            }
            .padding(8)
            .frame(minHeight: 140, alignment: .topLeading)
            .contentShape(.rect)
        }
        .buttonBorderShape(.roundedRectangle(radius: 8))
        .buttonStyle(.glass)
        .accessibilityValue("\(project.completedTasksCount) of \(project.totalTasksCount) completed")
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(project.color.opacity(0.3), lineWidth: 1)
        )
    }
}
