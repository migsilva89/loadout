import XCTest
@testable import LoadoutCore

/// The rules for asking for a star: earned by real use, twice at most, never again after the
/// button, and only ever the public repository.
final class StarPromptTests: XCTestCase {
    private var suite: String!
    private var store: UserDefaults!
    private var calendar: Calendar!
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() {
        suite = "loadout.star-prompt-tests.\(UUID().uuidString)"
        store = UserDefaults(suiteName: suite)!
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
    }

    override func tearDown() {
        store.removePersistentDomain(forName: suite)
    }

    private var prompt: StarPrompt { StarPrompt(store: store, calendar: calendar) }
    private func day(_ n: Double, hour: Double = 10) -> Date { start.addingTimeInterval(n * 86_400 + hour * 3_600) }

    /// Five uses over three days, the threshold a new person has to reach.
    private func earnFirstAsk() {
        prompt.noteLaunch(updatingFromEarlier: false, now: day(0))
        for (d, h) in [(0.0, 1.0), (0, 2), (1, 1), (2, 1), (2, 2)] { prompt.noteUse(now: day(d, hour: h)) }
    }

    func testANewPersonIsNotAskedJustForOpeningTheApp() {
        prompt.noteLaunch(updatingFromEarlier: false, now: day(0))
        XCTAssertFalse(prompt.isDue(now: day(40)), "launches and time alone never earn an ask")
    }

    func testOneBusyDayIsNotEnough() {
        prompt.noteLaunch(updatingFromEarlier: false, now: day(0))
        for h in 0..<20 { prompt.noteUse(now: day(0, hour: Double(h) / 2)) }
        XCTAssertFalse(prompt.isDue(now: day(0, hour: 12)), "twenty uses, but all on one day")
    }

    func testThreeDaysWithTooFewUsesIsNotEnough() {
        prompt.noteLaunch(updatingFromEarlier: false, now: day(0))
        for d in 0..<3 { prompt.noteUse(now: day(Double(d))) }
        XCTAssertFalse(prompt.isDue(now: day(3)))
    }

    func testFiveUsesOverThreeDaysEarnsTheFirstAsk() {
        earnFirstAsk()
        XCTAssertTrue(prompt.isDue(now: day(2, hour: 3)))
    }

    func testSomebodyUpdatingIsAskedAfterTheirFirstUseNotBefore() {
        prompt.noteLaunch(updatingFromEarlier: true, now: day(0))
        XCTAssertFalse(prompt.isDue(now: day(0)), "no use yet this time round")
        prompt.noteUse(now: day(0, hour: 1))
        XCTAssertTrue(prompt.isDue(now: day(0, hour: 1)))
    }

    /// The first launch is recorded once: a later launch must not turn a new person into an
    /// "updating" one just because the first launch left preferences behind.
    func testTheFirstLaunchIsRecordedOnce() {
        prompt.noteLaunch(updatingFromEarlier: false, now: day(0))
        prompt.noteLaunch(updatingFromEarlier: true, now: day(5))
        prompt.noteUse(now: day(5))
        XCTAssertFalse(prompt.isDue(now: day(5)))
    }

    func testOnlyOneCardPerLaunch() {
        earnFirstAsk()
        XCTAssertFalse(prompt.isDue(now: day(3), shownThisLaunch: true))
    }

    func testNotNowAsksOnceMoreThirtyDaysLater() {
        earnFirstAsk()
        prompt.noteShown(now: day(3))
        prompt.noteUse(now: day(10))
        XCTAssertFalse(prompt.isDue(now: day(10)), "too soon after the first ask")
        prompt.noteUse(now: day(33))
        XCTAssertTrue(prompt.isDue(now: day(33)))
    }

    func testTwoAsksIsTheCeiling() {
        earnFirstAsk()
        prompt.noteShown(now: day(3))
        prompt.noteShown(now: day(33))
        for d in [70.0, 200, 400] {
            prompt.noteUse(now: day(d))
            XCTAssertFalse(prompt.isDue(now: day(d)), "day \(d)")
        }
    }

    func testClickingStarNeverAsksAgain() {
        earnFirstAsk()
        prompt.noteShown(now: day(3))
        prompt.noteStarClicked()
        prompt.noteUse(now: day(60))
        XCTAssertFalse(prompt.isDue(now: day(60)))
    }

    /// Closing the window without answering still spends the ask.
    func testAnUnansweredCardStillCounts() {
        earnFirstAsk()
        prompt.noteShown(now: day(3))
        prompt.noteUse(now: day(4))
        XCTAssertFalse(prompt.isDue(now: day(4)))
    }

    func testOnlyThePublicRepositoryIsEverOpened() {
        XCTAssertEqual(StarPrompt.repository.absoluteString, "https://github.com/migsilva89/loadout")
    }
}
