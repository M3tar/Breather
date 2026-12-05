import Foundation
import Combine

enum RestSource: String, Codable {
    case countdown, automatic, manual, skipped
    case pending, overdue, reset, mirroringEnded, timedPauseEnded, ended, uncredited

    var completed: Bool { self == .countdown || self == .automatic || self == .manual }
    var open: Bool { self == .pending || self == .overdue }

    var title: String {
        switch self {
        case .countdown: L.tr("短休息计时结束")
        case .automatic: L.tr("自动计为休息", context: "restHistory")
        case .manual: L.tr("我刚休息过")
        case .skipped: L.tr("跳过休息", context: "restHistory")
        case .pending: L.tr("待补休")
        case .overdue: L.tr("延后超时")
        case .reset: L.tr("已重置计时")
        case .mirroringEnded: L.tr("镜像结束后已重新计时")
        case .timedPauseEnded: L.tr("定时暂停到点后已重新计时")
        case .ended: L.tr("补休已结束")
        case .uncredited: ""
        }
    }
}

struct SnoozeRound: Codable, Equatable {
    var clicks: [Date]
    var elapsed = 0
    let threshold: Int
    var overdueAt: Date?
}

struct RestEvent: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    let source: RestSource
    var snooze: SnoozeRound? = nil

    /// Closed rounds are immutable, even if a delayed callback replays an earlier snapshot.
    func supersedes(_ previous: RestEvent) -> Bool {
        guard previous.source.open, let old = previous.snooze, let snooze else { return false }
        return snooze.clicks.count >= old.clicks.count && snooze.elapsed >= old.elapsed
    }

    func rows(calendar: Calendar) -> [RestDayRow] {
        guard let snooze, let last = snooze.clicks.last else {
            return [RestDayRow(event: self, date: date, showsStatus: true)]
        }
        let clicksByDay = Dictionary(grouping: snooze.clicks, by: calendar.startOfDay)
        // A long absence retains the already recorded clicks (and any earlier timeout).
        let statusDate: Date? = switch source {
        case .uncredited: snooze.overdueAt
        case .pending: last
        default: date
        }
        let statusDay = statusDate.map(calendar.startOfDay)
        var dates = Set(clicksByDay.keys)
        if let statusDay { dates.insert(statusDay) }
        return dates.compactMap { day in
            let clicks = clicksByDay[day] ?? []
            let showsStatus = day == statusDay
            guard let rowDate = showsStatus && source != .pending ? statusDate : clicks.first else { return nil }
            return RestDayRow(event: self, date: rowDate, showsStatus: showsStatus, clicks: clicks)
        }
    }
}

struct RestDayRow: Identifiable, Equatable {
    let event: RestEvent
    let date: Date
    let showsStatus: Bool
    var clicks: [Date] = []
    var id: UUID { event.id }
    var source: RestSource { event.source == .uncredited && showsStatus ? .overdue : event.source }
    var overdue: Bool { event.snooze?.overdueAt != nil }
    var hasUnresolvedSnooze: Bool {
        guard event.snooze != nil else { return false }
        return overdue || (!source.completed && (source != .skipped || !showsStatus))
    }
}

struct RestDay: Identifiable {
    let id: Date
    let rows: [RestDayRow]
    init(id: Date, rows: [RestDayRow]) { self.id = id; self.rows = rows }
    init(id: Date, events: [RestEvent]) {
        self.init(id: id, rows: events.map { RestDayRow(event: $0, date: $0.date, showsStatus: true) })
    }
    var events: [RestEvent] { rows.filter(\.showsStatus).map(\.event) }
    var skipped: Int { rows.filter { $0.showsStatus && $0.source == .skipped }.count }
    var completed: Int { rows.filter { $0.showsStatus && $0.source.completed }.count }
    var onlySnoozed: Bool { completed == 0 && skipped == 0 && snoozes > 0 }
    var snoozes: Int { rows.reduce(0) { $0 + $1.clicks.count } }
    var hasUnresolvedSnooze: Bool { rows.contains(where: \.hasUnresolvedSnooze) }
    var clean: Bool { completed > 0 && skipped == 0 && !hasUnresolvedSnooze }
}

@MainActor
final class RestHistory: ObservableObject {
    @Published private(set) var events: [RestEvent] = []
    @Published private(set) var today: Date
    @Published private(set) var unavailable = false
    private let file: URL
    private let calendar: Calendar
    private var pending: [UUID: RestEvent] = [:]
    private var closeInterrupted: Bool

    // Only this small checkpoint is rewritten on an overdue tick. The full 30-day ledger
    // changes at a click, a transition, a retry or midnight.
    private struct Progress: Codable {
        let id: UUID
        let elapsed: Int
    }
    private var progressFile: URL { file.appendingPathExtension("progress") }

    static var applicationFile: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? "Breather")
            .appendingPathComponent("rest-history.json")
    }

    init(file: URL = RestHistory.applicationFile, now: Date = Date(), calendar: Calendar = .autoupdatingCurrent, closeInterrupted: Bool = false) {
        self.file = file
        self.calendar = calendar
        self.closeInterrupted = closeInterrupted
        today = calendar.startOfDay(for: now)
        synchronize()
    }

    func record(_ event: RestEvent) {
        if let old = pending[event.id], !event.supersedes(old) { return }
        pending[event.id] = event
        synchronize()
    }

    func updateSnoozeProgress(_ event: RestEvent) {
        guard let details = event.snooze, event.source == .overdue else { return }
        if unavailable {
            record(event)
            return
        }
        guard let index = events.firstIndex(where: { $0.id == event.id }),
              event.supersedes(events[index]) else { return }
        do {
            let checkpoint = Progress(id: event.id, elapsed: details.elapsed)
            try JSONEncoder().encode(checkpoint).write(to: progressFile, options: .atomic)
            events[index] = event
        } catch {
            pending[event.id] = event
            unavailable = true
        }
    }

    func refresh(at date: Date) {
        let day = calendar.startOfDay(for: date)
        guard today != day else { return }
        today = day
        synchronize()
    }

    func retry() { synchronize() }

    private func synchronize() {
        do {
            let saved: [RestEvent]
            do {
                saved = try JSONDecoder().decode([RestEvent].self, from: Data(contentsOf: file))
            } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
                saved = []
            }
            let cutoff = calendar.date(byAdding: .day, value: -29, to: today)!
            var byID: [UUID: RestEvent] = [:]
            func insert(_ event: RestEvent) {
                if let old = byID[event.id], !event.supersedes(old) { return }
                byID[event.id] = event
            }
            let progressData: Data?
            do {
                progressData = try Data(contentsOf: progressFile)
            } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
                progressData = nil
            }
            // A damaged checkpoint can lose elapsed ticks since the last ledger write.
            // The ledger still owns the clicks, threshold and last confirmed result.
            let progress = progressData.flatMap { try? JSONDecoder().decode(Progress.self, from: $0) }
            for var event in saved {
                // Never revive an expired open round during launch recovery.
                guard max(event.date, event.snooze?.clicks.last ?? event.date) >= cutoff else { continue }
                if event.source == .overdue, let progress, progress.id == event.id, let details = event.snooze {
                    event.snooze?.elapsed = max(details.elapsed, progress.elapsed)
                }
                if closeInterrupted && event.source.open {
                    // No exit callback: keep the last observed evidence on its original day.
                    insert(RestEvent(id: event.id, date: event.date, source: .uncredited, snooze: event.snooze))
                } else {
                    insert(event)
                }
            }
            for event in pending.values { insert(event) }
            let next = byID.values.filter { max($0.date, $0.snooze?.clicks.last ?? $0.date) >= cutoff }
                .sorted { $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date < $1.date }
            if next != saved {
                try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try JSONEncoder().encode(next).write(to: file, options: .atomic)
            }
            if progressData != nil { try? FileManager.default.removeItem(at: progressFile) }
            closeInterrupted = false
            events = next
            pending.removeAll()
            unavailable = false
        } catch {
            unavailable = true
        }
    }

    func days(_ count: Int) -> [RestDay] {
        var rows: [RestDayRow] = events.flatMap { $0.rows(calendar: calendar) }
        rows.sort {
            $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date < $1.date
        }
        let byDay = Dictionary(grouping: rows) { calendar.startOfDay(for: $0.date) }
        return (1-count...0).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today).map { RestDay(id: $0, rows: byDay[$0] ?? []) }
        }
    }
}
