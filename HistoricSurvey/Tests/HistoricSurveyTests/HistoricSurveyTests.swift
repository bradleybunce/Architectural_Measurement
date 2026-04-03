import XCTest
@testable import HistoricSurvey

final class HistoricSurveyTests: XCTestCase {

    // MARK: - NGR Validation Tests

    func testValidNGR() {
        XCTAssertTrue(ValidationService.validateNGR("TL 456 234"))
        XCTAssertTrue(ValidationService.validateNGR("SP1234"))
        XCTAssertTrue(ValidationService.validateNGR("SP 12345 67890"))
        XCTAssertTrue(ValidationService.validateNGR("SU12"))
    }

    func testInvalidNGR() {
        XCTAssertFalse(ValidationService.validateNGR(""))
        XCTAssertFalse(ValidationService.validateNGR("XX 123 456"))  // Invalid letter pair
        XCTAssertFalse(ValidationService.validateNGR("TL 123"))      // Odd number of digits
        XCTAssertFalse(ValidationService.validateNGR("T"))            // Too short
        XCTAssertFalse(ValidationService.validateNGR("TL"))           // No digits
    }

    // MARK: - Measurement Formatter Tests

    func testFormatMM() {
        XCTAssertEqual(MeasurementFormatter.formatMM(1500), "1500 mm")
        XCTAssertEqual(MeasurementFormatter.formatMM(0), "0 mm")
    }

    func testFormatAsMetres() {
        XCTAssertEqual(MeasurementFormatter.formatAsMetres(1500), "1.500 m")
        XCTAssertEqual(MeasurementFormatter.formatAsMetres(1000), "1.000 m")
        XCTAssertEqual(MeasurementFormatter.formatAsMetres(500), "0.500 m")
    }

    func testMeasurementValidity() {
        XCTAssertTrue(MeasurementFormatter.isValid(100))
        XCTAssertTrue(MeasurementFormatter.isValid(1))
        XCTAssertFalse(MeasurementFormatter.isValid(0))
        XCTAssertFalse(MeasurementFormatter.isValid(-1))
    }

    func testSegmentLength() {
        XCTAssertEqual(MeasurementFormatter.segmentLength(previous: 0, current: 1500), 1500)
        XCTAssertEqual(MeasurementFormatter.segmentLength(previous: 1500, current: 3200), 1700)
    }

    // MARK: - Diagonal Tolerance Tests

    func testDiagonalTolerance() {
        let expected = MeasurementFormatter.expectedDiagonal(width: 3000, length: 4000)
        XCTAssertEqual(expected, 5000) // 3-4-5 triangle

        XCTAssertTrue(MeasurementFormatter.isDiagonalWithinTolerance(measured: 5000, expected: 5000))
        XCTAssertTrue(MeasurementFormatter.isDiagonalWithinTolerance(measured: 5015, expected: 5000))
        XCTAssertTrue(MeasurementFormatter.isDiagonalWithinTolerance(measured: 4985, expected: 5000))
        XCTAssertFalse(MeasurementFormatter.isDiagonalWithinTolerance(measured: 5025, expected: 5000))
        XCTAssertFalse(MeasurementFormatter.isDiagonalWithinTolerance(measured: 4975, expected: 5000))
    }

    // MARK: - Drawing Scale Tests

    func testDrawingScaleDisplay() {
        let scale = DrawingScale.standard(denominator: 50)
        XCTAssertEqual(scale.displayName, "1:50")
        XCTAssertEqual(scale.denominator, 50)
    }

    func testCustomScale() {
        let scale = DrawingScale.custom(denominator: 75)
        XCTAssertEqual(scale.displayName, "1:75")
        XCTAssertEqual(scale.denominator, 75)
    }

    // MARK: - Enum Tests

    func testFeatureCategorySubtypes() {
        XCTAssertFalse(FeatureCategory.wall.subtypes.isEmpty)
        XCTAssertFalse(FeatureCategory.opening.subtypes.isEmpty)
        XCTAssertFalse(FeatureCategory.overhead.subtypes.isEmpty)
        XCTAssertFalse(FeatureCategory.floorDetail.subtypes.isEmpty)
        XCTAssertFalse(FeatureCategory.stair.subtypes.isEmpty)
        XCTAssertFalse(FeatureCategory.fireplace.subtypes.isEmpty)
        XCTAssertFalse(FeatureCategory.timberFrame.subtypes.isEmpty)
    }

    func testClassificationLevels() {
        XCTAssertEqual(ClassificationLevel.confirmed.lineStyle, .solid)
        XCTAssertEqual(ClassificationLevel.inferred.lineStyle, .dashed)
        XCTAssertEqual(ClassificationLevel.conjectural.lineStyle, .dotted)
    }

    func testOutputFormats() {
        XCTAssertEqual(OutputFormat.pdf.fileExtension, "pdf")
        XCTAssertEqual(OutputFormat.json.fileExtension, "json")
        XCTAssertEqual(OutputFormat.csv.fileExtension, "csv")
        XCTAssertEqual(OutputFormat.dxf.fileExtension, "dxf")
    }

    // MARK: - Drawing Conventions Tests

    func testWallConventionStyles() {
        let confirmedStyle = DrawingConventions.wallStyle(wallType: "existing", classification: "confirmed")
        XCTAssertNil(confirmedStyle.dashPattern) // solid line
        XCTAssertEqual(confirmedStyle.lineWidth, 2.0)

        let inferredStyle = DrawingConventions.wallStyle(wallType: "existing", classification: "inferred")
        XCTAssertNotNil(inferredStyle.dashPattern) // dashed

        let formerStyle = DrawingConventions.wallStyle(wallType: "former", classification: "confirmed")
        XCTAssertNotNil(formerStyle.dashPattern) // always dashed
        XCTAssertEqual(formerStyle.lineWidth, 1.0)
    }

    // MARK: - Core Data Stack Tests

    func testCoreDataStackCreation() {
        let stack = CoreDataStack(inMemory: true)
        XCTAssertNotNil(stack.viewContext)
    }

    func testSurveyCreation() {
        let stack = CoreDataStack(inMemory: true)
        let context = stack.viewContext

        let survey = CoreDataManager.createSurvey(
            buildingName: "Test Manor",
            streetAddress: "1 High Street",
            town: "Oxford",
            county: "Oxfordshire",
            parish: "St Mary",
            gridReference: "SP 5106 0610",
            surveyorName: "John Smith",
            draughtspersonName: "Jane Doe",
            surveyDateStart: Date(),
            context: context
        )

        XCTAssertEqual(survey.value(forKey: "buildingName") as? String, "Test Manor")
        XCTAssertEqual(survey.value(forKey: "town") as? String, "Oxford")
        XCTAssertNotNil(survey.value(forKey: "id"))

        let fetched = CoreDataManager.fetchSurveys(context: context)
        XCTAssertEqual(fetched.count, 1)
    }
}
