# Build-time composition of agent system prompts.
#
# Each agent file in ./agents holds frontmatter and a short role prompt. The
# routed blocks from ./prompts are appended to the role prompt, so the whole
# text becomes the agent's `system` prompt. This replaces OpenCode's harness
# and model-specific prompts for these agents on every provider; see ADR 0006.
{lib}: let
  readTrimmed = path: lib.trim (builtins.readFile path);
in rec {
  # Agent ID -> ordered instruction blocks. Every configured agent needs an
  # entry here and a role file in ./agents; explore keeps its upstream prompt.
  routing = {
    build = ["harness" "local-safety" "engineering-principles" "implementation-method" "research" "build-guidelines" "communication"];
    plan = ["harness" "local-safety" "scope" "research" "plan-guidelines" "communication"];
    implementer = ["harness" "local-safety" "engineering-principles" "implementation-method"];
    orchestrator-build = ["harness" "local-safety" "engineering-principles" "scope" "research" "review-policy" "communication"];
    executor = ["harness" "local-safety" "review-policy"];
    codereviewer = ["harness" "local-safety" "engineering-principles" "review-contract"];
    domainreviewer = ["harness" "local-safety" "review-contract"];
    productreviewer = ["harness" "local-safety" "review-contract"];
    documentation = ["harness" "local-safety"];
  };

  blockNames = map (lib.removeSuffix ".md") (builtins.attrNames (builtins.readDir ./prompts));

  block = name: readTrimmed (./prompts + "/${name}.md");

  compose = name:
    lib.concatStringsSep "\n\n" (
      [(readTrimmed (./agents + "/${name}.md"))] ++ map block routing.${name}
    )
    + "\n";

  agents = lib.genAttrs (builtins.attrNames routing) compose;
}
