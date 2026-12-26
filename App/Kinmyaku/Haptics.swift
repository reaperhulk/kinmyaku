import GameCore
import UIKit

/// Small knocks in the hand for what the pickaxe and the feet do. Phones without a motor ignore them.
@MainActor
struct Haptics {
    private let soft = UIImpactFeedbackGenerator(style: .soft), light = UIImpactFeedbackGenerator(style: .light)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid), heavy = UIImpactFeedbackGenerator(style: .heavy)

    /// Wakes them up before the first dig, which would otherwise wait for that.
    func prepare() { for one in [soft, light, rigid, heavy] { one.prepare() } }

    func feel(_ event: Event) {
        switch event {
        case .hit: light.impactOccurred(intensity: 0.5)
        case .broke, .smashed: light.impactOccurred(intensity: 0.9)
        case .swung: light.impactOccurred(intensity: 0.35)
        case .struck: rigid.impactOccurred(intensity: 0.9)
        case .tooHard: rigid.impactOccurred(intensity: 0.7)
        case .landed(let speed) where speed > 8: soft.impactOccurred(intensity: min(speed / 20, 1))
        case .boulderLanded: soft.impactOccurred()
        case .grappled: rigid.impactOccurred(intensity: 0.8)
        case .launched: rigid.impactOccurred(intensity: 0.8)
        case .stomped: heavy.impactOccurred(intensity: 0.8)
        case .healed, .rose: soft.impactOccurred()
        case .lit, .bloomed, .obeyed: soft.impactOccurred(intensity: 0.7)
        case .turned, .rang(_, _, isHers: true): rigid.impactOccurred(intensity: 0.6)
        case .hurt, .sealBroken, .gateOpened, .springReturned, .exploded: heavy.impactOccurred()
        default: break
        }
    }
}
