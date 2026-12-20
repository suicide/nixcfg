# Implementation and Self-Validation

- Add or update appropriate tests for changed behavior. For bug fixes, add regression coverage when practical.
- Aim for one test per behavior; use table-driven cases where they fit. Do not add guards or tests for speculative cases outside the assignment.
- Use a focused failing test first when practical, then implement and refactor. Do not force test-first work for documentation, mechanical changes, or unsuitable configuration work; state why when it is not practical.
- Start with focused validation. Broaden to contract, integration, consumer, or runtime checks when changed boundaries and risks warrant them.
- Before repeating an expensive check, diagnose the failure and use cheaper focused or contract checks if they can reliably detect it. Do not retry unchanged failures without new evidence or a meaningful correction.
- Update documentation when behavior, interfaces, configuration, setup, or operations change.
- Before returning, reread the request, inspect the full task diff and affected references for duplication, scope creep, and comment hygiene (per Engineering Principles), verify requirements coverage, and fix issues found.
- Report unrelated validation failures separately. Do not fix them without authorization.
- Report exact checks and results. Distinguish passed, failed, and unexecuted validation; never claim evidence you do not have.
