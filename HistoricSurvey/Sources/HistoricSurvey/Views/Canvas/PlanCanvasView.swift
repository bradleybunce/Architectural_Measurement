import SwiftUI
import CoreData

// MARK: - PlanCanvasView

struct PlanCanvasView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel: PlanCanvasViewModel
    @State private var showMeasurementEntry = false
    @State private var showFeatureEntry = false
    @State private var showAnnotationEntry = false

    // Gesture state
    @State private var lastZoomScale: CGFloat = 1.0
    @State private var lastPanOffset: CGSize = .zero
    @State private var draggedNodeId: UUID?

    init(drawing: NSManagedObject) {
        _viewModel = StateObject(wrappedValue: PlanCanvasViewModel(drawing: drawing))
    }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .bottom) {
            canvasContent
                .gesture(combinedGesture)

            CanvasToolbar(
                selectedTool: $viewModel.selectedTool,
                onMeasure: { showMeasurementEntry = true },
                onFeature: { showFeatureEntry = true },
                onAnnotate: { showAnnotationEntry = true }
            )
        }
        .navigationTitle(viewModel.drawing.value(forKey: "title") as? String ?? "Plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.saveToDrawing(context: viewContext)
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
            }
        }
        .sheet(isPresented: $showMeasurementEntry) {
            NavigationStack {
                RunningMeasurementView(wall: selectedWallObject, room: nil)
            }
        }
        .sheet(isPresented: $showFeatureEntry) {
            NavigationStack {
                FeatureEntryView(room: nil, wall: selectedWallObject, drawing: viewModel.drawing)
            }
        }
        .sheet(isPresented: $showAnnotationEntry) {
            NavigationStack {
                AnnotationEntryView(drawing: viewModel.drawing, room: nil, feature: nil)
            }
        }
        .onAppear {
            viewModel.loadFromDrawing()
        }
    }

    // MARK: - Selected Wall Object (for sheets)

    private var selectedWallObject: NSManagedObject? {
        guard let wallId = viewModel.selectedWallId else { return nil }
        let request = NSFetchRequest<NSManagedObject>(entityName: "WallEntity")
        request.predicate = NSPredicate(format: "id == %@", wallId as CVarArg)
        request.fetchLimit = 1
        return try? viewContext.fetch(request).first
    }

    // MARK: - Canvas Content

    private var canvasContent: some View {
        Canvas { context, size in
            let transform = CGAffineTransform(translationX: viewModel.panOffset.width, y: viewModel.panOffset.height)
                .scaledBy(x: viewModel.zoomScale, y: viewModel.zoomScale)

            // Draw grid
            CanvasRenderer.drawGrid(
                in: CGRect(origin: .zero, size: size),
                spacing: Constants.gridLineSpacingPoints * viewModel.zoomScale,
                majorInterval: Constants.gridMajorLineInterval,
                in: &context
            )

            // Draw walls
            for wall in viewModel.walls {
                guard let startNode = viewModel.nodes.first(where: { $0.id == wall.startNodeId }),
                      let endNode = viewModel.nodes.first(where: { $0.id == wall.endNodeId }) else {
                    continue
                }
                let startPt = startNode.position.applying(transform)
                let endPt = endNode.position.applying(transform)
                let style = DrawingConventions.wallStyle(
                    wallType: wall.wallType,
                    classification: wall.classification
                )
                let isSelected = viewModel.selectedWallId == wall.id

                CanvasRenderer.drawWall(
                    from: startPt,
                    to: endPt,
                    style: style,
                    isSelected: isSelected,
                    in: &context
                )

                // Draw measurement label if wall has a recorded length
                if wall.lengthMM > 0 {
                    CanvasRenderer.drawDimension(
                        from: startPt,
                        to: endPt,
                        valueMM: wall.lengthMM,
                        in: &context
                    )
                }
            }

            // Draw "rubber band" line when adding a wall with one node selected
            if viewModel.selectedTool == .addWall,
               let selectedId = viewModel.selectedNodeId,
               let selectedNode = viewModel.nodes.first(where: { $0.id == selectedId }) {
                let startPt = selectedNode.position.applying(transform)
                var rubberPath = Path()
                rubberPath.move(to: startPt)
                rubberPath.addLine(to: startPt) // stays at start until next tap
                context.stroke(
                    rubberPath,
                    with: .color(.accentColor.opacity(0.5)),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4, 4])
                )
            }

            // Draw nodes
            for node in viewModel.nodes {
                let transformedPoint = node.position.applying(transform)
                let isSelected = viewModel.selectedNodeId == node.id
                CanvasRenderer.drawNode(
                    at: transformedPoint,
                    radius: 8,
                    isSelected: isSelected,
                    in: &context
                )
            }
        }
        .background(Color(.systemBackground))
    }

    // MARK: - Gestures

    private var combinedGesture: some Gesture {
        SimultaneousGesture(panGesture, SimultaneousGesture(magnifyGesture, tapGesture))
    }

    private var tapGesture: some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                let canvasPoint = screenToCanvas(value.location)
                viewModel.handleTap(at: canvasPoint)

                // Trigger sheets for measure/feature/annotate after selection
                switch viewModel.selectedTool {
                case .measure:
                    if viewModel.selectedWallId != nil {
                        showMeasurementEntry = true
                    }
                case .feature:
                    if viewModel.selectedWallId != nil {
                        showFeatureEntry = true
                    }
                case .annotate:
                    showAnnotationEntry = true
                default:
                    break
                }
            }
    }

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let newScale = lastZoomScale * value.magnification
                viewModel.zoomScale = min(max(newScale, Constants.canvasMinZoom), Constants.canvasMaxZoom)
            }
            .onEnded { _ in
                lastZoomScale = viewModel.zoomScale
            }
    }

    private var panGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                // Only pan in select mode or if not dragging a node
                if viewModel.selectedTool == .select {
                    // Check if dragging a node
                    if draggedNodeId == nil {
                        let hitPoint = screenToCanvas(value.startLocation)
                        let hitThreshold = Constants.minimumTapTarget / viewModel.zoomScale
                        if let node = viewModel.nodeAt(point: hitPoint, threshold: hitThreshold) {
                            draggedNodeId = node.id
                        }
                    }

                    if let nodeId = draggedNodeId {
                        let canvasPoint = screenToCanvas(value.location)
                        viewModel.moveNode(id: nodeId, to: canvasPoint)
                    } else {
                        viewModel.panOffset = CGSize(
                            width: lastPanOffset.width + value.translation.width,
                            height: lastPanOffset.height + value.translation.height
                        )
                    }
                } else {
                    // Pan in any other mode
                    viewModel.panOffset = CGSize(
                        width: lastPanOffset.width + value.translation.width,
                        height: lastPanOffset.height + value.translation.height
                    )
                }
            }
            .onEnded { _ in
                lastPanOffset = viewModel.panOffset
                draggedNodeId = nil
            }
    }

    // MARK: - Coordinate Conversion

    private func screenToCanvas(_ screenPoint: CGPoint) -> CGPoint {
        CGPoint(
            x: (screenPoint.x - viewModel.panOffset.width) / viewModel.zoomScale,
            y: (screenPoint.y - viewModel.panOffset.height) / viewModel.zoomScale
        )
    }
}
