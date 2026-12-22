import XCTest
@testable import DreamFinanceCore

final class IndicatorTests: XCTestCase {
    func testSMA() {
        XCTAssertEqual(Indicators.sma([1, 2, 3, 4, 5], period: 3), [nil, nil, 2, 3, 4])
        XCTAssertEqual(Indicators.sma([1, 2], period: 3), [nil, nil])
    }
    func testEMA() {
        let e = Indicators.ema([1, 2, 3, 4], period: 3)
        XCTAssertEqual(e[2], 2)
        XCTAssertEqual(e[3]!, 3, accuracy: 1e-9)
    }
    func testRSIExtremes() {
        let up = (1...30).map(Double.init)
        XCTAssertEqual(Indicators.rsi(up).last!, 100)
        XCTAssertEqual(Indicators.rsi(up.reversed()).last!, 0)
        XCTAssertEqual(Indicators.rsi(Array(repeating: 5, count: 30)).last!, 50)
    }
    func testMACDAlignment() {
        let m = Indicators.macd((1...60).map(Double.init))
        XCTAssertNil(m.dif[24])
        XCTAssertNotNil(m.dif[25])
        XCTAssertNil(m.signal[32])
        XCTAssertNotNil(m.signal[33])
        XCTAssertEqual(m.dif[59]!, 7, accuracy: 1e-6)
        XCTAssertEqual(m.histogram[59]!, 0, accuracy: 1e-6)
    }
    func testKDFirstValue() {
        let candles = (0..<9).map { Candle(date: Date(timeIntervalSince1970: Double($0) * 86400), open: 10, high: 20, low: 10, close: 20, volume: 1) }
        let kd = Indicators.kd(candles)
        XCTAssertEqual(kd.k[8]!, 200.0 / 3, accuracy: 1e-9)
        XCTAssertEqual(kd.d[8]!, 50 * 2 / 3 + 200.0 / 9, accuracy: 1e-9)
    }
    func testDrawdownAndReturn() {
        XCTAssertEqual(Indicators.maxDrawdown([100, 120, 60, 90]), 50)
        XCTAssertEqual(Indicators.returnPercent([100, 110], days: 1)!, 10, accuracy: 1e-9)
        XCTAssertNil(Indicators.returnPercent([100], days: 1))
    }
}
