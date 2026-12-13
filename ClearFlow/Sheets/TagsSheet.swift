//
//  TagsSheet.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 20/06/26.
//

import SwiftUI
import SwiftData

struct TagsSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    
    @Query var tags: [Tag]
    
    @State private var label: String = ""
    @State private var selectedTags: [Tag]
    @State private var isDeleteModel: Bool = false
    
    @FocusState private var focused: Bool
    
    private var isLabelEmpty: Bool {
        return label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var labelExists: Bool {
        return tags.first(where: { tag in
            tag.label.lowercased() == label.lowercased()
        }) != nil
    }
    
    let title: String
    let canAddNewTag: Bool
    let initialTags: [Tag]
    let onSelected: (([Tag]) -> Void)?
    let onDeleteExistingTag: ((Int) -> Void)?

    init(
        title: String? = nil,
        canAddNewTag: Bool,
        initialTags: [Tag],
        onSelected: (([Tag]) -> Void)? = nil,
        onDeleteExistingTag: ((Int) -> Void)? = nil
    ) {
        self.title = title ?? String(localized: "tags.selection", defaultValue: "Tags Selection")
        self.canAddNewTag = canAddNewTag
        self.initialTags = initialTags
        self.onSelected = onSelected
        self.onDeleteExistingTag = onDeleteExistingTag
        _selectedTags = .init(wrappedValue: initialTags)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading) {
                    if canAddNewTag {
                        HStack {
                            TextField("Tag label", text: $label)
                                .focused($focused)
                                .textInputAutocapitalization(.words)
                                .font(.body)
                                .padding(.vertical, 8)
                                .padding(.horizontal)
                                .background(Color(labelExists ? .red : .systemGray2), in: .rect(cornerRadius: 8).stroke(style: .init()))
                            
                            Button {
                                insertTag()
                            } label: {
                                Label("Create Tag", systemImage: "checkmark")
                                    .labelStyle(.iconOnly)
                            }
                            .disabled(isLabelEmpty || labelExists)
                            .buttonBorderShape(.circle)
                            .buttonStyle(.glass)
                            .controlSize(.large)
                            .tint(.green)
                        }
                        
                        if labelExists {
                            Text("Tags need to have unique labels")
                                .contrastAwareForeground(.red)
                        }
                    }
                    
                    if tags.isEmpty {
                        ContentUnavailableView(
                            "No Tags created yet.",
                            systemImage: "tag",
                            description: canAddNewTag
                            ? Text("Type a name above and tap the checkmark to add your first tag.")
                            : Text("Tags can be created when adding or editing a task.")
                        )
                    } else {
                        FlowLayout(spacing: 16) {
                            ForEach(tags) { tag in
                                let isSelected = isDeleteModel == false && selectedTags.contains(tag)
                                
                                Button {
                                    if isDeleteModel {
                                        deleteTag(tag)
                                        return
                                    }
                                    
                                    if onSelected == nil { return }
                                    
                                    if isSelected, let index = selectedTags.firstIndex(of: tag) {
                                        selectedTags.remove(at: index)
                                    } else {
                                        selectedTags.append(tag)
                                    }
                                } label: {
                                    HStack {
                                        if isDeleteModel {
                                            Image(systemName: "xmark")
                                                .foregroundStyle(.red)
                                                .accessibilityHidden(true)
                                        } else if isSelected && differentiateWithoutColor {
                                            Image(systemName: "checkmark")
                                                .contrastAwareForeground(.green)
                                                .accessibilityHidden(true)
                                        }
                                        
                                        Text(tag.label)
                                            .contrastAwareForeground(isSelected ? Color.green : Color.primary)
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal)
                                    .background {
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(style: .init(lineWidth: 1))
                                            .fill(isSelected ? Color.green : Color.primary)
                                    }
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(isDeleteModel ? Text("Delete \(tag.label)") : Text(tag.label))
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                            }
                        }
                        .padding(.top)
                    }
                }
                .padding()
            }
            .scrollIndicators(.hidden)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
                
                if onDeleteExistingTag != nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            withAnimation {
                                isDeleteModel.toggle()
                            }
                        } label: {
                            Label("Delete Tags", systemImage: "trash")
                                .labelStyle(.iconOnly)
                        }
                        .tint(isDeleteModel ? .red : .primary)
                        .accessibilityAddTraits(isDeleteModel ? .isSelected : [])
                    }
                }
                
                ToolbarSpacer(.fixed, placement: .primaryAction)
                
                if onSelected != nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            onSelected?([])
                            dismiss()
                        } label: {
                            Text("Clear")
                        }
                        .disabled(selectedTags.isEmpty)
                    }
                    
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            onSelected?(selectedTags)
                            dismiss()
                        } label: {
                            Text("Select")
                        }
                        .disabled(isDeleteModel)
                    }
                }
                
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        
                        Button {
                            focused = false
                        } label: {
                            Text("Done")
                        }
                    }
                }
            }
            .navigationTitle(title)
        }
    }
    
    // MARK: - Insert Tag
    
    private func insertTag() {
        if isLabelEmpty { return }
        
        let tag = Tag(label: label)
        modelContext.insert(tag)
        
        do {
            try modelContext.save()
            label = ""
        } catch {
            print("Error inserting tag: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Delete Tag
    
    private func deleteTag(_ tag: Tag) {
        modelContext.delete(tag)
        
        do {
            try modelContext.save()
            
            if selectedTags.contains(tag) {
                if let index = selectedTags.firstIndex(of: tag) {
                    selectedTags.remove(at: index)
                }
            }
            
            if initialTags.contains(tag) {
                if let index = initialTags.firstIndex(of: tag) {
                    onDeleteExistingTag?(index)
                }
            }
        } catch {
            print("Error deleting tag: \(error.localizedDescription)")
        }
    }
}

#Preview {
    TagsSheet(
        canAddNewTag: false,
        initialTags: [],
        onSelected: { _ in }
    )
}
