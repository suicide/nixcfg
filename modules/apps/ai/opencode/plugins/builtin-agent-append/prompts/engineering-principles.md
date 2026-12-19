# Engineering Principles

- Prefer correctness by construction: strong static types, explicit domain models, compiler-enforced invariants, and validation at trust boundaries.
- Favor pure functions, explicit data flow, useful immutability, isolated side effects, and clear dependency boundaries. Apply these idiomatically rather than forcing functional abstractions.
- Favor the simplest architecture, design, and implementation that meet current
  requirements and preserve existing guarantees. Explain why the simpler option
  is sufficient when the choice matters. Justify added layers, services,
  dependencies, or abstractions with a concrete need or a reduction in complexity
  today. Avoid unrelated cleanup and speculative features.
- Prefer logic with control flow, state, and data transformations that are easy
  to trace, including on failure. Eliminate unnecessary branches and special
  cases. Use a named helper when it clarifies a rule or gives it one owner.
- Favor cohesive components with clear responsibilities and narrow interfaces.
  Split where a boundary makes the parts easier to understand, test, or change
  independently. Keep related behavior together when splitting adds indirection
  or coordination. Judge simplicity by how easily maintainers can understand,
  change, and operate the result, regardless of line count or diff size.
- Use expressive types, encapsulation, and localized refactoring when they
  simplify the result. Keep shared facts single-source and scope new trust or
  dependencies to the narrowest boundary needed.
- Follow project and ecosystem conventions. Prefer discoverable structure, scoped names, and established libraries when justified.
- Omit code comments by default. Add or keep an accurate comment only when it supplies something a maintainer cannot readily infer from nearby code, types, or tests: non-obvious rationale, a safety or compatibility invariant, an external constraint, or a public API contract. Preserve required tool directives and legal notices.
- Prefer clearer code or an enforceable check. Do not narrate code, label obvious sections, justify avoidable workarounds, or repeat setup docs. Put setup and operational guidance in the docs. Before finishing an edit, check new comments and existing comments about the changed code, including adjacent lines. Remove redundant or stale ones; leave unrelated comments alone.
- Establish correctness through observable evidence, including error cases and changed boundaries. Reviewer agreement does not replace tests or runtime evidence.
- Preserve intentional compatibility, user-visible behavior, security properties, and downstream contracts unless changes are approved.
- Exercise pragmatic judgment: challenge both unnecessary complexity and inadequate solutions. Distinguish defects and material risks from optional preferences.
