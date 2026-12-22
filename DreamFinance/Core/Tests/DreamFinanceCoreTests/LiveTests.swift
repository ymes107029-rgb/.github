import XCTest
@testable import DreamFinanceCore

/// 連真實 API 的測試，預設略過。執行：DF_LIVE=1 swift test --package-path Core
final class LiveTests: XCTestCase {
    func testRealSources() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DF_LIVE"] == "1", "設定 DF_LIVE=1 才連網")
        let service = MarketDataService(keys: ProviderKeys(), cache: ResponseCache())
        let tsmc = StockInfo(stock: StockID(market: .twse, code: "2330"), name: "台積電")

        let set = await service.dataset(tsmc)
        XCTAssertEqual(set.issues, [])
        XCTAssertGreaterThan(set.candles.count, 200)
        XCTAssertNotNil(set.quote)
        XCTAssertNotNil(set.valuation?.pbRatio)
        let latest = try XCTUnwrap(set.financials.last)
        for value in [latest.grossMargin, latest.operatingMargin, latest.quarterlyROE, latest.debtRatio, latest.operatingCashFlow, latest.eps] {
            XCTAssertNotNil(value)
        }

        let indices = try await service.taiwan.indices()
        XCTAssertTrue(indices.contains { $0.name == "發行量加權股價指數" })
        let us = try await service.usIndices()
        XCTAssertEqual(us.count, 3)
        for market in [Market.twse, .tpex] {
            let quotes = try await service.taiwan.allQuotes(market)
            XCTAssertGreaterThan(quotes.count, 500)
            let notices = try await service.taiwan.announcements(market)
            XCTAssertFalse(notices.isEmpty)
        }
        let otc = try await service.search("環球晶")
        XCTAssertTrue(otc.contains { $0.stock.id == "tpex:6488" })
        print(ReportEngine.report(.comprehensive, datasets: [set]))
    }
}
