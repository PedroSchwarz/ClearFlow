import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

struct ProjectMindMapScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Bindable var project: Project
    let onRouteSelected: (Route) -> Void

    @State private var committedScale: CGFloat = 1
    @GestureState private var gestureScale: CGFloat = 1

    @State private var linkingSourceID: UUID?
    @State private var dragLocation: CGPoint?
    @State private var hoverTargetID: UUID?
    @State private var showTips: Bool = false

    private let nodeWidth: CGFloat = 180
    private let nodeHeight: CGFloat = 110
    private let columnSpacing: CGFloat = 100
    private let rowSpacing: CGFloat = 40
    private let margin: CGFloat = 80
    private let minScale: CGFloat = 0.4
    private let maxScale: CGFloat = 2.5
    private let centerAnchorID = "mind-map-center"
    private let canvasCoordinateSpace = "mind-map-canvas"

    private var effectiveScale: CGFloat {
        min(max(committedScale * gestureScale, minScale), maxScale)
    }

    private var layout: MindMapLayout {
        MindMapLayout(
            tasks: project.notNullTasks,
            nodeWidth: nodeWidth,
            nodeHeight: nodeHeight,
            columnSpacing: columnSpacing,
            rowSpacing: rowSpacing,
            margin: margin
        )
    }

    private var edges: [MindMapEdge] {
        var result: [MindMapEdge] = []
        for task in project.notNullTasks {
            for dependency in task.notNullDependsOn {
                result.append(MindMapEdge(source: dependency, target: task))
            }
        }
        return result
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollViewReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    canvasContent
                        .onTapGesture(count: 2) {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.85)) {
                                committedScale = 1
                                proxy.scrollTo(centerAnchorID, anchor: .center)
                            }
                        }
                        .scaleEffect(effectiveScale, anchor: .center)
                }
                .defaultScrollAnchor(.center)
                .scrollIndicators(.hidden)
                .simultaneousGesture(
                    MagnifyGesture()
                        .updating($gestureScale) { value, state, _ in
                            state = value.magnification
                        }
                        .onEnded { value in
                            let next = committedScale * value.magnification
                            committedScale = min(max(next, minScale), maxScale)
                        }
                )
                .overlay {
                    if project.notNullTasks.isEmpty {
                        ContentUnavailableView {
                            Label("No tasks yet", systemImage: "point.3.connected.trianglepath.dotted")
                        } description: {
                            Text("Add tasks and link dependencies to see the project graph.")
                                .multilineTextAlignment(.center)
                        }
                    }
                }
            }
            
            if showTips {
                VStack(alignment: .trailing, spacing: 8) {
                    mindMapTip(icon: "hand.tap.fill", text: "Tap a task to open it")
                    mindMapTip(icon: "hand.draw.fill", text: "Press and drag to link two tasks")
                    mindMapTip(icon: "xmark.circle.fill", text: "Tap × on a line to remove a link")
                }
                .padding(.trailing)
                .font(.subheadline)
                .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
            }
        }
        .toolbar {
            ToolbarItem {
                Button {
                    withAnimation {
                        showTips.toggle()
                    }
                } label: {
                    Label("Tips", systemImage: showTips ? "info.circle.fill" : "info.circle")
                        .labelStyle(.iconOnly)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
        }
        .navigationTitle("\(project.name) — Mind Map")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var canvasContent: some View {
        ZStack {
            Canvas { context, _ in
                drawEdges(in: context)
            }
            .accessibilityHidden(true)

            Color.clear
                .frame(width: 1, height: 1)
                .position(x: layout.canvasSize.width / 2, y: layout.canvasSize.height / 2)
                .id(centerAnchorID)

            ForEach(edges) { edge in
                if let midpoint = edgeMidpoint(for: edge) {
                    Button {
                        removeDependency(sourceID: edge.source.id, targetID: edge.target.id)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Color.red.opacity(0.85), in: .circle)
                            .overlay {
                                Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.5)
                            }
                            .shadow(radius: 2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove link from \(edge.source.title) to \(edge.target.title)")
                    .position(midpoint)
                }
            }

            ForEach(project.notNullTasks) { task in
                if let position = layout.position(for: task) {
                    nodeView(task: task)
                        .position(position)
                }
            }

            if let sourceID = linkingSourceID,
               let sourcePos = position(for: sourceID),
               let dragEnd = dragLocation {
                Canvas { context, _ in
                    var path = Path()
                    path.move(to: sourcePos)
                    path.addLine(to: dragEnd)
                    context.stroke(
                        path,
                        with: .color(.accentColor.opacity(0.85)),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4])
                    )
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .frame(width: layout.canvasSize.width, height: layout.canvasSize.height)
        .coordinateSpace(name: canvasCoordinateSpace)
    }

    // MARK: - Edges

    private func drawEdges(in context: GraphicsContext) {
        for edge in edges {
            guard let from = layout.position(for: edge.source),
                  let to = layout.position(for: edge.target) else { continue }

            let startX = from.x + nodeWidth / 2
            let endX = to.x - nodeWidth / 2
            let midX = (startX + endX) / 2

            var path = Path()
            path.move(to: CGPoint(x: startX, y: from.y))
            path.addCurve(
                to: CGPoint(x: endX, y: to.y),
                control1: CGPoint(x: midX, y: from.y),
                control2: CGPoint(x: midX, y: to.y)
            )

            let edgeColor: Color = edge.source.completed ? .green.opacity(0.55) : .secondary.opacity(0.45)
            context.stroke(
                path,
                with: .color(edgeColor),
                style: StrokeStyle(lineWidth: 2, lineCap: .round)
            )
        }
    }

    private func edgeMidpoint(for edge: MindMapEdge) -> CGPoint? {
        guard let from = layout.position(for: edge.source),
              let to = layout.position(for: edge.target) else { return nil }
        let startX = from.x + nodeWidth / 2
        let endX = to.x - nodeWidth / 2
        return CGPoint(x: (startX + endX) / 2, y: (from.y + to.y) / 2)
    }

    // MARK: - Node

    @ViewBuilder
    private func nodeView(task: TaskItem) -> some View {
        let isSource = linkingSourceID == task.id
        let isHoverTarget = hoverTargetID == task.id && linkingSourceID != nil
        let stateColor = nodeColor(for: task)
        let borderColor: Color = isHoverTarget ? .green : (isSource ? .accentColor : stateColor)
        let borderWidth: CGFloat = (isSource || isHoverTarget) ? 3 : 2

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: nodeIcon(for: task))
                    .foregroundStyle(stateColor)

                Spacer()

                if task.hasChecklistItems {
                    ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                        .tint(.green)
                        .frame(width: 36)
                }

                Image(systemName: "circle.fill")
                    .font(.caption2)
                    .foregroundStyle(task.color)
            }

            Text(task.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .strikethrough(task.completed)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        // The node has a fixed size on the canvas; pinch to zoom enlarges it instead.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(width: nodeWidth, height: nodeHeight, alignment: .topLeading)
        .background(.thinMaterial, in: .rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(borderColor, lineWidth: borderWidth)
        }
        .shadow(color: borderColor.opacity(0.3), radius: (isSource || isHoverTarget) ? 10 : 6, y: 3)
        .scaleEffect(isSource ? 1.05 : (isHoverTarget ? 1.03 : 1))
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.7), value: isSource)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.7), value: isHoverTarget)
        .contentShape(.rect(cornerRadius: 16))
        .onTapGesture {
            guard linkingSourceID == nil else { return }
            onRouteSelected(.task(task: task))
        }
        .gesture(linkGesture(for: task))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(task.title)
        .accessibilityValue(nodeAccessibilityValue(for: task))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            onRouteSelected(.task(task: task))
        }
    }

    private func nodeAccessibilityValue(for task: TaskItem) -> String {
        var parts: [String] = []
        if task.completed {
            parts.append(String(localized: "Completed"))
        } else if task.isBlocked {
            parts.append(String(localized: "Blocked"))
        } else {
            parts.append(String(localized: "Not completed"))
        }
        let dependencies = task.notNullDependsOn.sorted(by: { $0.order < $1.order }).map(\.title)
        if dependencies.isEmpty == false {
            parts.append(String(localized: "Depends on: \(dependencies.formatted(.list(type: .and)))"))
        }
        return parts.formatted(.list(type: .and, width: .narrow))
    }

    private func linkGesture(for task: TaskItem) -> some Gesture {
        LongPressGesture(minimumDuration: 0.4)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named(canvasCoordinateSpace)))
            .onChanged { value in
                switch value {
                case .first:
                    break
                case .second(true, let drag):
                    if linkingSourceID == nil {
                        linkingSourceID = task.id
                        impactFeedback(.light)
                    }
                    if let drag {
                        dragLocation = drag.location
                        hoverTargetID = hitTestNode(at: drag.location, excluding: task.id)
                    }
                default:
                    break
                }
            }
            .onEnded { value in
                if case .second(_, let drag?) = value,
                   let targetID = hitTestNode(at: drag.location, excluding: task.id),
                   let target = self.task(for: targetID) {
                    linkDependency(source: task, target: target)
                }
                resetLinkingState()
            }
    }

    private func resetLinkingState() {
        linkingSourceID = nil
        dragLocation = nil
        hoverTargetID = nil
    }

    private func nodeColor(for task: TaskItem) -> Color {
        if task.completed { return .green }
        if task.isBlocked { return .orange }
        return .accentColor
    }

    private func nodeIcon(for task: TaskItem) -> String {
        if task.completed { return "checkmark.circle.fill" }
        if task.isBlocked { return "lock.fill" }
        return "circle"
    }
    
    // MARK: - Tip
    
    private func mindMapTip(icon: String, text: LocalizedStringResource) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .frame(width: 20)
                .accessibilityHidden(true)
            
            Text(text)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(.thinMaterial, in: .capsule)
        .shadow(radius: 6, y: 2)
    }

    // MARK: - Hit Testing

    private func hitTestNode(at point: CGPoint, excluding excludedID: UUID? = nil) -> UUID? {
        for task in project.notNullTasks {
            if task.id == excludedID { continue }
            guard let pos = layout.position(for: task) else { continue }
            let rect = CGRect(
                x: pos.x - nodeWidth / 2,
                y: pos.y - nodeHeight / 2,
                width: nodeWidth,
                height: nodeHeight
            )
            if rect.contains(point) { return task.id }
        }
        return nil
    }

    private func position(for taskID: UUID) -> CGPoint? {
        guard let task = task(for: taskID) else { return nil }
        return layout.position(for: task)
    }

    private func task(for taskID: UUID) -> TaskItem? {
        project.notNullTasks.first(where: { $0.id == taskID })
    }

    // MARK: - Mutations

    private func linkDependency(source: TaskItem, target: TaskItem) {
        guard source.id != target.id else { return }
        if source.notNullDependsOn.contains(where: { $0.id == target.id }) { return }
        if target.notNullDependsOn.contains(where: { $0.id == source.id }) { return }

        var deps = source.notNullDependsOn
        deps.append(target)
        source.dependsOn = deps

        do {
            try modelContext.save()
            impactFeedback(.medium)
        } catch {
            print("Failed to link dependency: \(error)")
        }
    }

    private func removeDependency(sourceID: UUID, targetID: UUID) {
        guard let target = task(for: targetID) else { return }
        target.dependsOn = target.notNullDependsOn.filter { $0.id != sourceID }
        do {
            try modelContext.save()
            impactFeedback(.light)
        } catch {
            print("Failed to remove dependency: \(error)")
        }
    }

    // MARK: - Haptics

    private func impactFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: style).impactOccurred()
        #endif
    }
}

// MARK: - Edge

private struct MindMapEdge: Identifiable {
    let source: TaskItem
    let target: TaskItem

    var id: String { "\(source.id.uuidString)→\(target.id.uuidString)" }
}

// MARK: - Layout

struct MindMapLayout {
    let positions: [UUID: CGPoint]
    let canvasSize: CGSize

    init(
        tasks: [TaskItem],
        nodeWidth: CGFloat,
        nodeHeight: CGFloat,
        columnSpacing: CGFloat,
        rowSpacing: CGFloat,
        margin: CGFloat
    ) {
        let taskIDs = Set(tasks.map(\.id))
        var depthByID: [UUID: Int] = [:]
        var visiting: Set<UUID> = []

        func depth(of task: TaskItem) -> Int {
            if let cached = depthByID[task.id] { return cached }
            if visiting.contains(task.id) {
                depthByID[task.id] = 0
                return 0
            }
            visiting.insert(task.id)
            defer { visiting.remove(task.id) }

            let predecessors = task.notNullDependsOn.filter { taskIDs.contains($0.id) }
            if predecessors.isEmpty {
                depthByID[task.id] = 0
                return 0
            }
            let resolved = predecessors.map { depth(of: $0) }.max() ?? 0
            let result = resolved + 1
            depthByID[task.id] = result
            return result
        }

        for task in tasks { _ = depth(of: task) }

        let columns = Dictionary(grouping: tasks) { depthByID[$0.id] ?? 0 }
        let columnIndices = columns.keys.sorted()
        let maxColumnIndex = columnIndices.last ?? 0
        let maxColumnHeight = columns.values.map(\.count).max() ?? 1

        let columnWidth = nodeWidth + columnSpacing
        let rowHeight = nodeHeight + rowSpacing

        let totalContentHeight = CGFloat(maxColumnHeight) * rowHeight
        let canvasWidth = margin * 2 + CGFloat(maxColumnIndex + 1) * columnWidth
        let canvasHeight = margin * 2 + totalContentHeight
        let canvas = CGSize(
            width: max(canvasWidth, 900),
            height: max(canvasHeight, 700)
        )

        var positions: [UUID: CGPoint] = [:]
        let columnHorizontalStart = (canvas.width - CGFloat(maxColumnIndex + 1) * columnWidth + columnSpacing) / 2

        for col in columnIndices {
            let tasksInColumn = (columns[col] ?? []).sorted { $0.order < $1.order }
            let columnContentHeight = CGFloat(tasksInColumn.count) * rowHeight
            let columnTop = (canvas.height - columnContentHeight) / 2

            for (index, task) in tasksInColumn.enumerated() {
                let x = columnHorizontalStart + CGFloat(col) * columnWidth + nodeWidth / 2
                let y = columnTop + (CGFloat(index) + 0.5) * rowHeight
                positions[task.id] = CGPoint(x: x, y: y)
            }
        }

        self.positions = positions
        self.canvasSize = canvas
    }

    func position(for task: TaskItem) -> CGPoint? {
        positions[task.id]
    }
}
