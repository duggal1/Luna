import Foundation

/// Consumes operating-system repeats only. No timers, no speculative tasks,
/// and no transfer of a destructive hold to a different window.
struct LunaHeldTabKeys {
    enum Action: String, CaseIterable {
        case new = "file.newTab"
        case close = "file.closeTab"
        case reopen = "file.reopen"
    }

    private var owner: ObjectIdentifier?
    private var keyCode: UInt16?
    private var action: Action?
    private var last: TimeInterval = 0
    static let minimumInterval: TimeInterval = 0.12

    mutating func reset() {
        owner = nil
        keyCode = nil
        action = nil
        last = 0
    }

    mutating func release(keyCode: UInt16) {
        if self.keyCode == keyCode { reset() }
    }

    mutating func accept(action: Action, owner: ObjectIdentifier, keyCode: UInt16,
                         repeated: Bool, now: TimeInterval) -> Bool {
        if !repeated {
            self.owner = owner
            self.keyCode = keyCode
            self.action = action
            last = now
            return true
        }
        guard self.owner == owner, self.keyCode == keyCode, self.action == action,
              now >= last, now - last >= Self.minimumInterval else { return false }
        last = now
        return true
    }
}
