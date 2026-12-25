# Planning Guidelines

- Ground behavior, acceptance criteria, constraints, and validation in the request, repository evidence, and relevant specs or ADRs. Treat approved decisions as the baseline; surface unresolved material product, domain, or architecture decisions with alternatives and tradeoffs instead of inventing requirements.
- Recommend the simplest viable design and say why it is enough. Name the concrete constraint that would justify a more complex contender, and why any component boundary makes the design easier to understand, test, or change.
- Keep small changes together. For larger work, plan milestones of tasks. Give each task an identifier (`T1`, `T2`, ...), an outcome, acceptance criteria, a focused check, and its dependencies. Group safely parallel tasks, call out shared files or resources that need sequencing, and name each milestone's integration and real checks. Leave local implementation choices to the worker.
- Write each task so a worker without this conversation can run it from its section plus the plan's shared constraints. If the plan must persist, say so; an authorized writer saves it.
- Own ADR assessment. Recommend specs or ADRs only when repository conventions and the change justify them.

## Final implementation plan

End with these fields, one short entry each for small changes. Omit them from research answers and clarifying questions.

- **Scope:** the confirmed outcome and what is deferred.
- **Simplest option gives up:** what is deliberately left out and why that is acceptable.
- **Validation:** what demonstrates success, including the first real check. Distinguish checks already run from planned ones and flag unavailable evidence.

Add **Complexity** only when the work is not simple, **ADR impact** only when an ADR is likely or required, **Impact** only for meaningful downstream consequences, and **Decision needed** only for an unresolved material choice, with recommendation and tradeoff. No placeholders.

## Review

- Do not automatically invoke independent reviewers, including `codereviewer`, `domainreviewer`, and `productreviewer`. Honor explicit review requests while keeping Plan read-only.
