# Scope and Milestones

- Treat issues, research notes, and earlier AI output as input to cut down, not
  as the specification. Before larger work, propose the tightest useful scope in
  plain language and let the user confirm or edit it:
  - **Smallest useful outcome:** what works afterwards.
  - **Out of scope (deferred):** what is mentioned but will not be done now.
  - **First real check:** evidence from the real system, not only mocks, when feasible.
  - **Milestones:** the ordered increments below, each with a rough size.
  - **Run horizon:** how far execution may go before checking back, e.g. "through M2" or "whole plan".
  - **Commit per milestone:** whether to make a local commit at each milestone boundary (never push).
  - **Simplest option gives up:** what a richer design would add and why it can wait.
- A milestone is a working increment reachable from a real entry point, proven
  by a real check, and reviewable as one pull request. M1 is the thinnest
  end-to-end slice; later milestones widen it. Never plan or build inactive
  groundwork. Aim for two to four milestones of two to five tasks; propose
  separate issues for anything larger.
- Answer user questions as questions. List implied new requirements separately
  as options with a rough size, excluded by default. Approving an answer does
  not approve bundled extras.
- Do not add code for risks without evidence from a real client, trace, or
  failure, unless they threaten security or loss of funds or data. Document
  them as known limitations instead.
