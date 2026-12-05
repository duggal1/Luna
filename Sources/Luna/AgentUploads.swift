import Foundation

/// A single-use permit for an explicitly supplied file, scoped to an owned
/// tab. The page never names a local path. Ordinary file dialogs remain denied.
@MainActor
final class AgentUploads {
    static let maxBytes = 512 * 1024
    static let maxFiles = 16
    private let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("luna-upload-" + UUID().uuidString, isDirectory: true)
    private var permit: (tab: Tab.ID, file: URL)?
    private var count = 0
    private(set) var wasConsumed = false

    func stage(_ request: [String: Any], tab: Tab.ID) throws -> (name: String, bytes: Int) {
        guard permit == nil else { throw AgentRefusal(code: "upload_busy", message: "An upload selection is pending") }
        guard count < Self.maxFiles else { throw AgentRefusal(code: "upload_limit", message: "Session upload limit reached") }
        guard let name = request["name"] as? String, !name.isEmpty, name.count <= 96,
              name == AgentDownloads.safeName(name),
              let encoded = request["data"] as? String, encoded.utf8.count <= ((Self.maxBytes + 2) / 3) * 4,
              let data = Data(base64Encoded: encoded), data.count <= Self.maxBytes else {
            throw AgentRefusal(code: "bad_request", message: "Upload requires a safe filename and at most 512 KiB of base64 file bytes")
        }
        wasConsumed = false
        do {
            if count == 0 {
                try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false,
                    attributes: [.posixPermissions: 0o700])
            }
            let directory = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                attributes: [.posixPermissions: 0o700])
            let file = directory.appendingPathComponent(name)
            try data.write(to: file, options: .withoutOverwriting)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            count += 1
            permit = (tab, file)
            return (name, data.count)
        } catch {
            throw AgentRefusal(code: "storage_unavailable", message: "Cannot stage upload file")
        }
    }

    func take(for tab: Tab.ID) -> URL? {
        guard let current = permit, current.tab == tab else { return nil }
        permit = nil
        wasConsumed = true
        return current.file
    }

    func revoke() { permit = nil }

    func stop() {
        revoke()
        try? FileManager.default.removeItem(at: root)
    }
}
