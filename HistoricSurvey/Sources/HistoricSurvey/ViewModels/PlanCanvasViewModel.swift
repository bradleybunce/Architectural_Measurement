import Foundation
import CoreData
import CoreGraphics
import SwiftUI

// MARK: - Supporting Types

struct CanvasNode: Identifiable {
    let id: UUID
    var position: CGPoint
}

struct CanvasWall: Identifiable {
    let id: UUID
    var startNodeId: UUID
    var endNodeId: UUID
    var wallType: String
    var classification: String
    var lengthMM: Int32
}

enum CanvasTool: String, CaseIterable {
    case select
    case addNode
    case addWall
    case measure
    case feature
    case annotate

    var displayName: String {
        switch self {
        case .select: return "Select"
        case .addNode: return "Add Node"
        case .addWall: return "Add Wall"
        case .measure: return "Measure"
        case .feature: return "Feature"
        case .annotate: return "Annotate"
        }
    }

    var iconName: String {
        switch self {
        case .select: return "cursorarrow"
        case .addNode: return "plus.circle"
        case .addWall: return "line.diagonal"
        case .measure: return "ruler"
        case .feature: return "square.on.square"
        case .annotate: return "text.bubble"
        }
    }
}

// MARK: - PlanCanvasViewModel

class PlanCanvasViewModel: ObservableObject {

    @Published var nodes: [CanvasNode] = []
    @Published var walls: [CanvasWall] = []
    @Published var selectedTool: CanvasTool = .select
    @Published var selectedNodeId: UUID? = nil
    @Published var selectedWallId: UUID? = nil
    @Published var zoomScale: CGFloat = 1.0
    @Published var panOffset: CGSize = .zero

    var drawing: NSManagedObject

    init(drawing: NSManagedObject) {
        self.drawing = drawing
    }

    // MARK: - Node Operations

    @discardableResult
    func addNode(at position: CGPoint) -> CanvasNode {
        let node = CanvasNode(id: UUID(), position: position)
        nodes.append(node)
        return node
    }

    func moveNode(id: UUID, to position: CGPoint) {
        guard let index = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[index].position = position
    }

    func deleteNode(id: UUID) {
        walls.removeAll { $0.startNodeId == id || $0.endNodeId == id }
        nodes.removeAll { $0.id == id }
        if selectedNodeId == id {
            selectedNodeId = nil
        }
    }

    // MARK: - Wall Operations

    func addWall(from startId: UUID, to endId: UUID, wallType: String, classification: String) {
        guard nodes.contains(where: { $0.id == startId }),
              nodes.contains(where: { $0.id == endId }),
              startId != endId else { return }

        let wall = CanvasWall(
            id: UUID(),
            startNodeId: startId,
            endNodeId: endId,
            wallType: wallType,
            classification: classification,
            lengthMM: 0
        )
        walls.append(wall)
    }

    func deleteWall(id: UUID) {
        walls.removeAll { $0.id == id }
        if selectedWallId == id {
            selectedWallId = nil
        }
    }

    func wallLength(wall: CanvasWall) -> CGFloat {
        guard let startNode = nodes.first(where: { $0.id == wall.startNodeId }),
              let endNode = nodes.first(where: { $0.id == wall.endNodeId }) else {
            return 0
        }
        let dx = endNode.position.x - startNode.position.x
        let dy = endNode.position.y - startNode.position.y
        return sqrt(dx * dx + dy * dy)
    }

    // MARK: - Hit Testing

    func nodeAt(point: CGPoint, threshold: CGFloat) -> CanvasNode? {
        for node in nodes {
            let dx = node.position.x - point.x
            let dy = node.position.y - point.y
            let distance = sqrt(dx * dx + dy * dy)
            if distance <= threshold {
                return node
            }
        }
        return nil
    }

    func wallAt(point: CGPoint, threshold: CGFloat) -> CanvasWall? {
        for wall in walls {
            guard let startNode = nodes.first(where: { $0.id == wall.startNodeId }),
                  let endNode = nodes.first(where: { $0.id == wall.endNodeId }) else {
                continue
            }
            let distance = distanceFromPointToLineSegment(
                point: point,
                lineStart: startNode.position,
                lineEnd: endNode.position
            )
            if distance <= threshold {
                return wall
            }
        }
        return nil
    }

    // MARK: - Tap Handling

    func handleTap(at point: CGPoint) {
        let hitThreshold: CGFloat = Constants.minimumTapTarget / zoomScale

        switch selectedTool {
        case .select:
            if let node = nodeAt(point: point, threshold: hitThreshold) {
                selectedNodeId = node.id
                selectedWallId = nil
            } else if let wall = wallAt(point: point, threshold: hitThreshold) {
                selectedWallId = wall.id
                selectedNodeId = nil
            } else {
                selectedNodeId = nil
                selectedWallId = nil
            }

        case .addNode:
            addNode(at: point)

        case .addWall:
            if let node = nodeAt(point: point, threshold: hitThreshold) {
                if let startId = selectedNodeId {
                    if startId != node.id {
                        addWall(from: startId, to: node.id, wallType: "solid", classification: "confirmed")
                        selectedNodeId = nil
                    }
                } else {
                    selectedNodeId = node.id
                }
            }

        case .measure:
            if let wall = wallAt(point: point, threshold: hitThreshold) {
                selectedWallId = wall.id
                selectedNodeId = nil
            }

        case .feature:
            if let wall = wallAt(point: point, threshold: hitThreshold) {
                selectedWallId = wall.id
                selectedNodeId = nil
            }

        case .annotate:
            // Annotation placement handled by the view layer
            break
        }
    }

    // MARK: - Persistence

    func saveToDrawing(context: NSManagedObjectContext) {
        // Remove existing walls for this drawing
        let wallRequest = NSFetchRequest<NSManagedObject>(entityName: "WallEntity")
        wallRequest.predicate = NSPredicate(format: "drawing == %@", drawing)
        if let existingWalls = try? context.fetch(wallRequest) {
            for wall in existingWalls {
                context.delete(wall)
            }
        }

        // Save current walls with node coordinates
        for wall in walls {
            guard let startNode = nodes.first(where: { $0.id == wall.startNodeId }),
                  let endNode = nodes.first(where: { $0.id == wall.endNodeId }) else {
                continue
            }
            let wallObject = NSEntityDescription.insertNewObject(forEntityName: "WallEntity", into: context)
            wallObject.setValue(wall.id, forKey: "id")
            wallObject.setValue(wall.wallType, forKey: "wallType")
            wallObject.setValue(wall.lengthMM, forKey: "lengthMM")
            wallObject.setValue(Double(startNode.position.x), forKey: "startNodeX")
            wallObject.setValue(Double(startNode.position.y), forKey: "startNodeY")
            wallObject.setValue(Double(endNode.position.x), forKey: "endNodeX")
            wallObject.setValue(Double(endNode.position.y), forKey: "endNodeY")
            wallObject.setValue(wall.classification, forKey: "classificationLevel")
            wallObject.setValue(false, forKey: "hasPlinth")
            wallObject.setValue(Int16(0), forKey: "sortOrder")
            wallObject.setValue(drawing, forKey: "drawing")
        }

        drawing.setValue(Date(), forKey: "updatedAt")

        do {
            try context.save()
        } catch {
            print("PlanCanvasViewModel saveToDrawing error: \(error)")
        }
    }

    func loadFromDrawing() {
        guard let context = drawing.managedObjectContext else { return }

        let request = NSFetchRequest<NSManagedObject>(entityName: "WallEntity")
        request.predicate = NSPredicate(format: "drawing == %@", drawing)
        request.sortDescriptors = [NSSortDescriptor(key: "sortOrder", ascending: true)]

        guard let wallObjects = try? context.fetch(request) else { return }

        var loadedNodes: [UUID: CanvasNode] = [:]
        var loadedWalls: [CanvasWall] = []

        for wallObject in wallObjects {
            let startX = wallObject.value(forKey: "startNodeX") as? Double ?? 0
            let startY = wallObject.value(forKey: "startNodeY") as? Double ?? 0
            let endX = wallObject.value(forKey: "endNodeX") as? Double ?? 0
            let endY = wallObject.value(forKey: "endNodeY") as? Double ?? 0

            let startPoint = CGPoint(x: startX, y: startY)
            let endPoint = CGPoint(x: endX, y: endY)

            // Find or create start node
            let startNodeId = findOrCreateNodeId(
                at: startPoint, in: &loadedNodes, threshold: 1.0
            )
            // Find or create end node
            let endNodeId = findOrCreateNodeId(
                at: endPoint, in: &loadedNodes, threshold: 1.0
            )

            let wallId = wallObject.value(forKey: "id") as? UUID ?? UUID()
            let wallType = wallObject.value(forKey: "wallType") as? String ?? "solid"
            let classification = wallObject.value(forKey: "classificationLevel") as? String ?? "confirmed"
            let lengthMM = wallObject.value(forKey: "lengthMM") as? Int32 ?? 0

            let canvasWall = CanvasWall(
                id: wallId,
                startNodeId: startNodeId,
                endNodeId: endNodeId,
                wallType: wallType,
                classification: classification,
                lengthMM: lengthMM
            )
            loadedWalls.append(canvasWall)
        }

        nodes = Array(loadedNodes.values)
        walls = loadedWalls
    }

    // MARK: - Private Helpers

    private func findOrCreateNodeId(
        at point: CGPoint,
        in nodeMap: inout [UUID: CanvasNode],
        threshold: CGFloat
    ) -> UUID {
        for (id, node) in nodeMap {
            let dx = node.position.x - point.x
            let dy = node.position.y - point.y
            if sqrt(dx * dx + dy * dy) <= threshold {
                return id
            }
        }
        let newId = UUID()
        nodeMap[newId] = CanvasNode(id: newId, position: point)
        return newId
    }

    private func distanceFromPointToLineSegment(
        point: CGPoint,
        lineStart: CGPoint,
        lineEnd: CGPoint
    ) -> CGFloat {
        let dx = lineEnd.x - lineStart.x
        let dy = lineEnd.y - lineStart.y
        let lengthSquared = dx * dx + dy * dy

        if lengthSquared == 0 {
            let px = point.x - lineStart.x
            let py = point.y - lineStart.y
            return sqrt(px * px + py * py)
        }

        var t = ((point.x - lineStart.x) * dx + (point.y - lineStart.y) * dy) / lengthSquared
        t = max(0, min(1, t))

        let projX = lineStart.x + t * dx
        let projY = lineStart.y + t * dy
        let distX = point.x - projX
        let distY = point.y - projY
        return sqrt(distX * distX + distY * distY)
    }
}
