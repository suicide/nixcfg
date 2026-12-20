import assert from "node:assert/strict"
import test from "node:test"

import {
  AGENT_INSTRUCTIONS,
  INSTRUCTIONS,
  applyAgentInstructions,
  appendInstructions,
  selectInstructions,
  type ContextPart,
  type Instruction,
} from "./instructions.ts"

const blocks = {
  shared: { text: "shared guidance" },
  technical: { text: "technical guidance" },
  product: { text: "product guidance" },
} as const satisfies Readonly<Record<string, Instruction>>

test("selects shared blocks for multiple agents in stable order", () => {
  const routing = {
    codereviewer: ["shared", "technical"],
    productreviewer: ["shared", "product"],
  }

  assert.deepEqual(
    selectInstructions("codereviewer", blocks, routing).map((block) => block.text),
    ["shared guidance", "technical guidance"],
  )
  assert.deepEqual(
    selectInstructions("productreviewer", blocks, routing).map((block) => block.text),
    ["shared guidance", "product guidance"],
  )
})

test("does not leak instructions to unconfigured or unknown agents", () => {
  const routing = { build: ["shared"] } as const

  assert.deepEqual(selectInstructions("plan", blocks, routing), [])
  assert.deepEqual(selectInstructions("unknown", blocks, routing), [])
})

test("rejects routing entries with missing instruction blocks", () => {
  const routing = { build: ["missing"] } as const

  assert.throws(
    () => selectInstructions("build", blocks, routing),
    /Unknown instruction block for agent build: missing/,
  )
})

test("appends once while preserving existing system content", () => {
  const system: ContextPart[] = [
    { type: "text", text: "native instructions" },
    { type: "text", text: "technical guidance" },
  ]

  appendInstructions(system, [blocks.technical, blocks.shared])
  appendInstructions(system, [blocks.technical, blocks.shared])

  assert.deepEqual(system, [
    { type: "text", text: "native instructions" },
    { type: "text", text: "technical guidance" },
    { type: "text", text: "shared guidance" },
  ])
})

test("prompt files load as rendered Markdown", () => {
  assert.match(INSTRUCTIONS["build-guidelines"].text, /^# Build Guidelines\n/)
  assert.match(INSTRUCTIONS["plan-guidelines"].text, /^# Planning Guidelines\n/)

  for (const instruction of Object.values(INSTRUCTIONS)) {
    assert.doesNotMatch(instruction.text, /\\`/)
  }
})

const expectedRouting = {
  build: ["local-safety", "engineering-principles", "implementation-method", "research", "build-guidelines", "communication"],
  plan: ["local-safety", "scope", "research", "plan-guidelines", "communication"],
  implementer: ["local-safety", "engineering-principles", "implementation-method"],
  "orchestrator-build": ["local-safety", "engineering-principles", "scope", "research", "review-policy", "communication"],
  executor: ["local-safety", "review-policy"],
  codereviewer: ["local-safety", "engineering-principles", "review-contract"],
  domainreviewer: ["local-safety", "review-contract"],
  productreviewer: ["local-safety", "review-contract"],
  documentation: ["local-safety"],
} as const

test("routes role-appropriate canonical blocks in stable order", () => {
  assert.deepEqual(AGENT_INSTRUCTIONS, expectedRouting)

  for (const [agent, ids] of Object.entries(expectedRouting)) {
    const system: ContextPart[] = [{ type: "text", text: "native instructions" }]
    applyAgentInstructions(agent, system)
    applyAgentInstructions(agent, system)
    assert.deepEqual(system.map((part) => part.text), [
      "native instructions",
      ...ids.map((id) => INSTRUCTIONS[id].text),
    ])
  }
})

test("routing has no duplicate blocks and only configured agents", () => {
  assert.deepEqual(Object.keys(AGENT_INSTRUCTIONS), Object.keys(expectedRouting))

  for (const ids of Object.values(AGENT_INSTRUCTIONS)) {
    assert.equal(new Set(ids).size, ids.length)
  }
})

test("agents without routing receive no instructions", () => {
  assert.deepEqual(applyAgentInstructionsToNewSystem("explore"), [])
  assert.deepEqual(applyAgentInstructionsToNewSystem("unknown"), [])
  assert.deepEqual(applyAgentInstructionsToNewSystem("compaction"), [])
})

test("native agents keep independent review explicit-only for every lens", () => {
  for (const id of ["build-guidelines", "plan-guidelines"] as const) {
    const text = INSTRUCTIONS[id].text
    assert.match(text, /Do not automatically invoke independent reviewers/)
    for (const reviewer of ["codereviewer", "domainreviewer", "productreviewer"]) {
      assert.ok(text.includes(`\`${reviewer}\``))
    }
    assert.match(text, /explicit.*(?:request|review)/i)
  }
})

test("reviewers receive the same verdict contract without implementation methods", () => {
  for (const agent of ["codereviewer", "domainreviewer", "productreviewer"]) {
    const texts = applyAgentInstructionsToNewSystem(agent).map((part) => part.text)
    assert.equal(texts.filter((text) => text === INSTRUCTIONS["review-contract"].text).length, 1)
    assert.ok(!texts.includes(INSTRUCTIONS["implementation-method"].text))
  }
  for (const verdict of ["PASS", "ADVISORY", "BLOCKED", "INSUFFICIENT_CONTEXT"]) {
    assert.ok(INSTRUCTIONS["review-contract"].text.includes(verdict))
  }
})

const ALL_AGENTS = Object.keys(expectedRouting)

function agentsReceiving(id: keyof typeof INSTRUCTIONS): string[] {
  const text = INSTRUCTIONS[id].text
  return ALL_AGENTS.filter((agent) =>
    applyAgentInstructionsToNewSystem(agent).some((part) => part.text === text),
  )
}

test("main agents favor explore for research; reviewers stay restrained", () => {
  assert.deepEqual(agentsReceiving("research"), ["build", "plan", "orchestrator-build"])
  const research = INSTRUCTIONS.research.text
  assert.match(research, /only when they are trivial/)
  assert.match(research, /Delegate any other research to `explore`/)
  assert.match(research, /several in parallel/)

  const contract = INSTRUCTIONS["review-contract"].text
  assert.match(contract, /Investigate small questions yourself/)
  assert.match(contract, /one focused `explore` delegation only/)
  assert.match(contract, /own the verdict/)
})

test("coordinators share the review policy; the executor gets no coding methods", () => {
  assert.deepEqual(agentsReceiving("review-policy"), ["orchestrator-build", "executor"])
  assert.ok(!agentsReceiving("implementation-method").includes("executor"))
  const policy = INSTRUCTIONS["review-policy"].text
  assert.match(policy, /two correction rounds after the initial attempt/)
  assert.match(policy, /do not reset the budget on redispatch/)
  assert.match(policy, /Only must-fix findings start a correction round/)
  assert.match(policy, /A skipped review is not a pass/)
})

test("user-facing primary agents communicate in plain language", () => {
  assert.deepEqual(agentsReceiving("communication"), ["build", "plan", "orchestrator-build"])
  assert.match(INSTRUCTIONS.communication.text, /plain language/)
})

test("planners propose a tight scope and end-to-end milestones", () => {
  assert.deepEqual(agentsReceiving("scope"), ["plan", "orchestrator-build"])
  const scope = INSTRUCTIONS.scope.text
  assert.match(scope, /input to cut down/)
  assert.match(scope, /\*\*Out of scope \(deferred\):\*\*/)
  assert.match(scope, /\*\*Run horizon:\*\*/)
  assert.match(scope, /Never plan or build inactive\s+groundwork/)
  assert.match(scope, /excluded by default/)
  assert.match(scope, /security or loss of funds or data/)
  assert.doesNotMatch(INSTRUCTIONS["plan-guidelines"].text, /`simple \| medium \| complex`/)
})

test("reviews weigh findings against scope and evidence", () => {
  const contract = INSTRUCTIONS["review-contract"].text
  assert.match(contract, /Deferred items are not gaps/)
  assert.match(contract, /cheapest adequate fix/)
  assert.match(contract, /removed or deferred/)
  assert.match(contract, /security or loss of funds or data/)
  assert.match(contract, /## Summary/)
})

test("every routed agent receives the ADR ownership rule once", () => {
  assert.deepEqual(agentsReceiving("local-safety"), ALL_AGENTS)
  assert.match(INSTRUCTIONS["local-safety"].text, /Only the primary agent creates or edits ADRs/)
})

function applyAgentInstructionsToNewSystem(agent: string): ContextPart[] {
  const system: ContextPart[] = []
  applyAgentInstructions(agent, system)
  return system
}
