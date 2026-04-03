import Foundation

struct OnboardingPage: Identifiable {
    let id = UUID()
    let iconName: String
    let title: String
    let description: String
    let bulletPoints: [String]
    let isLastPage: Bool
}

enum OnboardingContent {
    static let pages: [OnboardingPage] = [
        // 1. Welcome
        OnboardingPage(
            iconName: "building.columns",
            title: "Welcome to Historic Survey",
            description: "A professional tool for recording measured surveys of historic buildings to Historic England Level 3 Record standards.",
            bulletPoints: [
                "Designed for MSt Building History fieldwork",
                "Follows Adams and Menuge drawing conventions",
                "Works completely offline in the field"
            ],
            isLastPage: false
        ),
        // 2. Running Measurements
        OnboardingPage(
            iconName: "ruler",
            title: "Running Measurements",
            description: "Record cumulative measurements along each wall face rather than isolated point-to-point distances. This is the primary workflow for measured survey.",
            bulletPoints: [
                "Measure continuously from a fixed datum point",
                "Each feature is recorded as distance from the datum",
                "Eliminates cumulative rounding errors",
                "Tap to add each measurement along the run"
            ],
            isLastPage: false
        ),
        // 3. Triangulation
        OnboardingPage(
            iconName: "triangle",
            title: "Triangulation & Diagonals",
            description: "Diagonal checks ensure your room measurements are accurate. Measure corner-to-corner across each space to verify geometry.",
            bulletPoints: [
                "Measure at least one diagonal per room",
                "Compare against running measurement totals",
                "20mm tolerance flags potential errors",
                "Essential for detecting out-of-square rooms"
            ],
            isLastPage: false
        ),
        // 4. Feature Types
        OnboardingPage(
            iconName: "list.bullet.rectangle",
            title: "Feature Types",
            description: "Record a comprehensive range of architectural features based on the Menuge checklist for thorough historic building analysis.",
            bulletPoints: [
                "Walls: thickness, materials, bonding patterns",
                "Openings: doors, windows, blocked features",
                "Overhead: beams, joists, ceiling details",
                "Floor features, stairs, fireplaces",
                "Timber frame elements and joints"
            ],
            isLastPage: false
        ),
        // 5. Annotation Guide
        OnboardingPage(
            iconName: "text.bubble",
            title: "Annotations",
            description: "Add both record annotations (objective observations) and interpretative annotations (your analysis) to enrich the survey drawing.",
            bulletPoints: [
                "Label rooms with names and function",
                "Use standard abbreviations where possible",
                "Record inscriptions, dates, and marks",
                "Keep density appropriate to drawing scale"
            ],
            isLastPage: false
        ),
        // 6. Export Options
        OnboardingPage(
            iconName: "square.and.arrow.up",
            title: "Export Options",
            description: "Share your completed survey in multiple professional formats suitable for reports, archives, and further analysis.",
            bulletPoints: [
                "PDF with title block and drawing conventions",
                "JSON and CSV for raw measurement data",
                "DXF for import into CAD software"
            ],
            isLastPage: false
        ),
        // 7. Fieldwork Tips
        OnboardingPage(
            iconName: "lightbulb",
            title: "Fieldwork Tips",
            description: "Follow these best practices in the field to produce accurate, complete, and reliable survey records.",
            bulletPoints: [
                "Start with an overall plan before details",
                "Work systematically room by room",
                "Always take diagonal checks",
                "Photograph everything you measure",
                "Note uncertainties and access limitations"
            ],
            isLastPage: false
        ),
        // 8. Get Started
        OnboardingPage(
            iconName: "checkmark.seal",
            title: "Ready to Survey",
            description: "You are all set to begin recording your first historic building survey. Remember: running measurements, diagonals, and thorough annotation are the keys to a quality record.",
            bulletPoints: [
                "Pinch to zoom the drawing canvas",
                "Long-press to add features and annotations",
                "Swipe between rooms in the room list"
            ],
            isLastPage: true
        )
    ]
}
