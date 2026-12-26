import Dispatch
import Synchronization

/// Saves while play goes on, beside the game instead of in its way. Only the newest game counts:
/// one that still waits when the next comes is never written.
public final class SaveKeeper: Sendable {
    private struct State {
        var waiting: Game?
        /// This run of the game has written the newest save.
        var hasWritten = false
        var error: (any Error)?
    }

    private let store: SaveStore
    private let state = Mutex(State())
    private let queue = DispatchQueue(label: "saves", qos: .utility)

    public init(_ store: SaveStore) { self.store = store }

    /// Takes no time on the caller's side.
    public func keep(_ game: Game) {
        let isAsked = state.withLock { state in
            defer { state.waiting = game }
            return state.waiting != nil
        }
        if !isAsked { queue.async { self.write() } }
    }

    /// Returns once everything is on the disk.
    public func finish() { queue.sync {} }

    /// What went wrong with the last save, or nil when it is on the disk.
    public var error: (any Error)? { state.withLock { $0.error } }

    private func write() {
        let (game, isOurs) = state.withLock { state in
            defer { state.waiting = nil }
            return (state.waiting, state.hasWritten)
        }
        guard let game else { return }
        let result = Result { try store.save(game, trusting: isOurs) }
        state.withLock { state in
            switch result {
            case .success: (state.hasWritten, state.error) = (true, nil)
            // Somebody may have been at the files, so the next one looks at them first.
            case .failure(let error): (state.hasWritten, state.error) = (false, error)
            }
        }
    }
}
