"""Install a local Luna MCP entry and its single canonical agent skill."""
from __future__ import annotations

import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def write_new_or_replace(path, data):
    """Atomic replacement; preserve mode for existing regular files."""
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.is_symlink() or (path.exists() and not path.is_file()):
        raise ValueError(f"Refusing to replace non-regular file: {path}")
    mode = path.stat().st_mode & 0o777 if path.exists() else 0o600
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as handle:
        temporary = Path(handle.name)
        try:
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
            os.chmod(temporary, mode)
        except BaseException:
            temporary.unlink(missing_ok=True)
            raise
    try:
        os.replace(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)


def command_result(argv):
    return subprocess.run(argv, capture_output=True, text=True, timeout=30, check=False)


def locations(client):
    home = Path.home()
    xdg = Path(os.environ.get("XDG_CONFIG_HOME", str(home / ".config")))
    if client == "claude":
        return None, Path(os.environ.get("CLAUDE_CONFIG_DIR", str(home / ".claude"))) / "skills/luna-browser/SKILL.md"
    if client == "codex":
        return None, home / ".agents/skills/luna-browser/SKILL.md"
    opencode = xdg / "opencode"
    return Path(os.environ.get("OPENCODE_CONFIG", str(opencode / "opencode.json"))).expanduser(), opencode / "skills/luna-browser/SKILL.md"


def opencode_plan(path, command):
    if path.is_symlink():
        raise ValueError(f"Refusing to edit symlink: {path}")
    # Do not silently strip comments from JSONC or choose a different file.
    if path.suffix == ".jsonc" or (not path.exists() and path.with_suffix(".jsonc").exists()):
        raise ValueError("JSONC config requires manual merge; use luna config opencode")
    original = path.read_bytes() if path.exists() else b"{}"
    if len(original) > 1 << 20:
        raise ValueError("OpenCode configuration exceeds size limit")
    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError("Duplicate configuration key: " + key)
            result[key] = value
        return result
    config = json.loads(original, object_pairs_hook=unique)
    if not isinstance(config, dict):
        raise ValueError("OpenCode configuration must be an object")
    mcp = config.setdefault("mcp", {})
    if not isinstance(mcp, dict):
        raise ValueError("OpenCode mcp configuration must be an object")
    desired = {"type": "local", "command": command, "enabled": True}
    if "luna" in mcp and mcp["luna"] != desired:
        raise ValueError("A different Luna MCP entry already exists; remove it explicitly before setup")
    if mcp.get("luna") == desired:
        return None
    mcp["luna"] = desired
    return (json.dumps(config, ensure_ascii=False, indent=2) + "\n").encode()


def verify_protocol(executable):
    """Test the actual stdio MCP endpoint, without asking for browser access."""
    requests = [
        {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
            "protocolVersion": "2025-11-25", "capabilities": {}, "clientInfo": {"name": "Luna setup", "version": "1"}}},
        {"jsonrpc": "2.0", "method": "notifications/initialized"},
        {"jsonrpc": "2.0", "id": 2, "method": "tools/list"},
        {"jsonrpc": "2.0", "id": 3, "method": "ping"},
    ]
    try:
        result = subprocess.run([executable, "mcp"], input="".join(json.dumps(x) + "\n" for x in requests),
                                capture_output=True, text=True, timeout=10, check=False)
        if result.returncode != 0:
            raise ValueError("MCP launcher exited unsuccessfully")
        lines = [json.loads(line) for line in result.stdout.splitlines() if line.strip()]
        if len(lines) != 3 or [x.get("id") for x in lines] != [1, 2, 3]:
            raise ValueError("MCP response framing or request IDs are invalid")
        if any(x.get("jsonrpc") != "2.0" or "error" in x for x in lines):
            raise ValueError("MCP returned an invalid or failed response")
        if lines[0]["result"]["protocolVersion"] != "2025-11-25":
            raise ValueError("MCP protocol negotiation failed")
        tools = lines[1]["result"]["tools"]
        names = [tool["name"] for tool in tools]
        if len(names) != len(set(names)) or not {"open_tab", "read_page", "click", "type", "run", "disconnect"} <= set(names):
            raise ValueError("MCP tool catalog is incomplete or ambiguous")
        if not all(isinstance(tool.get("inputSchema"), dict) for tool in tools) or lines[2]["result"] != {}:
            raise ValueError("MCP discovery or ping is invalid")
        return len(names)
    except (OSError, subprocess.TimeoutExpired, ValueError, KeyError, TypeError, AttributeError) as error:
        raise ValueError(f"Luna MCP self-test failed: {error}") from None


def setup(client, executable, dry_run=False):
    command = [str(Path(executable).resolve()), "mcp"]
    if not Path(command[0]).is_file() or not os.access(command[0], os.X_OK):
        raise ValueError("Luna launcher is missing or not executable")
    binary = shutil.which(client)
    if not binary:
        raise ValueError(f"{client} is not on PATH")
    config, skill = locations(client)
    source = Path(__file__).resolve().parent.parent / "skill/luna-browser/SKILL.md"
    skill_data = source.read_bytes()
    if skill.is_symlink() or (skill.exists() and skill.read_bytes() != skill_data):
        raise ValueError(f"A different skill exists at {skill}; remove it explicitly before setup")
    skill_needed = not skill.exists()
    # Fail before writing client configuration if the launcher cannot speak MCP.
    tool_count = None if dry_run else verify_protocol(command[0])
    if client == "opencode":
        changed = opencode_plan(config, command)
        plan = {"client": client, "command": command, "config": str(config), "skill": str(skill),
                "registration": "create" if changed else "unchanged", "skillChange": skill_needed}
        if not dry_run and changed:
            write_new_or_replace(config, changed)
    else:
        # The clients own their own configuration format. Do not rewrite it.
        get = [binary, "mcp", "get", "luna"]
        add = [binary, "mcp", "add"]
        if client == "claude":
            add += ["--scope", "user"]
        add += ["luna", "--", *command]
        found = command_result(get)
        if found.returncode == 0:
            # Do not replace a potentially unrelated registration. Exact
            # path and a standalone mcp argument must be present.
            import re
            if command[0] not in found.stdout or not re.search(r"(?m)^\s*Args:\s*mcp\s*$", found.stdout, re.I):
                raise ValueError("Existing Luna entry could not be verified; inspect it with the client MCP command")
        plan = {"client": client, "command": command, "skill": str(skill),
                "registration": "unchanged" if found.returncode == 0 else "create", "skillChange": skill_needed}
        if not dry_run and found.returncode != 0:
            result = command_result(add)
            if result.returncode != 0:
                raise ValueError(f"{client} rejected registration (exit {result.returncode}); inspect its MCP configuration")
            if command_result(get).returncode != 0:
                raise ValueError(f"{client} did not report the newly added registration")
    if not dry_run:
        if skill_needed:
            write_new_or_replace(skill, skill_data)
        plan["toolDiscovery"] = "stdio_mcp_verified"
        plan["toolCount"] = tool_count
        plan["browserAccess"] = "requires_native_consent"
    plan["dryRun"] = dry_run
    return plan
