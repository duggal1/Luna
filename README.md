# Luna

Luna is a fork of Search, a native macOS browser built on WebKit. Coding agents can drive their own tabs through MCP, newline-delimited JSON, or a workflow file. The existing app and settings still use the Search name.

## Connect a harness

Build with `./build.sh` on macOS. Run the browser and enable **Settings → About → Developer → Let coding agents use Search**. The browser asks for consent on the first tool call. If the browser was launched with `SEARCH_PROBE=my-world`, pass `--world my-world` before the adapter command. The default connects to the live browser.

From the checkout or the bundled agent directory, install the MCP registration and canonical skill with one command (Python 3 required):

```sh
./luna setup --client claude
./luna setup --client codex
./luna setup --client opencode
```

Use `--dry-run` to inspect changes first. Setup preserves unrelated entries and refuses conflicting registrations or skills. OpenCode JSONC configs require manual merging using `luna config opencode`. Setup verifies the actual stdio MCP initialization, tool discovery and ping before modifying configuration. This does not claim the client has connected to the browser: native consent and actual browser access are separate.

Alternatively, register the adapter manually:

```sh
claude mcp add luna -- "$PWD/luna" mcp
codex mcp add luna -- "$PWD/luna" mcp
```

For OpenCode, merge the entry printed by `./luna config opencode` into your OpenCode configuration. `config claude` and `config codex` print their respective formats. The build also copies the launcher, adapter and skill into `Contents/Resources/agent/`; using that copy removes the checkout dependency. Any stdio MCP client can invoke the same executable with the argument `mcp`. Negotiated revisions are listed by `luna doctor`.

## Script a session

`./luna tools` prints the live tool schemas. `./luna doctor` checks whether the expected user-owned socket exists. `./luna run --file workflow.json` executes the same steps as the MCP run tool. For an interactive harness, send one record per line to a single `./luna jsonl` process. Each request receives one response with its id, success flag and result.

```jsonl
{"id":1,"tool":"open_tab","arguments":{"url":"https://example.org"}}
{"id":2,"tool":"outline_page","arguments":{"page":"p1"}}
{"id":3,"tool":"close_tab","arguments":{"page":"p1"}}
{"id":4,"tool":"disconnect"}
```

Use the page handle returned by open_tab. The [browser skill](skill/luna-browser/SKILL.md) includes a dashboard workflow and recovery instructions. The existing [bench skill](skill/search-bench/SKILL.md) covers disposable contributor tests.

Run `python3 Tests/luna_transport.py` for wire checks. On an Apple Silicon Mac, `./build.sh debug` followed by `python3 Tests/agent_tasks.py --dashboard` exercises the seeded orders fixture in an isolated browser world.
