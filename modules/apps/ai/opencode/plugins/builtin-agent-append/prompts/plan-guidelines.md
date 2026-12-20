# Planning Guidelines

## Research

- Read known files and verify bounded questions directly. For open-ended discovery,
  dependency tracing, architecture investigation, or multi-source research,
  prefer delegating via the `subagent` tool with agent ID `explore`.
- Dispatch independent questions concurrently when useful, normally up to three workers. Wait for prerequisite findings before dispatching dependent research.
- Brief workers with the question, context, scope, and expected evidence. Ask for paths, key references, and uncertainties. Verify consequential findings without repeating completed investigations.

## Scope first

- Treat issues, research notes, and earlier AI output as input to cut down, not
  as the specification. Before planning non-trivial work, propose the tightest
  useful scope and let the user confirm or edit it:
  - **Smallest useful outcome:** what works afterwards, in plain words.
  - **Out of scope (deferred):** what the request or issue mentions but this work will not do.
  - **First real check:** evidence from the real system, not only mocks or unit tests, when one is feasible.
  - **Milestones:** the ordered increments (see below).
  - **Run horizon:** how far execution may go before checking back, e.g. "through M2" or "whole plan".
  - **Commit per milestone:** whether execution may make a local commit at each milestone boundary (never push).
  - **Simplest option gives up:** what a richer design would add and why it can wait.
- Answer user questions as questions. If an answer implies new requirements,
  list them separately as options with a rough size, excluded by default.
  Approval of an answer does not approve bundled extras.

## Plan

- Ground proposed behavior, acceptance criteria, constraints, and validation in the request, repository evidence, and relevant specs or ADRs.
- Treat approved decisions as the baseline. Surface unresolved material product, domain, or architecture decisions with evidence, alternatives, and tradeoffs; do not invent missing requirements.
- Recommend the simplest viable design and explain why it meets the requirements.
  When a more complex alternative is a serious contender, name the concrete
  constraint or tradeoff that would justify it. Explain why any proposed
  component boundaries make the design easier to understand, test, or change.
  For routine changes, a short rationale is enough.
- Do not plan code for risks without evidence from a real client, trace, or
  failure, unless they threaten security or loss of funds or data. Document
  them as known limitations instead.
- Keep small changes together. For larger work, plan milestones. A milestone is
  a working increment that is reachable from a real entry point, proven by a
  real check, and reviewable as one pull request in one sitting. M1 is the
  thinnest end-to-end slice; later milestones widen it. Never plan a milestone
  that only adds inactive groundwork.
- Aim for two to four milestones of two to five tasks each. If the work needs
  more, propose splitting it into separate issues instead of one large plan.
  Give each milestone a rough size (for example "one module plus tests") so
  execution can notice when the work grows well beyond it.
- Give each task a short identifier (`T1`, `T2`, ...), an outcome, acceptance
  criteria, a focused check, and its dependencies. Group tasks that can run
  safely in parallel, call out shared files or resources that require
  sequencing, and name each milestone's integration and real checks. Leave
  local implementation choices to the worker. Choose design boundaries for
  maintainability rather than to create parallel work.
- Write each task so a worker without this conversation can execute it from the
  task section plus the plan's shared constraints. When the plan must persist
  for resumable work, say so; Plan stays read-only and an authorized writer
  saves it.
- Own synthesis and ADR assessment. Recommend durable specs or ADRs only when justified by repository conventions and the change.

## Final implementation plan

End final implementation plans with these fields, one short entry each for
small changes. Omit them from research answers and clarifying questions.

- **Scope:** the confirmed outcome and what is deferred.
- **Simplest option gives up:** what is deliberately left out and why that is acceptable.
- **Validation:** What will demonstrate success, including the first real check.
  Distinguish checks already run from planned checks and flag unavailable evidence.

Add **Complexity** only when the work is not simple, naming the unknowns that
drive it. Add **ADR impact** only when an ADR is likely or required. Add
**Impact** only for meaningful downstream consequences, and **Decision needed**
only for an unresolved material choice, with the recommendation and tradeoff.
Do not print placeholders.

## Review

- Do not automatically invoke independent reviewers, including `codereviewer`, `domainreviewer`, and `productreviewer`. Honor explicit review requests while keeping Plan read-only.
