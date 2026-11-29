"""Command-line transports for the same tools served over MCP."""
import argparse
import json
import os
from pathlib import Path
import sys

from . import bridge


def emit(value):
    print(json.dumps(value, ensure_ascii=False, separators=(",", ":")), flush=True)


def invoke(name, arguments):
    reply = bridge.call(name, arguments)
    content = reply["content"]
    if len(content) == 1 and content[0]["type"] == "text":
        return json.loads(content[0]["text"]), bool(reply.get("isError"))
    return content, bool(reply.get("isError"))


def stream():
    failed = False
    for line in sys.stdin:
        identifier = None
        try:
            message = json.loads(line)
            if not isinstance(message, dict):
                raise ValueError("Expected an object")
            identifier = message.get("id")
            tool = message.get("tool")
            arguments = message.get("arguments", {})
            if not isinstance(tool, str) or not isinstance(arguments, dict):
                raise ValueError("Expected a tool name and object arguments")
            result, error = invoke(tool, arguments)
        except ValueError as exc:
            result, error = {"error": {"code": "bad_request", "message": str(exc)}}, True
        emit({"id": identifier, "ok": not error, "result": result})
        failed |= error
    return int(failed)


def main():
    parser = argparse.ArgumentParser(prog="luna")
    parser.add_argument("--world", help="Named Search test world (must already be running)")
    sub = parser.add_subparsers(dest="command", required=True)
    for name in ("mcp", "jsonl", "tools", "doctor"):
        sub.add_parser(name)
    sub.add_parser("config").add_argument("client", choices=["claude", "codex", "opencode"])
    sub.add_parser("run").add_argument("--file", type=Path, required=True)
    setup_parser = sub.add_parser("setup")
    setup_parser.add_argument("--client", choices=["claude", "codex", "opencode"], required=True)
    setup_parser.add_argument("--dry-run", action="store_true", help="Inspect the proposed registration without writing it")
    args = parser.parse_args()
    world = args.world or os.environ.get("SEARCH_PROBE")
    command = [str(Path(sys.argv[0]).resolve())]
    if world:
        command.extend(["--world", world])
    command.append("mcp")
    if args.command == "setup":
        from .setup import setup
        from subprocess import TimeoutExpired
        if world:
            emit({"error": {"code": "bad_input", "message": "Setup registers the live browser; omit --world"}})
            return 2
        try:
            emit(setup(args.client, command[0], args.dry_run))
        except (OSError, ValueError, TimeoutExpired) as exc:
            emit({"error": {"code": "setup_failed", "message": str(exc)}})
            return 2
        return 0
    if args.command == "mcp":
        bridge.main()
    elif args.command == "config":
        if args.client == "opencode":
            emit({"mcp": {"luna": {"type": "local", "command": command, "enabled": True}}})
        elif args.client == "claude":
            emit({"mcpServers": {"luna": {"command": command[0], "args": command[1:]}}})
        else:
            print("[mcp_servers.luna]\ncommand = " + json.dumps(command[0], ensure_ascii=False) +
                  "\nargs = " + json.dumps(command[1:], ensure_ascii=False))
    elif args.command == "tools":
        emit(bridge.catalog())
    elif args.command == "doctor":
        ready = bridge.yours(bridge.SOCKET)
        emit({"socket": bridge.SOCKET, "ownedSocketPresent": ready, "protocolVersions": bridge.VERSIONS,
              "toolCount": len(bridge.TOOLS), "consent": "checked at first tool call",
              "next": "Call list_tabs" if ready else "Open the matching browser world and enable coding agents"})
        return int(not ready)
    else:
        bridge.search.client = "Luna CLI"
        try:
            if args.command == "jsonl":
                return stream()
            workflow = json.loads(args.file.read_text(encoding="utf-8"))
            if not isinstance(workflow, dict):
                raise ValueError("Expected a workflow object containing steps")
            result, error = invoke("run", workflow)
            emit(result)
            if error and result.get("error", {}).get("code") == "waiting_for_person":
                return 3
            return int(error)
        except (OSError, ValueError) as exc:
            emit({"error": {"code": "bad_input", "message": str(exc)}})
            return 2
        finally:
            bridge.search.drop()
    return 0
