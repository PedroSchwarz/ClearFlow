import SwiftUI
import SwiftData

struct SaveProjectScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @State private var viewModel: SaveProjectViewModel

    @FocusState private var focused: Bool

    init(project: Project? = nil) {
        _viewModel = State(wrappedValue: SaveProjectViewModel(project: project))
    }

    var body: some View {
        ScreenBackground {
            List {
                VStack(alignment: .leading) {
                    HStack {
                        Text("Name")
                            .font(.title2)

                        ColorPicker("", selection: $viewModel.color)
                    }

                    TextField("Project Name", text: $viewModel.name)
                        .focused($focused)
                        .textInputAutocapitalization(.words)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Icon")
                        .font(.title2)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 4), spacing: 16) {
                        ForEach(SaveProjectViewModel.availableIcons, id: \.self) { iconName in
                            Button {
                                viewModel.icon = iconName
                            } label: {
                                Image(systemName: iconName)
                                    .font(.title2)
                                    .frame(maxWidth: .infinity, minHeight: 56)
                                    .foregroundStyle(viewModel.icon == iconName ? viewModel.color : .primary)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(viewModel.icon == iconName ? viewModel.color : Color(.systemGray3), lineWidth: viewModel.icon == iconName ? 2 : 1)
                                    )
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                Button {
                    viewModel.save(context: modelContext, dismiss: dismiss)
                } label: {
                    if viewModel.isSaving {
                        ProgressView()
                    } else {
                        Text("Save Project")
                            .frame(maxWidth: .infinity, alignment: .center)
                            .contentShape(.rect)
                    }
                }
                .buttonStyle(.glass)
                .tint(.green)
                .disabled(viewModel.isFormValid == false)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .padding(.top)
            }
            .listStyle(.plain)
            .scrollIndicators(.hidden)
        }
        .toolbar {
            ToolbarItem(placement: .keyboard) {
                HStack {
                    Spacer()
                    Button("Done") { focused = false }
                }
            }
        }
        .navigationTitle(viewModel.isEditing ? "Update Project" : "Create Project")
        .disabled(viewModel.isSaving)
    }
}

#Preview {
    SaveProjectScreen()
}
