import XCTest
@testable import StrandDesign

final class GooseKitTests: XCTestCase {
    func testFractionIsHeldInsideTheRange() {
        XCTAssertEqual(GooseGraph.fraction(5, in: 0...10), 0.5)
        XCTAssertEqual(GooseGraph.fraction(-3, in: 0...10), 0)
        XCTAssertEqual(GooseGraph.fraction(30, in: 0...10), 1)
        XCTAssertEqual(GooseGraph.fraction(7, in: 7...7), 0.5)
        XCTAssertEqual(GooseGraph.fraction(.nan, in: 0...10), 0)
    }

    func testScaleKeepsTheSmallestBarVisible() {
        let s = GooseGraph.scale([95, 97, 98])
        XCTAssertGreaterThan(GooseGraph.fraction(95, in: s), 0.2)
        XCTAssertEqual(GooseGraph.fraction(98, in: s), 1)
        XCTAssertEqual(GooseGraph.scale([4, 8], fromZero: true), 0...8)
        XCTAssertEqual(GooseGraph.scale([]), 0...1)
        XCTAssertGreaterThan(GooseGraph.scale([0, 0], fromZero: true).upperBound, 0)
    }

    func testThinningAveragesInOrderAndKeepsGaps() {
        XCTAssertEqual(GooseGraph.thin([1, 3, nil, nil, 5, 7], to: 3), [2, nil, 6])
        XCTAssertEqual(GooseGraph.thin([1, 2], to: 5), [1, 2])
        XCTAssertEqual(GooseGraph.thin(Array(repeating: 4, count: 365), to: 30).count, 30)
    }

    func testSliderPlacesValueAgainstTheUsualRange() {
        let above = GooseUsualSlider(value: 64, usual: 48...60, hue: .charge)
        XCTAssertGreaterThan(above.position, above.usual.upperBound)
        let inside = GooseUsualSlider(value: 52, usual: 50...56, hue: .heart)
        XCTAssertTrue(inside.usual.contains(inside.position))
        let far = GooseUsualSlider(value: 500, usual: 50...56, hue: .heart)
        XCTAssertLessThanOrEqual(far.position, 1)
    }
}
