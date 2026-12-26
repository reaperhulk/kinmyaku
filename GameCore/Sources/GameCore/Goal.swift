/// What to save up for next, so that there is always something in sight to dig for.
public enum Goal: Equatable, Sendable {
    /// Coins for the next level of a tool.
    case tool(Tool, price: Int)
    /// Gold for a house.
    case mend(Repair, gold: Int)
}

extension Game {
    /// The nearest goal of each kind: the cheapest tool that can be made now, and what the village needs most.
    public var goals: [Goal] {
        let tools = Tool.allCases.compactMap { tool in progress.canMake(tool) ? progress.price(tool).map { (tool, $0) } : nil }
        // The pickaxe opens the way down, so it comes first when nothing costs much less.
        let tool = tools.min { ($0.0 == .pickaxe ? $0.1 / 2 : $0.1) < ($1.0 == .pickaxe ? $1.1 / 2 : $1.1) }
        let houses = Repair.allCases.filter(progress.isAvailable)
        let house = houses.contains(.lift) && progress.repairs.contains(.lanterns) ? .lift : houses.min { $0.gold < $1.gold }
        return (tool.map { [.tool($0.0, price: $0.1)] } ?? []) + (house.map { [.mend($0, gold: $0.gold)] } ?? [])
    }
}
