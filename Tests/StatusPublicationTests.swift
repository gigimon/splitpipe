import XCTest

final class StatusPublicationTests: XCTestCase {
    private let status = ProviderStatus(uid: 0, rules: [:], interfaces: ["en0"],
                                        network: NetworkState(defaultInterface: "en0"),
                                        activeFlows: 1, recentFlows: [])

    func testInitialAndRepeatedReplies() {
        for visible in [false, true] {
            XCTAssertTrue(status.shouldPublish(over: nil, forDisplay: visible))
            XCTAssertFalse(status.shouldPublish(over: status, forDisplay: visible))
            var reply = status
            reply.unruledApps = ["test": Date()]
            reply.listHashes = ["list": "new"]
            reply.rulesIncluded = false
            XCTAssertFalse(reply.shouldPublish(over: status, forDisplay: visible))
        }
    }

    func testCountersAndFlowContentsRefreshOnReturn() {
        var reply = status
        reply.activeFlows += 1
        XCTAssertFalse(reply.shouldPublish(over: status, forDisplay: false))
        XCTAssertTrue(reply.shouldPublish(over: status, forDisplay: true))
        reply.recentFlows = [FlowRecord(id: 1, date: Date(), app: "test", remote: "example.org",
                                        proto: "tcp", route: "direct", state: .active)]
        var updated = reply
        updated.recentFlows[0].bytesIn += 1
        XCTAssertFalse(updated.shouldPublish(over: reply, forDisplay: false))
        XCTAssertTrue(updated.shouldPublish(over: reply, forDisplay: true))
    }

    func testRoutingAndConfigurationChangesWhileHidden() {
        var reply = status
        reply.network?.defaultInterface = "utun1"
        XCTAssertTrue(reply.shouldPublish(over: status, forDisplay: false))
        reply = status
        reply.configProblem = "missing"
        XCTAssertTrue(reply.shouldPublish(over: status, forDisplay: false))
        XCTAssertTrue(status.shouldPublish(over: reply, forDisplay: false))
        reply = status
        reply.rules["test"] = AppRule(route: RouteID.direct, fallback: Fallback.block)
        XCTAssertTrue(reply.shouldPublish(over: status, forDisplay: false))
    }
}
