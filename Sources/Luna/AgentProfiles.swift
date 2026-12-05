import Foundation
import Darwin

/// A saved profile is deliberately opt-in at every native consent prompt.
/// The client's claimed name selects a slot only after a real human click;
/// it never grants permission, and no public command accepts a store UUID.
@MainActor
enum AgentProfiles {
    static func slot(_ client: String) -> String? {
        switch client.lowercased() {
        case "claude code", "claude-code": return "claude-code"
        case "codex", "codex-mcp-client": return "codex"
        case "opencode": return "opencode"
        default: return nil
        }
    }

    static func vault(_ client: String) -> KeychainVault? {
        guard let slot = slot(client) else { return nil }
        let account = Store.world.map { "\($0):\(slot)" } ?? slot
        return KeychainVault(service: "com.officecommun.search.agent-profiles", account: account)
    }

    static func resolve(_ vault: AgentVault) throws -> UUID {
        guard vault.usable else {
            throw AgentRefusal(code: "profile_unavailable", message: "Secure profile storage is unavailable")
        }
        if let data = vault.read() {
            guard let text = String(data: data, encoding: .utf8), let id = UUID(uuidString: text) else {
                throw AgentRefusal(code: "profile_invalid", message: "Saved profile record is invalid; it was not replaced")
            }
            return id
        }
        let id = UUID()
        guard vault.write(Data(id.uuidString.utf8)) else {
            throw AgentRefusal(code: "profile_unavailable", message: "Could not save the private profile identifier")
        }
        return id
    }
}

/// The worker holds a kernel lock until exit, including crash exit. Do not
/// unlink the lock file: replacing its inode could permit a second writer.
final class AgentProfileLease {
    private let fd: Int32

    init(id: UUID) throws {
        let path = FileManager.default.temporaryDirectory
            .appendingPathComponent("luna-profile-" + id.uuidString + ".lock").path
        let file = Darwin.open(path, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, mode_t(0o600))
        guard file >= 0 else { throw AgentRefusal(code: "profile_unavailable", message: "Cannot open profile lease") }
        var info = stat()
        guard fstat(file, &info) == 0, info.st_uid == getuid(), (info.st_mode & S_IFMT) == S_IFREG,
              (info.st_mode & 0o077) == 0 else {
            Darwin.close(file)
            throw AgentRefusal(code: "profile_unavailable", message: "Profile lease is not private")
        }
        guard flock(file, LOCK_EX | LOCK_NB) == 0 else {
            Darwin.close(file)
            throw AgentRefusal(code: "profile_busy", message: "The saved profile is already in use", hint: "Close the earlier agent session first.")
        }
        fd = file
    }

    deinit { Darwin.close(fd) }
}
