import Foundation

/// When to ask, at most twice ever, for a star on GitHub.
///
/// Stars are how people find Loadout, and the only way to get them is to ask — but an app that
/// nags is a worse app, so the rules are narrow:
///
/// - The ask waits for real use, not for launches. A use is something done *with* Loadout: an
///   edit saved, a switch flipped, a skill created, a message sent to an assistant. Opening the
///   app and looking does not count, so the window never asks somebody who has not got anything
///   out of it yet.
/// - Somebody new is asked once Loadout has earned it: five uses, spread over three different
///   days. One busy afternoon is not the same as coming back.
/// - Somebody updating from an earlier version already knows the app, so the first use after the
///   update is enough.
/// - "Not now" asks once more, thirty days later. "Star on GitHub" never asks again. Two asks is
///   the ceiling either way, and closing the card without answering spends one.
///
/// Nothing here leaves the machine: the counts live in `UserDefaults` and are only ever read by
/// this type. Answering "Star on GitHub" opens the public repository page and nothing else — the
/// star itself is the person's own click on GitHub.
///
/// Kept in the core, with the store and the clock handed in, so every rule above is a test rather
/// than something to wait thirty days for.
public struct StarPrompt {
    /// The one page this ever opens.
    public static let repository = URL(string: "https://github.com/migsilva89/loadout")!

    public static let maxAsks = 2
    public static let usesBeforeFirstAsk = 5
    public static let daysUsedBeforeFirstAsk = 3
    public static let daysBetweenAsks = 30.0

    enum Key {
        static let firstSeen = "starPromptFirstSeen"
        static let updatedFromEarlier = "starPromptUpdatedFromEarlier"
        static let uses = "starPromptUses"
        static let daysUsed = "starPromptDaysUsed"
        static let lastDayUsed = "starPromptLastDayUsed"
        static let asks = "starPromptAsks"
        static let lastAsked = "starPromptLastAsked"
        static let finished = "starPromptFinished"
    }

    private let store: UserDefaults
    private let calendar: Calendar

    public init(store: UserDefaults = .standard, calendar: Calendar = .current) {
        self.store = store
        self.calendar = calendar
    }

    /// Records the first launch, once. `updatingFromEarlier` is whether this Mac already held
    /// Loadout's preferences before this launch — which is why the caller must decide it before
    /// anything else writes a default.
    public func noteLaunch(updatingFromEarlier: Bool, now: Date = Date()) {
        guard store.object(forKey: Key.firstSeen) == nil else { return }
        store.set(now, forKey: Key.firstSeen)
        store.set(updatingFromEarlier, forKey: Key.updatedFromEarlier)
    }

    /// One real use. Counts it, and counts the day if it is a new one.
    public func noteUse(now: Date = Date()) {
        store.set(store.integer(forKey: Key.uses) + 1, forKey: Key.uses)
        let day = calendar.startOfDay(for: now)
        if let last = store.object(forKey: Key.lastDayUsed) as? Date, last == day { return }
        store.set(day, forKey: Key.lastDayUsed)
        store.set(store.integer(forKey: Key.daysUsed) + 1, forKey: Key.daysUsed)
    }

    /// Whether this is the moment to ask. `shownThisLaunch` keeps it to one card per launch even
    /// when the rules would allow another.
    public func isDue(now: Date = Date(), shownThisLaunch: Bool = false) -> Bool {
        guard !shownThisLaunch, !store.bool(forKey: Key.finished) else { return false }
        let asks = store.integer(forKey: Key.asks)
        guard asks < Self.maxAsks else { return false }
        // Only ever straight after a use, and the use is what got us here; with none at all the
        // person has done nothing yet, update or not.
        let uses = store.integer(forKey: Key.uses)
        guard uses > 0 else { return false }

        if asks == 0 {
            if store.bool(forKey: Key.updatedFromEarlier) { return true }
            return uses >= Self.usesBeforeFirstAsk
                && store.integer(forKey: Key.daysUsed) >= Self.daysUsedBeforeFirstAsk
        }
        guard let lastAsked = store.object(forKey: Key.lastAsked) as? Date else { return false }
        return now.timeIntervalSince(lastAsked) >= Self.daysBetweenAsks * 86_400
    }

    /// The card went on screen. Counted when shown rather than when answered: closing the window
    /// without choosing is an answer too, and must not mean "ask again tomorrow".
    public func noteShown(now: Date = Date()) {
        store.set(store.integer(forKey: Key.asks) + 1, forKey: Key.asks)
        store.set(now, forKey: Key.lastAsked)
    }

    /// "Star on GitHub" was clicked. Never asks again, whether or not the star was given.
    public func noteStarClicked() {
        store.set(true, forKey: Key.finished)
    }
}
