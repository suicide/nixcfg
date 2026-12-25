# 0006. Build-Time OpenCode Agent Prompts

**Status:** Accepted

**Date:** 2026-12-24

**Supersedes:** the prompt-composition part of
[ADR 0003](0003-risk-based-opencode-reviews.md) — keep native Plan and Build
prompts and append shared blocks through a plugin context hook.

## Context

Shared instruction blocks reached agents through a plugin that pushed extra
system parts in the session `context` hook. Plan and Build kept OpenCode's
native prompt; custom agents already replaced it with their own `system`
prompt. Two problems surfaced on OpenCode 2.6:

- On the `claude-agent` provider no plugin block reached the model. The
  built-in Claude hook reads the system parts before later plugin hooks append
  to them, so Plan and Build got no research, scope, or planning rules there,
  and custom agents lost their shared blocks.
- For GPT models, OpenCode's model-specific prompts replace the shared harness
  prompt of agents without their own `system` prompt. Every GPT variant says not
  to spawn subagents unless the user or AGENTS.md asks, which overrides the
  injected research delegation rule; the GPT 6.2 prompt also tells the model to
  carry out a plan itself instead of handing it off. Apart from these
  conflicts, the GPT prompts mostly repeat the shared harness or guidance our
  blocks already give. Grok, the other common planning model, has no
  model-specific prompt.

Global AGENTS.md would satisfy the GPT exception but reaches every agent, so it
is not used for role-specific rules.

## Decision

- Compose every configured agent's `system` prompt at build time: the role
  prompt from `modules/apps/ai/opencode/agents/` followed by its routed blocks
  from `modules/apps/ai/opencode/prompts/`, in the order set in
  `modules/apps/ai/opencode/_prompts.nix`. This includes Plan and Build.
- Keep the agent IDs `plan` and `build`. Their built-in permissions, Plan-mode
  instructions, plan directory, and default-agent status come from OpenCode and
  are not overridden.
- Replace the upstream harness prompt with a short shared `harness` block in
  our own words, routed to every configured agent: harness messages, background
  results, parallel tool calls, and self-contained final answers.
- `explore` keeps OpenCode's own explore prompt.
- Remove the instruction plugin. A flake check verifies that each composed
  prompt contains exactly its routed blocks, once each, in order.

## Consequences

- The same prompt reaches the model on every provider, including
  `claude-agent`, where it arrives as the agent role.
- GPT's anti-delegation and persistence instructions no longer apply to our
  agents; research delegation and Plan hand-off follow our blocks.
- We give up OpenCode's model-specific prompt tuning and its tool-dependent
  guidance in the harness prompt. Tool descriptions still cover tool usage.
  Revisit if an upstream model prompt gains guidance we want, or if a plugin
  hook can reliably compose prompts on every provider.
- Upstream changes to the harness protocol, such as new message markup, must be
  reflected in the `harness` block by hand.
- The `claude-agent` hook ordering is an upstream issue worth reporting; this
  design does not depend on its fix.

## Verification

`nix flake check` runs the prompt composition check. Live checks on OpenCode
2.6.6 with a temporary configuration showed, for Plan, Build, and the
orchestrator: the composed prompt as the first system part on GPT and Grok
without the upstream GPT prompt, Plan-mode instructions still present, all
blocks visible on `claude-agent`, and Plan on GPT delegating multi-file research
to `explore` first.
