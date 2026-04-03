import Foundation
import CoreData
import SwiftUI

// MARK: - Supporting Types

enum MeasurementState: String {
    case idle
    case selectingWall
    case enteringRunning
    case promptDiagonal
    case enteringDiagonal
    case complete
}

struct TriangulationResult {
    let measured: Int32
    let expected: Int32
    let isWithinTolerance: Bool

    var difference: Int32 {
        abs(measured - expected)
    }
}

// MARK: - MeasurementEntryViewModel

class MeasurementEntryViewModel: ObservableObject {

    @Published var state: MeasurementState = .idle
    @Published var currentValueText: String = ""
    @Published var runningMeasurements: [Int32] = []
    @Published var diagonalValue: String = ""
    @Published var triangulationResult: TriangulationResult? = nil

    var currentSegmentLength: Int32? {
        guard let current = Int32(currentValueText),
              MeasurementFormatter.isValid(current) else {
            return nil
        }
        let previous = runningMeasurements.last ?? 0
        let segment = current - previous
        return segment > 0 ? segment : nil
    }

    var totalWallLength: Int32 {
        runningMeasurements.last ?? 0
    }

    func startMeasuring(wall: NSManagedObject?) {
        reset()
        state = wall != nil ? .enteringRunning : .selectingWall
    }

    func addRunningMeasurement() -> Bool {
        guard let value = Int32(currentValueText),
              MeasurementFormatter.isValid(value) else {
            return false
        }

        let previous = runningMeasurements.last ?? 0
        guard value > previous else {
            return false
        }

        runningMeasurements.append(value)
        currentValueText = ""
        return true
    }

    func finishWallMeasurements() {
        guard !runningMeasurements.isEmpty else { return }
        state = .promptDiagonal
    }

    func addDiagonalMeasurement() {
        guard let value = Int32(diagonalValue),
              MeasurementFormatter.isValid(value) else {
            return
        }
        state = .enteringDiagonal
        // The diagonal is stored; triangulation check happens via checkTriangulation
    }

    func checkTriangulation(wallLengths: [Int32]) {
        guard let diag = Int32(diagonalValue),
              wallLengths.count >= 2 else {
            state = .complete
            return
        }

        let expected = MeasurementFormatter.expectedDiagonal(
            width: wallLengths[0],
            length: wallLengths[1]
        )
        let withinTolerance = MeasurementFormatter.isDiagonalWithinTolerance(
            measured: diag,
            expected: expected
        )

        triangulationResult = TriangulationResult(
            measured: diag,
            expected: expected,
            isWithinTolerance: withinTolerance
        )

        state = .complete
    }

    func saveMeasurements(
        wall: NSManagedObject?,
        room: NSManagedObject?,
        context: NSManagedObjectContext
    ) {
        for (index, value) in runningMeasurements.enumerated() {
            let measurement = NSEntityDescription.insertNewObject(
                forEntityName: "MeasurementEntity", into: context
            )
            measurement.setValue(UUID(), forKey: "id")
            measurement.setValue("running", forKey: "measurementType")
            measurement.setValue(value, forKey: "valueMM")
            measurement.setValue(Int16(index), forKey: "sequenceIndex")
            measurement.setValue(0.0, forKey: "startX")
            measurement.setValue(0.0, forKey: "startY")
            measurement.setValue(0.0, forKey: "endX")
            measurement.setValue(0.0, forKey: "endY")
            measurement.setValue(Date(), forKey: "createdAt")
            if let wall = wall {
                measurement.setValue(wall, forKey: "wall")
            }
            if let room = room {
                measurement.setValue(room, forKey: "room")
            }
        }

        // Save diagonal if present
        if let diag = Int32(diagonalValue), MeasurementFormatter.isValid(diag) {
            let diagMeasurement = NSEntityDescription.insertNewObject(
                forEntityName: "MeasurementEntity", into: context
            )
            diagMeasurement.setValue(UUID(), forKey: "id")
            diagMeasurement.setValue("diagonal", forKey: "measurementType")
            diagMeasurement.setValue(diag, forKey: "valueMM")
            diagMeasurement.setValue(Int16(0), forKey: "sequenceIndex")
            diagMeasurement.setValue(0.0, forKey: "startX")
            diagMeasurement.setValue(0.0, forKey: "startY")
            diagMeasurement.setValue(0.0, forKey: "endX")
            diagMeasurement.setValue(0.0, forKey: "endY")
            diagMeasurement.setValue(Date(), forKey: "createdAt")
            if let wall = wall {
                diagMeasurement.setValue(wall, forKey: "wall")
            }
            if let room = room {
                diagMeasurement.setValue(room, forKey: "room")
            }
        }

        do {
            try context.save()
        } catch {
            print("MeasurementEntryViewModel saveMeasurements error: \(error)")
        }
    }

    func reset() {
        state = .idle
        currentValueText = ""
        runningMeasurements = []
        diagonalValue = ""
        triangulationResult = nil
    }
}
