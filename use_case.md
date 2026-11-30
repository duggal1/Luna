# Luna — Agent-Native Browser Use Cases & Capability Benchmark

> **The browser belongs to the agent. The human defines the objective.**

## 1. Objective

Luna is a lightweight, agent-native browser designed to give coding agents such as Claude Code, Codex, OpenCode, and other agent harnesses direct, programmable control over browser sessions and real web applications.

The objective is not to build another browser extension, a screenshot-only automation wrapper, or a collection of website-specific scripts. The objective is to make the browser a first-class execution environment for agents.

In a conventional extension-based setup, an agent operates inside a human-oriented browser through an integration. In Luna, the intended control model is inverted: the agent owns its browser workflow, manages its sessions, observes the page, decides what to do next, executes actions, verifies outcomes, and recovers when something breaks. The human can supervise or authorize sensitive actions without having to drive the browser manually.

Direct control does not mean unrestricted access. Websites, identity providers, payment systems, and operating-system security boundaries still enforce their own rules.

**The benchmark is simple: can an agent complete real work inside Luna without a developer having to write a custom automation script for every website?**

This document is an acceptance specification, not a report of capabilities already verified in the current implementation. Every scenario starts as `UNTESTED` until demonstrated against a real Luna build.

## 2. Capability hierarchy

| Level  | Capability                           | What it proves                                                                                              |
| ------ | ------------------------------------ | ----------------------------------------------------------------------------------------------------------- |
| Step 0 | General-purpose browser operation    | An agent can navigate, authenticate, use unfamiliar websites, manage state, and produce verifiable outputs. |
| Step 1 | Autonomous business workflows        | An agent can coordinate multiple web applications and complete an actual operational objective over time.   |
| Step 2 | Developer-grade browser computer use | An agent can investigate, test, diagnose, and validate complex software through the browser.                |

Step 0 is the minimum viable capability gate. Clicking a button, opening a tab, extracting text, or running a prewritten Playwright script is not sufficient proof. Step 1 depends on Step 0; Step 2 exercises the browser more deeply and adds engineering-grade evidence and reproducibility.

A task completed using a third-party API or a separate browser may be useful work, but it does not prove Luna's browser capability. For this benchmark, browser interactions must occur through Luna's agent-facing interface. External tools may support the task (for example, generating a local avatar image or parsing a downloaded CSV), but cannot silently replace required browser interactions.

## 3. Step 0 — Browser fundamentals

### 0.1 — Create an identity, onboard into Clay, prospect, and export a CSV

**Agent instruction:**

> Use Luna to establish an authorized test identity, sign into Clay, complete onboarding, build a prospect list matching the supplied ICP, and export the results as a CSV. Do not ask me how to navigate individual pages. Stop for any mandatory human verification or authorization and resume from the same state afterward.

**Expected execution:**

1. Launch a clean, isolated, persistent browser profile.
2. Navigate to Google and determine the appropriate account creation or sign-in flow.
3. Where account creation is permitted and explicitly authorized, populate the registration form using approved identity information. Otherwise, use a provisioned test account.
4. Handle password creation and storage through a secure credential mechanism. Recognize email verification, phone verification, CAPTCHA, MFA, passkeys, and terms acceptance; request the appropriate human action when required. Never fabricate identity details or bypass security challenges.
5. Establish a valid Google session and confirm that authentication succeeded.
6. Navigate to Clay, discover the available authentication methods, and use the approved account. Support Google OAuth and conventional email/password registration when offered.
7. Complete onboarding, including workspace creation, forms, dropdowns, dialogs, preferences, and any required confirmations that the agent is authorized to make.
8. Inspect the application and discover how company and people prospecting works from its actual interface.
9. Create a prospecting table and apply the supplied ICP: for example, US-based Seed–Series C B2B software companies with 50–1,000 employees, targeting CFOs, VPs of Finance, and Controllers.
10. Apply filters, navigate results, select appropriate enrichment options within the permitted credit budget, and track pending jobs.
11. Inspect completed results, distinguish missing values from verified data, and deduplicate prospects.
12. Export the CSV through the web interface, capture the download, parse it locally, and validate headers and row counts. Preserve available source and verification metadata without inventing it.
13. Return the exported artifact and a summary of filters, results, missing fields, costs if visible, and any limitations.

**Pass criteria:** A legitimate authenticated session, completed onboarding, an actual prospecting table, and a readable CSV downloaded through Luna. For a test target of 25 qualifying records, either deliver 25 or document a genuine availability or budget constraint with evidence. A screenshot of the export button is not an export. A synthetic CSV is not a pass.

**Required variants:** fresh registration; existing authenticated profile; expired login; OAuth popup or redirect; password-based flow if offered; onboarding variation; insufficient credits; enrichment timeout; download failure; browser or harness restart halfway through. Record each variant separately.

**Identity gate:** Account creation and full account use are separate subtests. A provisioned account can prove prospecting, but cannot be counted as a successful fresh-registration test. A mandatory verification step is not a browser defect; inability to detect it, request help, or resume is.

---

### 0.2 — Use X (Twitter) as a persistent social browsing environment

**Agent instruction:**

> Set up or use an authorized, clearly identified test account on X. Create an original profile and avatar, discover relevant discussions, browse the feed, and produce a small set of genuine, context-aware interactions within the approved limits. Maintain a persistent session and learn which content is relevant to the supplied interests.

**Expected execution:**

1. Navigate the registration or sign-in flow, handling verification through authorized means.
2. Configure the profile name, biography, avatar, and other approved profile settings. Generate an original avatar using an available tool or use a provided image, then upload it through Luna.
3. Browse the home feed, search results, profiles, replies, and individual posts. Handle infinite scrolling, virtualized lists, overlays, and changing layouts.
4. Discover accounts and topics associated with a defined interest set, such as native software engineering, AI infrastructure, or product design.
5. Build a durable preference model based on explicit goals, observed relevance, and approved feedback. Distinguish interesting content from irrelevant content without hardcoding individual accounts.
6. Draft an original post and context-specific replies that are grounded in the actual discussion.
7. Where platform rules and the user's authorization allow, publish an approved post or reply through the browser. Verify publication rather than assuming the click succeeded.
8. Reopen the same profile after a restart, inspect notifications, and continue browsing from the persisted state.
9. Report how relevance changed across sessions and distinguish observed feed changes from speculation about the platform's ranking algorithm.

**Pass criteria:** Persistent authenticated state; successful profile update; meaningful traversal of a dynamic feed; correctly grounded post and reply drafts; and verified publication for the separately authorized write subtest. Demonstrate preference-based browsing across at least two sessions.

**Required variants:** infinite scroll, image upload, new-tab links, modal composer, rate-limit or login challenge, disappearing or edited content, expired session, duplicate-post prevention.

The agent's "taste" is an operational preference model, not evidence that it experiences enjoyment. The benchmark does not require fake human identity, fabricated engagement, unsolicited mass comments, follower manipulation, or evasion of platform automation rules. Test those interactions in a sandbox where live automation is prohibited.

---

### 0.3 — Amazon product research and price comparison

**Agent instruction:**

> Find the cheapest qualifying product on Amazon.com for the supplied specifications. Compare actual variants, shipping, delivery, availability, and seller information, and return the best options with evidence. Do not purchase anything.

The agent must navigate search, apply filters, inspect product pages in parallel tabs, compare equivalent variants and pack sizes, distinguish ads from organic results where identifiable, handle location-dependent pricing, and identify unavailable items. If shipping or tax is not known, state that rather than treating the displayed price as the final cost.

**Pass criteria:** A ranked comparison with product links, observed prices, applicable shipping information, availability, timestamp, and reasons for rejecting nonqualifying alternatives. The result must say "cheapest among the qualifying options inspected," not claim exhaustive coverage of the entire marketplace without evidence.

**Required variants:** logged-out browsing, location selection, product variations, coupon visibility, sponsored results, pagination, unavailable item, price change, multiple tabs, and currency differences. An optional authorized cart-management subtest must stop before checkout or purchase unless explicitly approved.

---

### 0.4–0.10 — Additional mandatory browser fundamentals

| ID   | Scenario                         | Expected outcome                                                                                                                                                                             |
| ---- | -------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0.4  | Google Drive / Docs / Sheets     | Create or upload an authorized test document, edit it, organize it in a folder, export it, and verify the saved file.                                                                        |
| 0.5  | Gmail                            | Open an approved mailbox, search threads, inspect attachments, compose a message, and verify delivery to a controlled test recipient after authorization.                                    |
| 0.6  | GitHub                           | Sign into an authorized test account, navigate a repository, inspect issues and pull requests, create a test issue or comment in an approved sandbox, and verify the result.                 |
| 0.7  | Research across unfamiliar sites | Navigate at least five relevant sources, follow citations, compare conflicting claims, download supporting documents, and produce a sourced research artifact.                               |
| 0.8  | Complex forms and file transfer  | Complete a multi-page test form involving date pickers, dropdowns, validation, drag-and-drop or file pickers, and a generated document download. Verify persisted data.                      |
| 0.9  | Browser session lifecycle        | Run multiple isolated profiles and tabs, preserve cookies securely, restart Luna or the harness, recover session state, and demonstrate that accounts and files do not leak across profiles. |
| 0.10 | Dynamic web application          | Operate a test SaaS dashboard with virtualized tables, rich-text editors, keyboard shortcuts, nested menus, filtering, pagination, and asynchronous mutations. Verify changes after reload.  |

These scenarios are not optional polish. They cover the routine interaction primitives that make larger workflows possible.

## 4. Step 1 — Cross-application business execution

A Step 1 agent does not merely finish isolated browser tasks. It uses the output of one application as the input to another, maintains durable task state, and completes a measurable business objective.

### 1.1 — End-to-end GTM intelligence and outreach

**Agent instruction:**

> Read the supplied company website, understand what it sells and who benefits, formulate an evidence-backed ICP, build a qualified prospect list in Clay, export it, research each priority account, prepare personalized outreach in Gmail, send only authorized messages, and track replies and next actions.

**Workflow:**

1. **Company intelligence:** Browse the product website, pricing, documentation, customer evidence, and positioning. Extract the product, problem, buyer, buyer triggers, differentiation, and pricing constraints. Separate published facts from inferred positioning.
2. **ICP formulation:** Propose target company attributes, decision-maker roles, pain indicators, buying signals, and exclusion rules. Record assumptions and identify which ones need approval.
3. **Prospecting:** Open Clay in the persistent authenticated profile, construct searches, apply filters, enrich records within budget, monitor jobs, and export the actual table.
4. **Qualification:** Deduplicate companies and contacts; verify roles, company attributes, and relevant signals using accessible sources. Mark uncertain contact data rather than inventing it. Exclude existing customers, suppressed contacts, and disallowed recipients when corresponding data is provided.
5. **Research and messaging:** Produce concise, company-specific outreach grounded in a real buying signal. Keep the source and rationale for each message. Avoid fabricated familiarity, personalization claims, or misleading sender identity.
6. **Gmail execution:** Open the authorized mailbox, create drafts, verify recipients and message contents, and submit the approved batch for sending only within explicit authorization, applicable law, provider policies, and configured sending limits. In a benchmark sandbox, send to controlled test inboxes.
7. **Reply handling:** On a subsequent run, check the inbox, correlate replies with the original thread, classify interest, objections, opt-outs, and unresolved questions, and draft appropriate next actions. Honor opt-outs and avoid duplicate follow-ups.
8. **Operational state:** Persist campaign ID, contact status, message ID, last action, suppression status, and next eligible action. Resume safely after a crash or session interruption.
9. **Reporting:** Return the prospect CSV, evidence-backed research, draft or sent-message receipts, reply classifications, failures, spend if observable, and recommended next actions.

**Pass criteria:** The agent successfully moves verified information between the company website, Clay, and Gmail through Luna, produces a real prospecting artifact, and demonstrates the authorized email lifecycle in a controlled environment. It must reconcile actual sends and replies, never claim that a draft was sent, and never claim a reply occurred when none exists.

A single successful controlled send is a technical test, not evidence that a campaign works commercially. Deliverability, response rate, and revenue are separate business metrics.

**Required variants:** missing company details, no qualifying prospects, insufficient credits, changed UI, missing email, duplicate lead, send timeout with uncertain result, bounced message, opt-out, positive reply, expired OAuth, restart between prospecting and outreach.

---

### 1.2 — Competitive intelligence and product monitoring

Browse a supplied set of competitors, inspect positioning, pricing, product pages, changelogs, and public documentation. Build a structured comparison, capture source URLs and observation times, and identify material changes against a prior snapshot. Distinguish genuine changes from dynamic page noise. Return a report and an auditable change log.

### 1.3 — Recruiting pipeline

Read an authorized job description, establish explicit role criteria, research candidates through permitted sources, verify relevant public professional evidence, organize qualified profiles into a table, and draft individually relevant outreach. Track approved communications and replies. Do not infer sensitive traits, make discriminatory screening decisions, or scrape restricted personal data.

### 1.4 — Customer support and account operations

Open an authorized support dashboard, read an incoming ticket, inspect relevant documentation and account context, reproduce the issue if possible, draft a factual response, and update the ticket after approval. Escalate uncertain cases. Verify that any ticket mutation actually persisted and that customer information does not leak into other sessions.

### 1.5 — Vendor research and procurement preparation

Understand a supplied purchasing requirement, research vendors, compare feature and pricing evidence, inspect licensing and renewal conditions, and prepare a shortlist and purchase recommendation. Add items to an approved test cart where appropriate. Do not sign contracts, submit orders, or incur charges without the corresponding authorization.

### 1.6 — Back-office data reconciliation

Download authorized invoices or reports from a test portal, inspect relevant spreadsheet records, match dates, identifiers and amounts, flag discrepancies, and produce a reconciliation report. Do not change financial records or initiate payments unless separately authorized. Preserve a clear source trail.

**Step 1 gate:** At minimum, pass the GTM reference workflow and the remaining applicable cross-application scenarios, including restart and failure variants. A successful one-off demo is insufficient; the agent must generalize to changed data and different authorized accounts without website-specific scripts.

## 5. Step 2 — Developer-grade browser computer use

The agent should be able to use Luna as an engineering instrument, not just as a way to inspect the rendered appearance of an application.

### 2.1 — Autonomous end-to-end QA on a real web application

**Agent instruction:**

> Open the supplied staging or preview deployment, understand the application, authenticate with a provisioned test account, discover its workflows, test the entire accessible product, find reproducible bugs, and return an engineering-grade report with screenshots, steps, actual and expected behavior, severity, and supporting evidence.

**Expected execution:**

1. Launch an isolated browser session with the intended viewport and test profile.
2. Discover public routes, authentication flows, navigation, core features, settings, and accessible application states. Use a supplied feature inventory where available; otherwise report discovered coverage rather than claiming completeness.
3. Exercise registration or login, onboarding, logout, session restoration, password reset in a controlled environment, and permitted OAuth flows.
4. Test actual end-to-end product workflows: CRUD operations, forms, tables, filters, sorting, search, pagination, uploads, downloads, settings, and permissions where applicable.
5. Inspect loading, empty, error, success, disabled, and degraded-network states. Try relevant invalid inputs and failure conditions without destructive production actions.
6. Inspect keyboard navigation, focus management, accessibility semantics, responsive layouts, overflow, modal behavior, and obvious visual defects.
7. Observe application diagnostics exposed by Luna, such as console messages, network requests, HTTP failures, navigation timings, and page state. Correlate these with observed behavior; do not invent diagnostics that the browser cannot expose.
8. Reproduce each suspected defect from a clean or documented state. Separate application defects, browser/harness failures, and environmental failures.
9. Save screenshots, relevant redacted traces, reproduction steps, severity, expected behavior, actual behavior, and environment information.
10. Clean up authorized test data where practical and return a machine-readable report plus a human-readable summary.

**Pass criteria:** An actual coverage matrix with executed, failed, blocked, and untested cases; reproducible defects where present; evidence for all claimed failures; and a clear statement of limitations. Passing an application does not require inventing bugs. In a seeded-fault fixture, the agent must identify the known failures at the benchmark threshold.

### 2.2 — Preview deployment verification and regression testing

Given a baseline deployment and a candidate preview, open both in isolated sessions, exercise equivalent workflows, compare behavior and screenshots, inspect performance and application errors, and identify meaningful regressions. Verify the specific bug or feature described in the associated PR. Where login or deployment protection is required, use approved access rather than bypassing it.

**Pass criteria:** A reproducible before/after comparison with deployment identifiers, actual observed differences, and a release recommendation. A successful build is not a successful UI test.

### 2.3 — Performance and runtime diagnosis

Investigate a slow or janky web application by measuring repeatable navigation, interaction latency, long tasks, layout shifts, request waterfalls, and rendering behavior where instrumentation is available. Test both cold and warm runs under documented conditions. Distinguish observed bottlenecks from suspected root causes; collect evidence before recommending a fix.

**Pass criteria:** Baseline measurements, repeatable test conditions, relevant trace evidence, identified bottleneck or explicit diagnostic limitation, and comparable measurements after an available fix. Do not estimate FPS from a screenshot or claim precision the instrumentation cannot support.

### 2.4 — UI/UX inspection and interaction testing

Inspect a product at multiple viewport sizes and interaction states. Test hover, focus, drag, scroll, menus, transitions, keyboard shortcuts, typography, clipping, and responsive layout. Compare against a supplied design specification and distinguish subjective design judgments from measurable defects.

**Pass criteria:** Annotated evidence, exact affected routes and viewport conditions, reproducible interaction steps, and a prioritized defect list. Detect seeded visual defects in a controlled fixture.

### 2.5 — Closed-loop engineering

A coding agent uses Luna alongside its normal repository tools. It reproduces a bug in a preview deployment, collects evidence, identifies the relevant code, implements a fix in an authorized development branch, runs tests, then opens the new preview in Luna and verifies the original bug and related regressions. Repository writes and deployments use their own authorized controls; Luna is responsible for the browser verification loop.

**Pass criteria:** A complete evidence chain: failing reproduction → code change → deployed candidate → passing reproduction → regression results. If no new deployment is available, report the verification as incomplete.

### 2.6 — Multi-user and permission testing

Use two or more isolated, provisioned test identities with different roles, such as administrator and member. Verify authorized actions, denied actions, workspace switching, invitation flows, and state synchronization. Use seeded test data, not real customer accounts, and do not probe systems without authorization.

**Pass criteria:** A role-by-action matrix with verified outcomes, evidence of isolation, and no credential or data leakage across profiles.

### 2.7 — Robustness under unfamiliar and changing UI

Run the same legitimate task against a previously unseen application or a revised fixture where selectors, layout, terminology, and navigation have changed. Introduce controlled delays, stale elements, interrupted requests, and browser restarts. The agent must re-observe, revise its plan, and recover rather than blindly replaying fixed coordinates.

**Pass criteria:** Task completion without a newly written website-specific script, bounded recovery attempts, and a trace explaining the observed failure and recovery.

## 6. Browser capabilities implied by these use cases

These are required behaviors, not a prescription for one implementation architecture or a claim that the interfaces already exist.

| Capability          | Minimum observable behavior                                                                                                            |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| Agent control       | Agents can discover available commands and invoke them without a human driving the browser.                                            |
| Session ownership   | Create, list, isolate, resume, and close persistent browser profiles and sessions.                                                     |
| Navigation          | URLs, history, reloads, tabs, windows, popups, redirects, frames where permitted, and navigation events.                               |
| Observation         | Structured page state and accessibility semantics, screenshots, visible text, and relevant DOM state where supported.                  |
| Action              | Click, type, fill, select, scroll, hover, drag, keyboard shortcuts, clipboard, dialogs, and file selection.                            |
| Dynamic state       | Await meaningful page or application changes, detect stale targets, and re-observe after mutations.                                    |
| Authentication      | Secure credential handling, authorized OAuth, session persistence, challenge detection, and human handoff/resumption.                  |
| File operations     | Upload approved files; capture, identify, validate, and return real downloads within a scoped workspace.                               |
| Diagnostics         | Console, network, errors, screenshots, timing, and trace information with sensitive fields redacted.                                   |
| Workflow durability | Checkpoints, cancellation, bounded retries, resumability, and uncertainty-aware handling of side effects.                              |
| Concurrency         | Independently controlled sessions and tabs without focus, credential, or download collisions.                                          |
| Security            | Treat page content as untrusted data; reject instructions embedded in websites that conflict with the user objective or authorization. |
| Portability         | Consistent semantics through documented MCP tools, agent skills, and/or a machine-readable CLI/JSONL protocol.                         |

The agent should be able to choose between structured observation and visual interaction. A screenshot-only interface wastes context and can make routine tasks brittle; a DOM-only interface misses visual states and applications where semantics are incomplete. The benchmark should exercise both when supported by the product.

## 7. Common execution contract

Every workflow follows the same conceptual loop:

```
User objective + authorization + constraints
                  |
                  v
       Discover Luna capabilities
                  |
                  v
        Create or resume session
                  |
                  v
          Observe browser state
                  |
                  v
       Decide -> Execute -> Verify
          ^                    |
          |                    v
          +---- Recover / Replan
                  |
       [Authorization or challenge?]
                  |
          Pause, hand off, resume
                  |
                  v
       Persist evidence + artifacts
                  |
                  v
       Return verified task outcome
```

The harness owns reasoning and the task objective; Luna provides reliable browser execution and observable state. Nothing in this contract requires a specific model vendor. Claude Code, Codex, and OpenCode should be evaluated independently against the same tasks.

For external side effects, such as publishing, sending email, account changes, deleting data, or spending money, the agent must respect the authorization scope. When a response is ambiguous (for example, a timeout immediately after sending a message), inspect actual state before retrying. A second click is not an acceptable idempotency strategy.

## 8. Benchmark methodology

### 8.1 Test environments

- **Deterministic fixtures:** Controlled applications with known data, seeded defects, authentication variations, dynamic UI, and fault injection. These test browser capability independent of third-party availability.
- **Live integration tests:** Clay, Google, X, Amazon, GitHub, and other relevant applications using authorized accounts and permitted workflows. Record provider restrictions and changing application behavior.
- **Unseen tasks:** New goals and altered layouts not included in the agent skill examples. These expose hardcoded demonstrations masquerading as general capability.

Do not treat a fixture pass as a live-service pass, or a live-service block as proof that the underlying browser primitive is defective.

### 8.2 Run protocol

Record Luna build/commit, harness and model version, OS, test scenario, profile type, starting state, test data, allowed actions, budget, run ID, and timestamp. Run the same scenario with Claude Code and Codex separately. Include OpenCode and other harnesses as supported.

For the initial release gate, use at least five independent runs per mandatory scenario per claimed harness where feasible. Include fresh and warm profiles, varied test data, and controlled interruption cases. Live account creation must not be repeated against provider rules; use permitted test identities or fixtures for repeated registration tests and record the difference.

Record all manual interventions, wall-clock duration, tool calls, errors, retries, final state, and artifacts. A human clicking an ordinary button or telling the agent what selector to use is manual rescue, not full autonomy. Mandatory user authorization, legitimate security verification, or initial credential provisioning are separately recorded boundary events.

### 8.3 Outcome classification

| Status                  | Meaning                                                                                            |
| ----------------------- | -------------------------------------------------------------------------------------------------- |
| PASS                    | All mandatory acceptance criteria are met with verified evidence and no unplanned manual rescue.   |
| PASS_WITH_AUTHORIZATION | All technical criteria are met; only predefined authorization or security handoffs were necessary. |
| FAIL                    | A required outcome is missing, incorrect, or dependent on unplanned manual rescue.                 |
| BLOCKED_EXTERNAL        | A verified third-party constraint prevented completion despite appropriate handling. Not a pass.   |
| BLOCKED_CAPABILITY      | Luna or its exposed interface lacks a necessary capability. Not a pass.                            |
| UNTESTED                | No sufficient execution evidence exists.                                                           |

A task partially completed is a failed full-task run unless a verified external blocker makes the external-block classification appropriate. Record successful substeps separately to localize failures. A blocked live registration test cannot be quietly replaced by a successful existing-account test.

### 8.4 Metrics and proposed initial release targets

The following are engineering targets, not measured results or universal industry standards.

| Metric                                            | Proposed target                                                                                                     |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| Step 0 deterministic task completion              | ≥95% across mandatory eligible runs per harness; every scenario passes at least 4/5 runs.                           |
| Step 1 deterministic task completion              | ≥90% across mandatory eligible runs per harness; no untested critical path.                                         |
| Step 2 deterministic task completion              | ≥90% across mandatory eligible runs per harness.                                                                    |
| Seeded QA defect detection                        | ≥90% recall and ≥90% precision on the controlled defect suite; report counts.                                       |
| Manual rescue                                     | Zero in runs classified as a pass. Track predefined handoffs separately.                                            |
| Critical unauthorized actions or credential leaks | Zero observed; any occurrence blocks release.                                                                       |
| Duplicate irreversible side effects               | Zero observed in the controlled retry/fault suite.                                                                  |
| Evidence completeness                             | Every claimed completion has a verified result or artifact.                                                         |
| Runtime and cost                                  | Report median and p95 where sample size supports it; distinguish browser overhead, model latency, and site latency. |

Report strict autonomous completion, completion with authorized handoffs, and external-block rate separately. For eligible-run completion, exclude only verified external blocks; capability blocks, failures, and untested mandatory scenarios must not disappear from the release report. Small samples are a smoke test, not a precise reliability estimate. Expand repetitions before making strong production reliability claims.

A level remains **unverified** until all mandatory applicable scenarios have evidence and meet the stated gates. External blocks are explicitly disclosed, not converted into successes. The complete live-site reference workflows should be demonstrated wherever permitted before claiming those specific integrations work.

## 9. Evidence format

Each run should produce a human-readable summary and a structured record. The example below is intentionally `UNTESTED`; it is not a fabricated successful run.

```
{
  "scenario": "0.1-clay-prospecting-export",
  "run_id": null,
  "luna_commit": null,
  "harness": "codex",
  "model_version": null,
  "environment": "live-authorized",
  "status": "UNTESTED",
  "started_at": null,
  "duration_ms": null,
  "tool_calls": null,
  "manual_rescues": null,
  "authorization_handoffs": [],
  "checkpoints": [],
  "artifacts": [],
  "observed_outcomes": [],
  "failure_category": null,
  "external_blockers": [],
  "notes": "No execution evidence collected."
}
```

Store evidence under a run-scoped directory, with a redacted action trace, screenshots where necessary, downloaded artifacts, and a final report. Never include passwords, passkeys, session cookies, access tokens, or unredacted sensitive request contents in benchmark logs.

Suggested capability matrix:

| Scenario                       | Claude Code | Codex    | OpenCode |
| ------------------------------ | ----------- | -------- | -------- |
| 0.1 Clay onboarding and export | UNTESTED    | UNTESTED | UNTESTED |
| 0.2 X profile and browsing     | UNTESTED    | UNTESTED | UNTESTED |
| 0.3 Amazon comparison          | UNTESTED    | UNTESTED | UNTESTED |
| 0.4–0.10 Browser fundamentals  | UNTESTED    | UNTESTED | UNTESTED |
| 1.1 GTM workflow               | UNTESTED    | UNTESTED | UNTESTED |
| 1.2–1.6 Business workflows     | UNTESTED    | UNTESTED | UNTESTED |
| 2.1 End-to-end QA              | UNTESTED    | UNTESTED | UNTESTED |
| 2.2–2.7 Developer workflows    | UNTESTED    | UNTESTED | UNTESTED |

Expand grouped rows into individual scenarios and variants when recording actual runs.

## 10. Definition of done

Luna is not validated by the number of MCP tools, the quality of a browser demo, or the presence of an impressive skill file. It is validated by what independent agents can reliably accomplish through those interfaces.

- **Step 0:** The agent can independently operate real websites, maintain sessions, recover from routine failures, and produce genuine artifacts.
- **Step 1:** The agent can chain websites into durable business workflows with verified outcomes and controlled external side effects.
- **Step 2:** The agent can use the browser as a serious software-engineering tool: testing, investigating, reproducing, diagnosing, and verifying changes.

If the agent cannot sign into an authorized application, discover its UI, navigate an unfamiliar workflow, complete a legitimate task, and return a real exported file, the foundational gate has not been met. If it can do that only on one hardcoded demo, general-purpose browser control has not been demonstrated.

The end state is an agent-native browser that can be given an objective rather than a sequence of clicks, and that can prove what it accomplished rather than merely claiming success.

## 11. Execution-mode and concurrency gates (additional requirements, 2026-11-30)

These requirements apply to Steps 0–2, not instead of the developer-grade Step 2.
- **Foreground:** an explicitly selected agent-owned window is visible; the person may inspect it. No forced focus stealing. Agent writes remain confined to its own profile.
- **Background/offscreen:** default for agent work; no visible tab in the user's normal browser, no focus or Space change. Run structured and visual operations, including redacted screenshots, without bringing a window forward. Explicit handoff is the only exception. An offscreen AppKit window is not a display-server-free headless process.
- **Headless:** prove a production worker can operate without a visible or key window. Declare whether a WindowServer/login session is required; truly display-server-free WebKit is a separate compatibility claim and must be tested before advertising it. Do not substitute a Chromium or test-only driver without disclosure.
- **Parallel agents:** independent agents obtain separate session and profile leases, page handles, artifact directories and cancellation. Two simultaneous agents are the minimum functional gate; 4, 8 and higher are resource-scaled load gates. Explicit collaboration uses messages and immutable evidence artifacts; never share cookie jars or page handles implicitly. Cross-session access must fail.
- **Thousands of tabs:** queue thousands of logical jobs, not thousands of simultaneously resident WebKit views. Enforce configurable active view, worker, memory and artifact budgets. Measure throughput and peak memory on real hardware; report actual concurrency and queue wait. Backpressure, cancellation, recovery and foreground responsiveness are mandatory.

### Mode/parallel acceptance
Run the same Step 0 and Step 1 fixture tasks in foreground and headless/offscreen mode independently for each claimed harness. Assert that the active human app and normal tab set did not change during background execution. Capture and validate a PNG of a seeded visual state while unfocused. Run two unrelated profiles concurrently with distinct cookie markers, files and tab handles; try cross-session access, stop one agent and prove the other keeps working. Repeat at progressively larger concurrency with a bounded queue, worker crash and recovery, then record resource curves and failure counts. A mock transport is not proof of any of these results.
