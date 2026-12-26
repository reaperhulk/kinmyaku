/// Gold leaf for coins, from the assay office. It gives coins a use once every tool is bought, and spares her the last search for gold.
extension Progress {
    public static let leafPrice = 750

    /// Gold that the houses which are still broken will take, beyond what she has.
    public var goldMissing: Int {
        max(0, Repair.allCases.reduce(0) { $0 + (repairs.contains($1) ? 0 : $1.gold) } - gold)
    }

    /// Nobody sells her more than the village can use.
    public var isLeafForSale: Bool { repairs.contains(.assayOffice) && goldMissing > 0 }

    @discardableResult
    public mutating func buyLeaf() -> Bool {
        guard isLeafForSale, coins >= Self.leafPrice else { return false }
        coins -= Self.leafPrice
        gold += 1
        return true
    }
}

extension Game {
    @discardableResult
    public mutating func buyLeaf() -> Bool { isAtSurface && progress.buyLeaf() }
}
