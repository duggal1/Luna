import Foundation
import WebKit
import CryptoKit

/// Artifacts live only in this worker's private directory, never the human
/// Downloads folder. IDs are capabilities within the admitted worker.
@MainActor
final class AgentDownloads: NSObject, WKDownloadDelegate {
    static let maxBytes = 16 * 1024 * 1024
    static let maxCount = 8
    static let chunkBytes = 256 * 1024
    static let timeout: TimeInterval = 120

    private final class Item {
        let id = UUID().uuidString.lowercased()
        let download: WKDownload
        let started = ProcessInfo.processInfo.systemUptime
        var name = "download"
        var file: URL?
        var state = "pending"
        var bytes = 0
        var digest: String?
        var reason: String?
        init(_ download: WKDownload) { self.download = download }
    }

    private let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("luna-download-" + UUID().uuidString, isDirectory: true)
    private var items: [Item] = []
    private var ended = false

    func begin(_ download: WKDownload) {
        guard !ended, items.count < Self.maxCount else { download.cancel { _ in }; return }
        let item = Item(download)
        items.append(item)
        download.delegate = self
        monitor(item)
    }

    private func item(_ download: WKDownload) -> Item? {
        items.first { $0.download === download }
    }

    private func fail(_ item: Item, _ reason: String) {
        guard item.state == "pending" else { return }
        item.state = "failed"
        item.reason = reason
        if let file = item.file { try? FileManager.default.removeItem(at: file) }
    }

    private func monitor(_ item: Item) {
        guard !ended, item.state == "pending" else { return }
        let progress = item.download.progress
        let size = item.file.flatMap { try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize } ?? 0
        if progress.completedUnitCount > Int64(Self.maxBytes) ||
            progress.totalUnitCount > Int64(Self.maxBytes) || size > Self.maxBytes ||
            ProcessInfo.processInfo.systemUptime - item.started >= Self.timeout {
            fail(item, "download_limit")
            item.download.cancel { _ in }
            return
        }
        item.bytes = max(size, Int(min(Int64(Self.maxBytes), max(0, progress.completedUnitCount))))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self, weak item] in
            guard let self, let item else { return }
            self.monitor(item)
        }
    }

    static func safeName(_ name: String) -> String {
        let leaf = (name as NSString).lastPathComponent
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " ._-"))
        let clean = String(leaf.unicodeScalars.map { allowed.contains($0) ? Character(String($0)) : "_" })
            .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return clean.isEmpty ? "download" : String(clean.prefix(96))
    }

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        guard !ended, let item = item(download), item.state == "pending" else { completionHandler(nil); return }
        guard response.expectedContentLength <= Int64(Self.maxBytes) else {
            fail(item, "download_limit"); completionHandler(nil); return
        }
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false,
                attributes: [.posixPermissions: 0o700])
        } catch {
            // The directory may already exist for another item in this session.
            guard (try? root.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])).map({
                $0.isDirectory == true && $0.isSymbolicLink != true
            }) == true else { fail(item, "storage_unavailable"); completionHandler(nil); return }
        }
        item.name = Self.safeName(suggestedFilename)
        let file = root.appendingPathComponent(item.id)
        item.file = file
        completionHandler(file)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard !ended, let item = item(download), item.state == "pending", let file = item.file else { return }
        do {
            let values = try file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
            guard values.isRegularFile == true, values.isSymbolicLink != true,
                  let bytes = values.fileSize, bytes >= 0, bytes <= Self.maxBytes else {
                fail(item, "download_limit"); return
            }
            let data = try Data(contentsOf: file, options: .mappedIfSafe)
            guard data.count == bytes else { fail(item, "download_changed"); return }
            item.digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            item.bytes = bytes
            item.state = "complete"
        } catch { fail(item, "storage_unavailable") }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        if let item = item(download) { fail(item, "download_failed") }
    }

    private func record(_ item: Item) -> [String: Any] {
        var row: [String: Any] = ["id": item.id, "name": item.name, "state": item.state, "bytes": item.bytes]
        if let digest = item.digest { row["sha256"] = digest }
        if let reason = item.reason { row["reason"] = reason }
        return row
    }

    func list() -> [[String: Any]] { items.map(record) }

    func read(_ request: [String: Any]) throws -> [String: Any] {
        guard let id = request["download"] as? String,
              let item = items.first(where: { $0.id == id }) else {
            throw AgentRefusal(code: "unknown_download", message: "Download is not in this session")
        }
        guard item.state == "complete", let file = item.file else {
            throw AgentRefusal(code: "download_incomplete", message: "Download has not completed")
        }
        guard let offset = request["offset"] as? Int, offset >= 0, offset <= item.bytes,
              let count = request["count"] as? Int, count > 0, count <= Self.chunkBytes else {
            throw AgentRefusal(code: "bad_request", message: "Invalid artifact range")
        }
        do {
            let handle = try FileHandle(forReadingFrom: file)
            defer { try? handle.close() }
            try handle.seek(toOffset: UInt64(offset))
            let length = min(count, item.bytes - offset)
            let data = length == 0 ? Data() : try handle.read(upToCount: length) ?? Data()
            guard data.count == length else { throw AgentRefusal(code: "download_changed", message: "Artifact length changed") }
            return ["download": id, "offset": offset, "data": data.base64EncodedString()]
        } catch let error as AgentRefusal { throw error }
        catch { throw AgentRefusal(code: "storage_unavailable", message: "Cannot read artifact") }
    }

    func stop() {
        ended = true
        for item in items where item.state == "pending" {
            fail(item, "stopped")
            item.download.cancel { _ in }
        }
        items.removeAll()
        try? FileManager.default.removeItem(at: root)
    }
}
