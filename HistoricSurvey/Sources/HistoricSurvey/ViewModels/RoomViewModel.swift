import Foundation
import CoreData
import SwiftUI

class RoomViewModel: ObservableObject {

    @Published var rooms: [NSManagedObject] = []

    var drawing: NSManagedObject

    init(drawing: NSManagedObject) {
        self.drawing = drawing
    }

    func fetchRooms() {
        guard let context = drawing.managedObjectContext else { return }
        let request = NSFetchRequest<NSManagedObject>(entityName: "RoomEntity")
        request.predicate = NSPredicate(format: "drawing == %@", drawing)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        do {
            rooms = try context.fetch(request)
        } catch {
            print("RoomViewModel fetchRooms error: \(error)")
            rooms = []
        }
    }

    @discardableResult
    func createRoom(name: String, context: NSManagedObjectContext) -> NSManagedObject {
        let room = NSEntityDescription.insertNewObject(forEntityName: "RoomEntity", into: context)
        room.setValue(UUID(), forKey: "id")
        room.setValue(name, forKey: "name")
        room.setValue(0.0, forKey: "positionX")
        room.setValue(0.0, forKey: "positionY")
        room.setValue(drawing, forKey: "drawing")
        do {
            try context.save()
            fetchRooms()
        } catch {
            print("RoomViewModel createRoom error: \(error)")
        }
        return room
    }

    func deleteRoom(_ room: NSManagedObject, context: NSManagedObjectContext) {
        context.delete(room)
        do {
            try context.save()
            fetchRooms()
        } catch {
            print("RoomViewModel deleteRoom error: \(error)")
        }
    }

    func updateRoomLabel(_ room: NSManagedObject, label: String, context: NSManagedObjectContext) {
        room.setValue(label, forKey: "name")
        do {
            try context.save()
            fetchRooms()
        } catch {
            print("RoomViewModel updateRoomLabel error: \(error)")
        }
    }
}
