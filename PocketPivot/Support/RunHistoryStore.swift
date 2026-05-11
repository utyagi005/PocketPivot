import Foundation

final class RunHistoryStore {
    static let shared = RunHistoryStore()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(_ record: RunRecord) {
        var records = loadRecords()
        records.removeAll { $0.id == record.id }
        records.insert(record, at: 0)
        records = Array(records.prefix(Self.maxStoredRecords))
        persist(records)
    }

    func topRecords(for mode: GameMode, limit: Int = 5) -> [RunRecord] {
        Array(
            loadRecords()
                .filter { $0.mode == mode }
                .sorted(by: Self.scoreSort)
                .prefix(limit)
        )
    }

    func recentRecords(for mode: GameMode, limit: Int = 5) -> [RunRecord] {
        Array(
            loadRecords()
                .filter { $0.mode == mode }
                .sorted { $0.endedAt > $1.endedAt }
                .prefix(limit)
        )
    }

    func projectedRank(for mode: GameMode, score: Int, turns: Int) -> Int? {
        guard score > 0 else { return nil }

        let candidate = RunRecord(
            mode: mode,
            seedLabel: nil,
            score: score,
            turns: turns,
            maxCombo: 1,
            endedAt: .distantFuture
        )

        let ranked = loadRecords()
            .filter { $0.mode == mode }
            .sorted(by: Self.scoreSort)

        let insertionIndex = ranked.firstIndex { existing in
            Self.scoreSort(candidate, existing)
        } ?? ranked.count

        return insertionIndex + 1
    }

    private func loadRecords() -> [RunRecord] {
        guard let data = defaults.data(forKey: Self.storageKey),
              let records = try? decoder.decode([RunRecord].self, from: data) else {
            return []
        }
        return records
    }

    private func persist(_ records: [RunRecord]) {
        guard let data = try? encoder.encode(records) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func scoreSort(_ lhs: RunRecord, _ rhs: RunRecord) -> Bool {
        if lhs.score != rhs.score {
            return lhs.score > rhs.score
        }
        if lhs.turns != rhs.turns {
            return lhs.turns < rhs.turns
        }
        return lhs.endedAt > rhs.endedAt
    }

    private static let storageKey = "run.history.v1"
    private static let maxStoredRecords = 30
}
