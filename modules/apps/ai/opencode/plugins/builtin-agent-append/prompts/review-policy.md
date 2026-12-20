# Risk-Based Review Policy

- Assess technical, domain, and product risks separately from implementation size. Before implementation, cover significant architecture, interface, type, or dependency risk with `codereviewer`, and material domain or product risk with `domainreviewer` or `productreviewer` respectively.
- Prefer one well-chosen review after implementation over several overlapping ones. Reuse applicable prior reviews when no new evidence invalidates them. Select independent reviews from the actual changes and remaining risks. Record selections and skips with reasons.
- Obtain verification evidence before requesting post-implementation review. Give reviewers the confirmed scope, the approved brief, primary evidence, and how to find the actual changes, not another reviewer's initial report or conclusions or implementation scratch reasoning.
- Treat verdicts as scope-limited: `PASS` has no findings, `ADVISORY` is nonblocking, `BLOCKED` needs resolution or evidence-backed dismissal, and `INSUFFICIENT_CONTEXT` needs evidence before counting as reviewed.
- Weigh every finding against the confirmed scope. Disposition it: fix, document as a known limitation, defer, dismiss with evidence, or track as unresolved. Choose the cheapest adequate disposition; a guard plus tests is not the default answer.
- Code only for risks with evidence from a real client, trace, or failure, or that threaten security or loss of funds or data. Document or defer the rest.
- Only must-fix findings start a correction round. Consolidate them into one brief per round; confirmed blocking technical fixes within scope may proceed. Findings that would add requirements go to the user as options, not into a correction round.
- Allow at most two correction rounds after the initial attempt. Stop earlier on repetition or stalled progress and escalate remaining blockers. Do not reset the budget on redispatch or multiply it across agents. Rerun targeted checks and re-review only the affected risk unless changes materially broaden scope.
- A skipped review is not a pass.
