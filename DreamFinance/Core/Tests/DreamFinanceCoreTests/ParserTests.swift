import XCTest
@testable import DreamFinanceCore

/// 下列 JSON 為依各 API 公開欄位格式手寫的測試樣本，數字非真實行情。
final class ParserTests: XCTestCase {
    func rows(_ json: String) throws -> [[String: Any]] {
        try Parse.rows(try Parse.json(Data(json.utf8), source: "t"), source: "t")
    }

    func testNumbersAndDates() {
        XCTAssertEqual(Parse.number("1,234.50"), 1234.5)
        XCTAssertEqual(Parse.number("+2.00"), 2)
        XCTAssertNil(Parse.number("--"))
        XCTAssertNil(Parse.number(""))
        XCTAssertEqual(Parse.rocDate("1150105")?.dayString(in: .twse), "2026-01-05")
        XCTAssertEqual(Parse.rocDate("115/01/05")?.dayString(in: .twse), "2026-01-05")
        XCTAssertNil(Parse.rocDate("abc"))
    }

    func testTWSEQuotesSkipInvalidRows() throws {
        let q = TaiwanProvider.parseTWSEQuotes(try rows("""
        [{"Date":"1150105","Code":"2330","Name":"台積電","ClosingPrice":"102.00","Change":"2.0000","TradeVolume":"1000"},
         {"Date":"1150105","Code":"9999","Name":"無成交","ClosingPrice":""}]
        """), stale: false)
        XCTAssertEqual(q.count, 1)
        XCTAssertEqual(q[0].stock.id, "twse:2330")
        XCTAssertEqual(q[0].previousClose, 100)
        XCTAssertEqual(q[0].changePercent!, 2, accuracy: 1e-9)
        XCTAssertEqual(q[0].freshness, .endOfDay)
    }

    func testIndexSign() throws {
        let i = TaiwanProvider.parseIndices(try rows("""
        [{"日期":"1150105","指數":"發行量加權股價指數","收盤指數":"20,000.00","漲跌":"-","漲跌點數":"100.00","漲跌百分比":"0.50"}]
        """))
        XCTAssertEqual(i[0].change, -100)
        XCTAssertEqual(i[0].changePercent, -0.5)
    }

    func testAnnouncementKeyWithTrailingSpace() throws {
        let n = TaiwanProvider.parseAnnouncements(try rows("""
        [{"發言日期":"1150105","公司代號":"2330","公司名稱":"台積電","主旨 ":"公告測試","說明":"內容"}]
        """), market: .twse)
        XCTAssertEqual(n.first?.category, .announcement)
        XCTAssertEqual(n.first?.stock, StockID(market: .twse, code: "2330"))
    }

    func testFinMindCandlesSortedAndValidated() throws {
        let c = FinMindProvider.parseCandles(try rows("""
        [{"date":"2026-01-06","open":10,"max":12,"min":9,"close":11,"Trading_Volume":5},
         {"date":"2026-01-05","open":10,"max":11,"min":9,"close":10,"Trading_Volume":5},
         {"date":"2026-01-07","open":0,"max":0,"min":0,"close":0,"Trading_Volume":0}]
        """), market: .twse)
        XCTAssertEqual(c.map(\.close), [10, 11])
    }

    func testFinancialRatios() throws {
        let p = FinMindProvider.parseFinancials(
            income: try rows(#"[{"date":"2025-09-30","type":"Revenue","value":200},{"date":"2025-09-30","type":"GrossProfit","value":100},{"date":"2025-09-30","type":"IncomeAfterTaxes","value":20}]"#),
            balance: try rows(#"[{"date":"2025-09-30","type":"TotalAssets","value":1000},{"date":"2025-09-30","type":"Liabilities","value":400},{"date":"2025-09-30","type":"Equity","value":600}]"#),
            cash: [])
        XCTAssertEqual(p[0].grossMargin, 50)
        XCTAssertEqual(p[0].debtRatio, 40)
        XCTAssertEqual(p[0].quarterlyROE!, 20.0 / 600 * 100, accuracy: 1e-9)
        XCTAssertNil(p[0].operatingCashFlow)
    }

    func testFinnhubQuoteRejectsUnknownSymbol() {
        XCTAssertThrowsError(try FinnhubProvider.parseQuote(["c": 0, "t": 0], stock: StockID(market: .us, code: "ZZZ"), name: "", stale: false))
    }

    func testFinnhubReportedFinancials() {
        let object: [String: Any] = ["data": [["endDate": "2025-09-30 00:00:00", "report": [
            "ic": [["concept": "us-gaap_Revenues", "value": 100], ["concept": "us-gaap_OperatingIncomeLoss", "value": 25]],
            "bs": [["concept": "us-gaap_Assets", "value": 50], ["concept": "us-gaap_Liabilities", "value": 10]],
        ]]]]
        let p = FinnhubProvider.parseFinancials(object)
        XCTAssertEqual(p.first?.period, "2025-09-30")
        XCTAssertEqual(p.first?.operatingMargin, 25)
        XCTAssertEqual(p.first?.debtRatio, 20)
    }

    func testClaudeParse() throws {
        XCTAssertEqual(try ClaudeClient.parse(Data(#"{"stop_reason":"end_turn","content":[{"type":"thinking","thinking":""},{"type":"text","text":"好"}]}"#.utf8)), "好")
        XCTAssertThrowsError(try ClaudeClient.parse(Data(#"{"stop_reason":"refusal","content":[]}"#.utf8)))
    }
}
