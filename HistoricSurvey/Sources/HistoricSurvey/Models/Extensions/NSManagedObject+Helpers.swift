import Foundation
import CoreData

extension NSManagedObject {
    func stringValue(forKey key: String) -> String {
        value(forKey: key) as? String ?? ""
    }

    func int16Value(forKey key: String) -> Int16 {
        value(forKey: key) as? Int16 ?? 0
    }

    func int32Value(forKey key: String) -> Int32 {
        value(forKey: key) as? Int32 ?? 0
    }

    func doubleValue(forKey key: String) -> Double {
        value(forKey: key) as? Double ?? 0.0
    }

    func boolValue(forKey key: String) -> Bool {
        value(forKey: key) as? Bool ?? false
    }

    func dateValue(forKey key: String) -> Date {
        value(forKey: key) as? Date ?? Date()
    }

    func uuidValue(forKey key: String) -> UUID {
        value(forKey: key) as? UUID ?? UUID()
    }

    func setOfObjects(forKey key: String) -> Set<NSManagedObject> {
        value(forKey: key) as? Set<NSManagedObject> ?? []
    }

    func arrayOfObjects(forKey key: String) -> [NSManagedObject] {
        Array(setOfObjects(forKey: key))
    }
}
