import Foundation

public struct Valuation: Codable, Hashable, Sendable {
    public var peRatio, pbRatio, dividendYield: Double?
    public var asOf: Date?
    public var source: String
    public init(peRatio: Double?, pbRatio: Double?, dividendYield: Double?, asOf: Date?, source: String) {
        self.peRatio = peRatio; self.pbRatio = pbRatio; self.dividendYield = dividendYield
        self.asOf = asOf; self.source = source
    }
}

public struct FinancialPeriod: Codable, Hashable, Sendable, Identifiable {
    /// 期末日 yyyy-MM-dd
    public var period: String
    public var revenue, grossProfit, operatingIncome, netIncome, eps: Double?
    public var totalAssets, totalLiabilities, equity: Double?
    public var operatingCashFlow, investingCashFlow, financingCashFlow: Double?
    /// 現金流量表通常為年初至今累計數。
    public var cashFlowIsCumulative: Bool
    public var id: String { period }

    public init(period: String, revenue: Double? = nil, grossProfit: Double? = nil, operatingIncome: Double? = nil,
                netIncome: Double? = nil, eps: Double? = nil, totalAssets: Double? = nil, totalLiabilities: Double? = nil,
                equity: Double? = nil, operatingCashFlow: Double? = nil, investingCashFlow: Double? = nil,
                financingCashFlow: Double? = nil, cashFlowIsCumulative: Bool = false) {
        self.period = period; self.revenue = revenue; self.grossProfit = grossProfit
        self.operatingIncome = operatingIncome; self.netIncome = netIncome; self.eps = eps
        self.totalAssets = totalAssets; self.totalLiabilities = totalLiabilities; self.equity = equity
        self.operatingCashFlow = operatingCashFlow; self.investingCashFlow = investingCashFlow
        self.financingCashFlow = financingCashFlow; self.cashFlowIsCumulative = cashFlowIsCumulative
    }

    private func percent(_ a: Double?, _ b: Double?) -> Double? {
        guard let a, let b, b != 0 else { return nil }
        return a / b * 100
    }
    public var grossMargin: Double? { percent(grossProfit, revenue) }
    public var operatingMargin: Double? { percent(operatingIncome, revenue) }
    public var debtRatio: Double? { percent(totalLiabilities, totalAssets) }
    /// 單季 ROE（未年化），以期末權益計算。
    public var quarterlyROE: Double? { percent(netIncome, equity) }
}
