import AppKit
import Darwin
import Foundation

/// The worker protocol is private to two copies of this executable. It is
/// not the public MCP protocol, a listening socket, or a second consent path.
private enum WorkerWire {
    static let version = 2
    static let limit = 64 << 20

    static func encode(_ value: [String: Any]) throws -> Data {
        var data = try JSONSerialization.data(withJSONObject: value)
        guard data.count < limit else {
            throw AgentRefusal(code: "worker_payload", message: "Worker message exceeds its size limit")
        }
        data.append(10)
        return data
    }

    static func decode(_ data: Data) throws -> [String: Any] {
        guard let result = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AgentRefusal(code: "worker_protocol", message: "Invalid worker message")
        }
        return result
    }
}

/// One worker per admitted connection, no restart or fallback after an
/// ambiguous failure. A child cannot obtain a human page or grant through
/// this transport: it receives only background commands.
@MainActor
final class AgentWorkerTransport {
    private let process = Process()
    private let incoming = Pipe()
    private let outgoing = Pipe()
    private let writer = DispatchQueue(label: "luna.agent.worker.write")
    private var buffer = Data()
    private var pending: (([String: Any]) -> Void)?
    private var waiting: Data?
    private var ready = false
    private var greeted = false
    private let profile: UUID?
    private var closed = false
    private(set) var pageCount = 0

    var pid: Int32 { process.processIdentifier }

    init(profile: UUID? = nil) throws {
        self.profile = profile
        guard let executable = Bundle.main.executableURL else {
            throw AgentRefusal(code: "worker_unavailable", message: "Luna's executable is unavailable")
        }
        process.executableURL = executable
        process.arguments = ["--luna-agent-worker"]
        // The child needs its local OS environment, not the coding agent's
        // tokens, project variables, or the browser's test switches.
        let keys = Set(["HOME", "PATH", "TMPDIR", "LANG", "LC_ALL", "LC_CTYPE", "USER", "LOGNAME"])
        process.environment = ProcessInfo.processInfo.environment.filter { keys.contains($0.key) }
        process.standardInput = outgoing
        process.standardOutput = incoming
        process.standardError = FileHandle.standardError
        let write = outgoing.fileHandleForWriting
        guard fcntl(write.fileDescriptor, F_SETNOSIGPIPE, 1) != -1 else {
            throw AgentRefusal(code: "worker_unavailable", message: "Cannot configure the worker pipe")
        }
        do { try process.run() } catch {
            throw AgentRefusal(code: "worker_unavailable", message: "Could not start the background browser")
        }
        incoming.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil }
            DispatchQueue.main.async { [weak self] in self?.receive(data) }
        }
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async { [weak self] in self?.failed("Background browser exited") }
        }
    }

    func call(_ request: [String: Any], reply: @escaping ([String: Any]) -> Void) {
        guard !closed, process.isRunning else {
            reply(AgentRefusal(code: "worker_unavailable", message: "Background browser is no longer running",
                               hint: "Reconnect to start a new isolated workspace; do not replay an uncertain write.").said)
            return
        }
        guard pending == nil else {
            reply(AgentRefusal(code: "worker_busy", message: "A background command is already running").said)
            return
        }
        do {
            let data = try WorkerWire.encode(request)
            pending = reply
            if ready { send(data) } else { waiting = data }
        } catch {
            reply(AgentRefusal(code: "worker_payload", message: "Cannot encode background command").said)
        }
    }

    private func send(_ data: Data) {
        let handle = outgoing.fileHandleForWriting
        writer.async { [weak self] in
            do { try handle.write(contentsOf: data) }
            catch { DispatchQueue.main.async { [weak self] in self?.failed("Background command transport failed") } }
        }
    }

    private func receive(_ data: Data) {
        guard !closed else { return }
        guard !data.isEmpty, buffer.count + data.count <= WorkerWire.limit else {
            failed(data.isEmpty ? "Background browser disconnected" : "Background response exceeds size limit")
            return
        }
        buffer.append(data)
        while let newline = buffer.firstIndex(of: 10) {
            let line = Data(buffer[..<newline])
            buffer.removeSubrange(...newline)
            do {
                let message = try WorkerWire.decode(line)
                if !greeted {
                    guard message["ready"] as? Int == WorkerWire.version,
                          message["pid"] as? Int == Int(pid) else {
                        failed("Background browser handshake failed"); return
                    }
                    greeted = true
                    let selection: Any = profile.map { $0.uuidString as Any } ?? NSNull()
                    send(try WorkerWire.encode(["profile": selection]))
                    continue
                }
                if !ready {
                    guard message["configured"] as? Bool == true else {
                        let reply = pending
                        let error = message["error"] as? [String: Any] ??
                            ["code": "worker_unavailable", "message": "Background profile setup failed"]
                        stop()
                        reply?(["error": error])
                        return
                    }
                    ready = true
                    if let waiting { self.waiting = nil; send(waiting) }
                    continue
                }
                guard let result = message["result"] as? [String: Any],
                      let count = message["pages"] as? Int, count >= 0, count <= AgentWorkspace.pageLimit,
                      let reply = pending else {
                    failed("Unexpected background response"); return
                }
                pending = nil
                pageCount = count
                reply(result)
            } catch {
                failed("Invalid background response"); return
            }
        }
    }

    private func failed(_ message: String) {
        guard !closed else { return }
        let reply = pending
        stop()
        reply?(AgentRefusal(code: "worker_effect_unknown", message: message,
                            hint: "Reconnect; observe the site before repeating any operation.").said)
    }

    func stop() {
        guard !closed else { return }
        closed = true
        pending = nil
        waiting = nil
        pageCount = 0
        incoming.fileHandleForReading.readabilityHandler = nil
        process.terminationHandler = nil
        // EOF also makes an orphan worker exit if the parent disappears.
        let write = outgoing.fileHandleForWriting
        writer.async { try? write.close() }
        try? incoming.fileHandleForReading.close()
        if process.isRunning {
            let child = process
            // Give WebKit a chance to close its persistent data store after EOF.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                if child.isRunning { child.terminate() }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                if child.isRunning { Darwin.kill(child.processIdentifier, SIGKILL) }
            }
        }
    }
}

/// Invoked before the SwiftUI application and its personal stores exist.
/// There is no user browser, trusted-agent registry or public listener here.
@MainActor
enum AgentWorkerMain {
    static func run() -> Never {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let server = AgentWorkerServer()
        server.start()
        app.run()
        server.finish()
        Darwin.exit(0)
    }
}

@MainActor
private final class AgentWorkerServer {
    private var buffer = Data()
    private var working = false
    private var closed = false
    private var configured = false
    private var lease: AgentProfileLease?
    private let input = FileHandle.standardInput
    private let output = FileHandle.standardOutput
    private let writer = DispatchQueue(label: "luna.agent.worker.reply")

    func start() {
        guard fcntl(output.fileDescriptor, F_SETNOSIGPIPE, 1) != -1 else { finish() }
        send(["ready": WorkerWire.version, "pid": Int(getpid())])
        input.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil }
            DispatchQueue.main.async { [weak self] in self?.receive(data) }
        }
    }

    private func receive(_ data: Data) {
        guard !closed else { return }
        guard !data.isEmpty, buffer.count + data.count <= WorkerWire.limit else { finish() }
        buffer.append(data)
        while let newline = buffer.firstIndex(of: 10) {
            let line = Data(buffer[..<newline])
            buffer.removeSubrange(...newline)
            guard !working else { finish() }
            do {
                let request = try WorkerWire.decode(line)
                if !configured {
                    guard request.keys.count == 1, let value = request["profile"] else { finish() }
                    let id: UUID?
                    if value is NSNull { id = nil }
                    else if let raw = value as? String, let parsed = UUID(uuidString: raw) { id = parsed }
                    else { finish() }
                    do {
                        if let id { lease = try AgentProfileLease(id: id) }
                        AgentControl.shared.beginWorker(profile: id)
                        configured = true
                        send(["configured": true])
                    } catch let error as AgentRefusal {
                        send(error.said)
                        // Parent closes the pipe when it receives the refusal.
                    }
                    continue
                }
                working = true
                AgentControl.shared.workerCommand(request) { [weak self] result, pages in
                    guard let self, !self.closed else { return }
                    self.working = false
                    self.send(["result": result, "pages": pages])
                }
            } catch { finish() }
        }
    }

    private func send(_ message: [String: Any]) {
        guard let data = try? WorkerWire.encode(message) else { finish() }
        let output = self.output
        writer.async { [weak self] in
            do { try output.write(contentsOf: data) }
            catch { DispatchQueue.main.async { [weak self] in self?.finish() } }
        }
    }

    func finish() -> Never {
        closed = true
        input.readabilityHandler = nil
        AgentControl.shared.finishWorker()
        Store.cleanupAgentWorker()
        Darwin.exit(0)
    }
}
