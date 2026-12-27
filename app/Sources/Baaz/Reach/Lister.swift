// Reads the controls again whenever the screen has come to rest after something changed, and keeps the
// last few lists, since the model answers about the one that came with its screenshot.
// Everything here happens on the session's queue; only the reading itself does not.

import AppKit

final class Lister: @unchecked Sendable {
    private static let keeps = 6
    /// What a step does shows only a moment after it.
    private static let pause = 150.0
    /// A video never comes to rest; after this long it is no reason to read again.
    private static let restless = 900.0

    private struct Look { let listing: Listing?, acted: Int, began: Double }

    private let queue: DispatchQueue, onList: (Listing) -> Void
    private var looks: [Look] = []
    private var isBusy = false, number = 0
    private var acted = 0, actedAt = 0.0, turn = 0
    private let load = PageLoad()
    private var isAsking = false
    /// Whether the page in front is still on its way, asked for a while after each step.
    private(set) var isLoading = false

    init(queue: DispatchQueue, onList: @escaping (Listing) -> Void) {
        self.queue = queue
        self.onList = onList
    }

    /// The list that belongs to a screenshot taken now, and whether a newer one is still to come.
    func current(acted: Int, _ screen: Stillness) -> (id: Int?, isReading: Bool) {
        let now = Clock.ms()
        if acted != self.acted { (self.acted, actedAt) = (acted, now) }
        askForPage(now)
        let last = looks.last
        let isOld = last == nil || last!.acted != acted || (last!.began < screen.movedAt && now - screen.restlessSince < Self.restless)
        if !isBusy, now - actedAt >= Self.pause || last == nil {
            let isStale = isOld || last!.began < screen.movedAt || last!.began < screen.changedAt
            if isOld ? !screen.isMoving || now - screen.restlessSince > Self.restless : isStale && now - last!.began > 700 { read() }
        }
        return (isOld ? nil : last?.listing?.id, isOld)
    }

    func listing(_ id: Int) -> Listing? { looks.last { $0.listing?.id == id }?.listing }

    /// What an older request still reads is thrown away.
    func forget() {
        turn += 1
        looks = []
        isBusy = false
    }

    private func askForPage(_ now: Double) {
        guard now - actedAt < 8000 else { return isLoading = false }
        guard !isAsking, let front = SystemQuestions.front, AppHabits.isBrowser(front.bundleIdentifier ?? "") else { if !isAsking { isLoading = false }; return }
        isAsking = true
        let pid = front.processIdentifier
        Reach.shared.queue.async { [weak self, load] in
            let answer = load.isLoading(in: pid)
            self?.queue.async { self?.isLoading = answer; self?.isAsking = false }
        }
    }

    private func read() {
        isBusy = true
        number += 1
        let mine = turn, id = number, acted = acted, began = Clock.ms()
        Task.detached(priority: .userInitiated) { [weak self] in
            let listing = await Reach.shared.listing(id: id)
            self?.queue.async {
                guard let self, mine == self.turn else { return }
                self.isBusy = false
                self.looks = self.looks.suffix(Self.keeps - 1) + [Look(listing: listing, acted: acted, began: began)]
                Diary.note("   \(listing?.numbered.count ?? 0) controls in \(listing?.app ?? "?") after \(Int(Clock.ms() - began)) ms")
                if let listing {
                    if Arguments.has("log-controls") { Diary.note("   " + listing.numbered.enumerated().map { "\($0) \($1.kind) “\($1.label)” \($1.layer)" }.joined(separator: " | ")) }
                    self.onList(listing)
                }
            }
        }
    }
}

extension Reach {
    /// The app that has the keyboard, which Spotlight takes without coming to the front.
    func listing(id: Int, of chosen: NSRunningApplication? = nil) async -> Listing? {
        guard Permission.control.isGranted else { return nil }
        let inUse = await ask { Self.inUse() }
        guard let app = chosen ?? inUse, let scene = await look(at: app, detailed: true) else { return nil }
        return Listing(scene, id: id, pid: app.processIdentifier, app: app.localizedName ?? "", around: await ask { Around.now() })
    }

    private static func inUse() -> NSRunningApplication? {
        if let spotlight = PlaceReader.openSpotlight() { return spotlight }
        let front = SystemQuestions.front
        let focused = AXRead.element(AXRead.value(AXUIElementCreateSystemWide(), "AXFocusedUIElement")).map(AXRead.pid)
        if let focused, focused != getpid(), focused != front?.processIdentifier, let app = NSRunningApplication(processIdentifier: focused), !SystemQuestions.owns(app) { return app }
        return front?.processIdentifier == getpid() ? nil : front
    }

    /// Where a control is by now; nil when it is gone, has another name or cannot be seen.
    func whereabouts(of control: Control, in pid: pid_t) async -> CGPoint? {
        await ask { (Presser.still(control) ?? Presser.again(control, pid: control.owner ?? pid))?.visibleCenter }
    }

    /// Something further up or down a page is brought into view, and is then where it says.
    func bringIntoView(_ control: Control) async -> CGPoint? {
        let old = await ask { () -> CGRect? in
            AXUIElementPerformAction(control.element, "AXScrollToVisible" as CFString)  // it may answer with an error and scroll all the same
            return AXRead.frame(AXRead.values(control.element, ["AXPosition", "AXSize"]))
        }
        var last = old
        for _ in 0..<14 where !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(60))
            let now = await ask { AXRead.frame(AXRead.values(control.element, ["AXPosition", "AXSize"])) }
            // It stands still, and is no longer flat.
            if let now, now == last, now.height > 4 { return await ask { Presser.still(control)?.visibleCenter } }
            last = now
        }
        return nil
    }

    func direct(menu item: AXUIElement) -> Gate.Direct {
        Gate.Direct(place: { [self] in await ask { PlaceReader.of(item) } }, press: { [self] in
            await ask { [.success, .cannotComplete].contains(AXUIElementPerformAction(item, "AXPress" as CFString)) }
        })
    }

    /// Chooses a file without a click, since a second click on its name begins a new name.
    func choosing(_ file: Control, in pid: pid_t) -> Gate.Direct {
        Gate.Direct(place: { [self] in await ask { Self.place(of: file) } }, press: { [self] in
            await ask { Self.choose(file.element) || Presser.again(file, pid: file.owner ?? pid).map { Self.choose($0.element) } ?? false }
        })
    }

    /// What a click on a file does. In a list it is the row that is chosen, a few steps up.
    static func isChosen(_ file: Control) -> Bool { AXRead.value(file.element, "AXSelected") as? Bool == true }

    private static func choose(_ file: AXUIElement) -> Bool {
        var at: AXUIElement? = file
        for _ in 0..<4 {
            guard let here = at else { return false }
            if AXUIElementSetAttributeValue(here, "AXSelected" as CFString, kCFBooleanTrue) == .success, AXRead.value(here, "AXSelected") as? Bool == true { return true }
            at = AXRead.element(AXRead.value(here, "AXParent"))
        }
        return false
    }

    /// A file opens without a double click, also when something lies over it.
    func opening(_ file: Control, in pid: pid_t) -> Gate.Direct {
        Gate.Direct(place: { [self] in await ask { Self.place(of: file) } }, deed: "double", press: { [self] in
            // Finder lets it pass without a word while another app is in front.
            if let finder = NSRunningApplication(processIdentifier: file.owner ?? pid), !finder.isActive {
                finder.activate()
                for _ in 0..<12 where !finder.isActive { try? await Task.sleep(for: .milliseconds(40)) }
            }
            return await ask {
                // Finder may have drawn its list anew since.
                for file in [file, Presser.again(file, pid: file.owner ?? pid)].compactMap({ $0 }) {
                    let answer = AXUIElementPerformAction(file.element, "AXOpen" as CFString)
                    if answer != .success { Diary.note("   opening it says \(answer.rawValue)") }
                    if ![.invalidUIElement, .actionUnsupported, .notImplemented].contains(answer) { return true }
                }
                return false
            }
        })
    }

    /// In a list the name of a file is what a field holds, so the field itself has none.
    private static func place(of file: Control) -> Place {
        var place = PlaceReader.of(file.element)
        if place.spot.label.isEmpty { place.spot.label = file.title }
        return place
    }

    func pressing(_ control: Control, in pid: pid_t) -> Gate.Direct {
        Gate.Direct(place: { [self] in await ask { PlaceReader.of(control.element) } }, press: { [self] in
            if case .pressed = await press(control, in: pid, unless: { false }) { true } else { false }
        })
    }

    /// For a control that another app's window lies over; nil when a click will do.
    func direct(_ control: Control, in pid: pid_t, at point: CGPoint) async -> Gate.Direct? {
        let pid = control.owner ?? pid
        guard await ask({ PlaceReader.isCovered(point, for: pid) }) else { return nil }
        return pressing(control, in: pid)
    }
}
