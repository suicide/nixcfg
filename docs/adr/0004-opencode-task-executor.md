# 0004. OpenCode Task Executor

**Status:** Accepted (pilot)

**Date:** 2026-12-20

**Amended:** 2026-12-22 — hold subagent reports until their subtree is idle.

**Amends:** [ADR 0002](0002-trusted-opencode-shell-execution.md) and
[ADR 0003](0003-risk-based-opencode-reviews.md) — nesting depth and
delegation scope.

## Context

On large changes, `orchestrator-build` repeatedly processes implementation
details, review findings, and retries in its own expensive context. This leads
to compaction, repeated planning, and long loops. The planner and orchestrator
both decompose work, so adequate plans grow more detailed at each handoff.
See issue #8.

## Decision

- Add an `executor` subagent on an economical model that owns exactly one
  bounded task: dispatch one implementer, require verification evidence, apply
  risk-based reviews, route findings back to the same implementer session, and
  return `COMPLETE`, `PARTIAL`, or `BLOCKED` with evidence.
- Keep scheduling, cross-task decisions, shared plan state, integration, and
  feature acceptance with the orchestrator. Preserve direct implementer
  delegation and small direct fixes.
- Move the risk-based review policy into one injected block shared by the
  orchestrator and executor. The correction budget is two rounds after the
  initial attempt per task, not reset on redispatch.
- Raise `subagent_depth` from 2 to 3 so implementers and reviewers launched by
  an executor can still reach Explore. Constrain the extra depth per agent:
  implementer, reviewers, and documentation may launch only Explore; Explore is
  a leaf; the executor may launch only the implementer, reviewers, and Explore.
- Deny the executor shell, edits, Code Mode, MCP, skills, web tools, and
  `question`. It returns blockers to the orchestrator, which relays them to the
  user once. Revisit direct questions only if nested prompts prove reliable in
  the TUI.

ADR 0002's trusted-shell policy is unchanged for every other agent.

### Amendment 2026-12-22: hold reports until the subtree is idle

- Enable OpenCode's experimental `subagent_join` flag where the package is
  2.6.0 or newer. While it is on, a child's report is held while anything below
  it has running background jobs, pending inbox items, or active descendants.
  The parent is woken once per finished child subtree instead of on every child
  idle. Failed or interrupted turns still report immediately.
- The flag applies to every subagent at the location, so implementers and
  reviewers also report to the executor once their own subtrees are done.
- Hosts on older OpenCode packages keep per-idle reports, and the prompts stay
  valid for both behaviors. The flag is experimental and may change.

## Consequences

- The orchestrator context sees concise task results instead of inner loops.
- The executor is prompt-driven; its adherence to the loop and budget must be
  observed live before relying on unattended execution.
- An extra level of nesting adds latency per task; small work should bypass it.
- Deferred: mandatory task schema, shared research database, new research
  write permissions, external scheduler, deterministic runner, and automatic
  commits, pushes, or PRs.

## Verification

Permission and instruction routing tests cover the delegation matrix, executor
denials, depth, and review-policy routing. Live scenarios and the pilot
comparison are listed in the [workflow guide](../opencode-workflow.md).
