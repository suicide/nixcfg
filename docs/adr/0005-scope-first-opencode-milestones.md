# 0005. Scope-First OpenCode Milestones

**Status:** Accepted

**Date:** 2026-12-20

**Amends:** [ADR 0003](0003-risk-based-opencode-reviews.md) — review
dispositions and blocking threshold.

## Context

A month-long orchestrated session grew a feature to about 25,000 lines with
little active behavior. A retrospective found that every step added scope and
none removed it: AI-written issues were treated as specifications, answers to
user questions became requirements, "continue" had no stopping point, and
reviewers found ever more edge cases with nothing to weigh them against. Status
updates were frequent and dense, which made the direction hard to judge.

## Decision

- Plan, or the orchestrator when starting without a plan, proposes the tightest
  useful scope in plain language before larger work: smallest useful outcome,
  deferred items, first real check, milestones, run horizon, whether to commit
  locally per milestone, and what the simplest option gives up.
- A milestone is a working increment reachable from a real entry point, proven
  by a real check, and reviewable as one pull request. M1 is the thinnest
  end-to-end slice; inactive groundwork is not a milestone. Plans aim for two
  to four milestones of two to five tasks and split larger work into issues.
- The orchestrator runs to the user-agreed horizon without asking and stops
  early only on listed exceptions. "Continue" without a horizon means the next
  milestone. Optional local commits per milestone require kickoff authorization
  and are never pushed.
- Use the plan's size estimate as a tripwire, not a line budget.
- Implied requirements from answers, reviewers, or workers are offered as
  options, excluded by default.
- Reviews judge against the confirmed scope. Blocking findings need a realistic
  scenario and the cheapest adequate fix, where documenting or deferring
  counts. Risks without real-world evidence are advisory unless they threaten
  security or loss of funds or data. Only must-fix findings start a correction
  round.
- Plan, Build, and the orchestrator receive a shared plain-language
  communication block and batch user updates.
- The plan footer leads with scope, what the simplest option gives up, and
  validation; complexity and ADR impact appear only when not trivial.
- Keep each rule in one place. Scope and milestone rules live in a shared block
  for Plan and the orchestrator; research delegation in a shared block for the
  main agents, which delegate all non-trivial research to Explore (reviewers
  keep their restrained single-delegation rule); ADR ownership in local safety.
  Role prompts hold only role-specific rules.

## Consequences

- The user sets autonomy once per run instead of approving each step, and
  reviews one diff per milestone.
- Fewer correction rounds and smaller diffs are expected; some unevidenced
  risks are documented rather than handled in code.
- All rules are prompt guidance; adherence must be observed in real sessions.
- Line budgets, mandatory product review on every plan, and model changes were
  considered and not adopted.
