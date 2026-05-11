import Foundation

final class DailyChallengeStore {
    static let shared = DailyChallengeStore()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadSnapshot(for seedLabel: String) -> DailyRunSnapshot? {
        decode(DailyRunSnapshot.self, forKey: snapshotKey(seedLabel))
    }

    func saveSnapshot(_ snapshot: DailyRunSnapshot) {
        encode(snapshot, forKey: snapshotKey(snapshot.seedLabel))
    }

    func loadBestRecord(for seedLabel: String) -> DailyBestRecord? {
        decode(DailyBestRecord.self, forKey: bestKey(seedLabel))
    }

    func saveBestRecord(_ record: DailyBestRecord) {
        encode(record, forKey: bestKey(record.seedLabel))
    }

    private func snapshotKey(_ seedLabel: String) -> String {
        "daily.snapshot.\(seedLabel)"
    }

    private func bestKey(_ seedLabel: String) -> String {
        "daily.best.\(seedLabel)"
    }

    private func encode<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private func decode<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? decoder.decode(type, from: data)
    }
}

final class DailyStreakStore {
    static let shared = DailyStreakStore()

    private struct PersistedStreak: Codable {
        var currentStreak: Int
        var bestStreak: Int
        var lastPlayedSeedLabel: String?
    }

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let calendar = Calendar(identifier: .gregorian)
    private let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd"
        return formatter
    }()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func snapshot(for seedLabel: String) -> DailyStreakSnapshot {
        let persisted = loadPersisted()
        let hasPlayedToday = persisted.lastPlayedSeedLabel == seedLabel
        let canContinueToday = isPreviousDay(persisted.lastPlayedSeedLabel, comparedTo: seedLabel)
        let activeStreak = (hasPlayedToday || canContinueToday) ? persisted.currentStreak : 0

        return DailyStreakSnapshot(
            currentStreak: activeStreak,
            bestStreak: max(persisted.bestStreak, activeStreak),
            lastPlayedSeedLabel: persisted.lastPlayedSeedLabel,
            hasPlayedToday: hasPlayedToday,
            canContinueToday: canContinueToday
        )
    }

    @discardableResult
    func recordPlay(for seedLabel: String) -> DailyStreakSnapshot {
        var persisted = loadPersisted()

        if persisted.lastPlayedSeedLabel == seedLabel {
            return snapshot(for: seedLabel)
        }

        if isPreviousDay(persisted.lastPlayedSeedLabel, comparedTo: seedLabel) {
            persisted.currentStreak = max(persisted.currentStreak, 1) + 1
        } else {
            persisted.currentStreak = 1
        }

        persisted.bestStreak = max(persisted.bestStreak, persisted.currentStreak)
        persisted.lastPlayedSeedLabel = seedLabel
        savePersisted(persisted)

        return snapshot(for: seedLabel)
    }

    private func loadPersisted() -> PersistedStreak {
        guard let data = defaults.data(forKey: Self.storageKey),
              let persisted = try? decoder.decode(PersistedStreak.self, from: data) else {
            return PersistedStreak(currentStreak: 0, bestStreak: 0, lastPlayedSeedLabel: nil)
        }

        return persisted
    }

    private func savePersisted(_ persisted: PersistedStreak) {
        guard let data = try? encoder.encode(persisted) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private func isPreviousDay(_ lhs: String?, comparedTo rhs: String) -> Bool {
        guard let lhsDate = lhs.flatMap(formatter.date(from:)),
              let rhsDate = formatter.date(from: rhs) else {
            return false
        }

        return calendar.dateComponents([.day], from: lhsDate, to: rhsDate).day == 1
    }

    private static let storageKey = "daily.streak.v1"
}
