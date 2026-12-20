import Foundation
import Testing

@testable import CodCast

struct TimeFormatterTests {
    @Test(arguments: [
        (0.0, "0:00"),
        (9.0, "0:09"),
        (59.0, "0:59"),
        (60.0, "1:00"),
        (110.0, "1:50"),
        (162.0, "2:42"),
        (391.0, "6:31"),
        (756.0, "12:36"),
        (599.0, "9:59")
    ])
    func underAnHourUsesMinutesAndSeconds(seconds: TimeInterval, expected: String) {
        #expect(TimeFormatter.string(from: seconds) == expected)
    }

    @Test(arguments: [
        (3600.0, "1:00:00"),
        (3661.0, "1:01:01"),
        (7325.0, "2:02:05")
    ])
    func anHourAndAboveUsesHours(seconds: TimeInterval, expected: String) {
        #expect(TimeFormatter.string(from: seconds) == expected)
    }

    @Test func fractionsTruncateRatherThanRound() {
        #expect(TimeFormatter.string(from: 110.9) == "1:50")
    }

    @Test func nonFiniteValuesFallBackToZero() {
        #expect(TimeFormatter.string(from: .nan) == "0:00")
        #expect(TimeFormatter.string(from: .infinity) == "0:00")
    }

    @Test func negativeValuesKeepTheirSign() {
        #expect(TimeFormatter.string(from: -65) == "-1:05")
    }
}
