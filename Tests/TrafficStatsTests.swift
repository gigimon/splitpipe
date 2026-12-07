import XCTest

/// Статистика трафика: сохранение на диск и работа без него.
final class TrafficStatsTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("splitpipe-stats-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: dir)
    }

    private func rows(_ stats: TrafficStats) -> [StatRow] {
        stats.query(from: Date(timeIntervalSince1970: 0), bucket: 3600)
    }

    func testSavesAndLoadsWhenEnabled() {
        let url = dir.appendingPathComponent("stats.json")
        let stats = TrafficStats(url: url)
        stats.add(app: "com.example.app", route: "direct", down: 1000, up: 10, flows: 1)
        stats.save()
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        let loaded = TrafficStats(url: url)
        let loadedRows = rows(loaded)
        XCTAssertEqual(loadedRows.count, 1)
        XCTAssertEqual(loadedRows.first?.app, "com.example.app")
        XCTAssertEqual(loadedRows.first?.down, 1000)
    }

    func testDisabledKeepsInMemoryButRemovesFile() {
        let url = dir.appendingPathComponent("stats.json")
        let stats = TrafficStats(url: url)
        stats.add(app: "com.example.app", route: "direct", down: 1000)
        stats.save()
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        stats.setPersists(false)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        // Экран статистики продолжает работать, пока работает расширение.
        XCTAssertEqual(rows(stats).count, 1)

        stats.add(app: "com.example.app", route: "direct", down: 500)
        stats.save()
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(rows(stats).first?.down, 1500)
    }

    func testEnablingWritesAccumulatedStats() {
        let url = dir.appendingPathComponent("stats.json")
        let stats = TrafficStats(url: url, persists: false)
        stats.add(app: "com.example.app", route: "direct", down: 1000)
        stats.save()
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))

        stats.setPersists(true)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(TrafficStats(url: url).query(from: Date(timeIntervalSince1970: 0), bucket: 3600).count, 1)
    }

    func testResetRemovesFileWhenDisabled() {
        let url = dir.appendingPathComponent("stats.json")
        let stats = TrafficStats(url: url)
        stats.add(app: "com.example.app", route: "direct", down: 1000)
        stats.save()
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        stats.setPersists(false)
        stats.add(app: "com.example.app", route: "direct", down: 500)
        stats.reset()
        XCTAssertTrue(rows(stats).isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }
}
