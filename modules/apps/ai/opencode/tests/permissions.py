"""Check evaluated OpenCode settings from stdin without executing shell commands.

The matcher models documented V2 wildcards; runtime scanner/config-loading checks
are separate. Pass `nix eval --json ...programs.opencode.settings` on stdin.
"""

import json
import re
import sys
import unittest

CONFIG = json.load(sys.stdin)
BASE = [
    {"action": "*", "resource": "*", "effect": "allow"},
    {"action": "read", "resource": "*.env", "effect": "ask"},
    {"action": "read", "resource": "*.env.*", "effect": "ask"},
    {"action": "read", "resource": "*.env.example", "effect": "allow"},
]
EXPLORE = [
    {"action": "*", "resource": "*", "effect": "deny"},
    *[
        {"action": action, "resource": "*", "effect": "allow"}
        for action in (
            "shell",
            "read",
            "glob",
            "grep",
            "webfetch",
            "websearch",
            "external_directory",
        )
    ],
    *BASE[1:],
    {"action": "subagent", "resource": "*", "effect": "deny"},
]
REVIEWERS = ("codereviewer", "domainreviewer", "productreviewer")
NON_EDITING = ("explore", *REVIEWERS)
EXPLORE_ONLY = (*REVIEWERS, "implementer", "documentation")
EXECUTOR_TARGETS = ("implementer", *REVIEWERS, "explore")
OTHER_TARGETS = (
    "executor",
    "orchestrator-build",
    "general",
    "build",
    "plan",
    "unknown",
    "explore/unknown",
)


def matches(pattern, value):
    """V2 whole-value wildcards, including the optional trailing argument list."""
    optional_args = pattern.endswith(" *")
    if optional_args:
        pattern = pattern[:-2]
    pattern = re.escape(pattern).replace(r"\*", ".*").replace(r"\?", ".")
    if optional_args:
        pattern += "(?: .*)?"
    return re.fullmatch(pattern, value, re.DOTALL) is not None


def effect(rules, action, resource):
    result = "ask"
    for rule in rules:
        if matches(rule["action"], action) and matches(rule["resource"], resource):
            result = rule["effect"]
    return result


class Permissions(unittest.TestCase):
    def rules(self, agent):
        return (
            BASE
            + (EXPLORE if agent == "explore" else [])
            + CONFIG["permissions"]
            + CONFIG["agents"].get(agent, {}).get("permissions", [])
        )

    def assert_shell(self, commands, expected):
        for agent in (
            "build",
            "plan",
            "explore",
            "general",
            "implementer",
            "orchestrator-build",
            *REVIEWERS,
            "documentation",
        ):
            for command in commands:
                with self.subTest(agent=agent, command=command):
                    self.assertEqual(
                        effect(self.rules(agent), "shell", command), expected
                    )

    def test_routine_work(self):
        self.assert_shell(
            [
                "ls",
                "rg pattern .",
                "awk '{print $1}' input",
                "wc -l input",
                "git show HEAD",
                "git -C package diff",
                "cargo test -p example",
                "cargo clippy --all-targets -- -D warnings",
                "direnv exec . cargo test",
                "nix develop -c cargo test",
                "npm test",
                "pnpm build",
                "go test ./...",
                "mvn test",
                "./gradlew test",
                "helm template example .",
                "helm list",
                "kubectl get pods",
                "kubectl --context example logs pod/example",
                "kubectl rollout status deployment/example",
                "gh issue view 4",
                "gh api repos/example/project/issues",
            ],
            "allow",
        )

    def test_high_impact_guardrails(self):
        self.assert_shell(
            [
                "sudo",
                "sudo -u root id",
                "doas id",
                "git push",
                "git push origin main",
                "git -C package push origin main",
                "git -c example=value reset --hard HEAD",
                "git clean -fd",
                "gh pr merge 1",
                "gh --repo example/project pr merge 1",
                "gh repo delete example/project",
                "gh --repo example/project repo delete",
                "kubectl apply -f example.yaml",
                "kubectl create namespace example",
                "kubectl --context example delete pod example",
                "kubectl replace -f example.yaml",
                "kubectl patch deployment example",
                "kubectl edit deployment example",
                "kubectl scale deployment example --replicas=0",
                "kubectl rollout restart deployment/example",
                "kubectl rollout undo deployment/example",
                "helm install example .",
                "helm --kube-context example upgrade example .",
                "helm uninstall example",
                "helm rollback example 1",
            ],
            "ask",
        )

    def test_known_matching_limits(self):
        # Deliberate guardrail gaps, not claims of security containment.
        self.assert_shell(
            [
                "direnv exec . git push",
                "bash -c 'git push'",
                "GIT_TERMINAL_PROMPT=0 git push",
                "KUBECONFIG=example kubectl delete pod example",
                "gh api --method DELETE example",
            ],
            "allow",
        )
        # Middle wildcards also catch matching text in unrelated arguments.
        self.assert_shell(["git stash push -m example", "git log --grep=push"], "ask")

    def test_boundaries(self):
        for agent in ("build", *NON_EDITING, "implementer", "documentation", "executor"):
            for action, resource, expected in [
                ("external_directory", "/nix/store/*", "allow"),
                ("external_directory", "/nix/store/example-source/*", "allow"),
                ("external_directory", "/nix/store-other/*", "ask"),
                ("external_directory", "/outside/*", "ask"),
                ("read", "/nix/store", "allow"),
                ("read", "/nix/store/example-source/.env", "allow"),
                ("edit", "/nix/store", "deny"),
                ("edit", "/nix/store/example-source/default.nix", "deny"),
                ("read", "project/.env", "ask"),
                ("read", "project/.env.example", "allow"),
            ]:
                with self.subTest(agent=agent, action=action, resource=resource):
                    self.assertEqual(
                        effect(self.rules(agent), action, resource), expected
                    )

    def test_non_editing_agents(self):
        for agent in NON_EDITING:
            self.assertIn("permissions", CONFIG["agents"][agent])
            rules = self.rules(agent)
            with self.subTest(agent=agent, action="edit"):
                self.assertEqual(effect(rules, "edit", "project/file"), "deny")
            for action in (
                "execute",
                "question",
                "skill",
                "unknown_tool",
                "grep_app_searchGitHub",
                "opencode_read_mcp_resource",
                "read",
                "glob",
                "grep",
                "webfetch",
                "websearch",
            ):
                with self.subTest(agent=agent, action=action):
                    self.assertEqual(effect(rules, action, "example"), "allow")

    def test_nested_delegation(self):
        # orchestrator-build -> executor -> implementer/reviewer -> explore
        self.assertEqual(CONFIG["experimental"]["subagent_depth"], 3)
        orchestrator = self.rules("orchestrator-build")
        for target in ("executor", *EXECUTOR_TARGETS, "documentation"):
            with self.subTest(parent="orchestrator-build", target=target):
                self.assertEqual(effect(orchestrator, "subagent", target), "allow")
        for target in EXECUTOR_TARGETS:
            with self.subTest(parent="executor", target=target):
                self.assertEqual(
                    effect(self.rules("executor"), "subagent", target), "allow"
                )
        for agent in EXPLORE_ONLY:
            with self.subTest(parent=agent, target="explore"):
                self.assertEqual(
                    effect(self.rules(agent), "subagent", "explore"), "allow"
                )

    def test_worker_delegation_is_research_only(self):
        for agent in EXPLORE_ONLY:
            self.assertIn("permissions", CONFIG["agents"][agent])
            for target in (
                "implementer",
                *REVIEWERS,
                "documentation",
                *OTHER_TARGETS,
            ):
                with self.subTest(agent=agent, target=target):
                    self.assertEqual(
                        effect(self.rules(agent), "subagent", target), "deny"
                    )

    def test_executor_cannot_recurse_or_escalate(self):
        rules = self.rules("executor")
        for target in ("documentation", *OTHER_TARGETS):
            with self.subTest(target=target):
                self.assertEqual(effect(rules, "subagent", target), "deny")

    def test_executor_coordinates_without_acting(self):
        rules = self.rules("executor")
        for action, resource in [
            ("edit", "project/file"),
            ("shell", "ls"),
            ("shell", "git diff"),
            ("shell", "nix flake check"),
            ("shell", "git push"),
            ("execute", "*"),
            ("question", "*"),
            ("skill", "long-running-work"),
            ("webfetch", "https://example.com"),
            ("websearch", "example"),
            ("generate_image", "example/model"),
            ("grep_app_searchGitHub", "*"),
            ("opencode_read_mcp_resource", "example:uri"),
            ("unknown_tool", "example"),
        ]:
            with self.subTest(action=action, resource=resource):
                self.assertEqual(effect(rules, action, resource), "deny")
        for action in ("read", "glob", "grep"):
            with self.subTest(action=action):
                self.assertEqual(effect(rules, action, "plan.md"), "allow")

    def test_explore_is_a_leaf(self):
        for target in (
            "explore",
            *REVIEWERS,
            "implementer",
            "executor",
            "orchestrator-build",
            "general",
            "documentation",
            "unknown",
        ):
            with self.subTest(target=target):
                self.assertEqual(
                    effect(self.rules("explore"), "subagent", target), "deny"
                )

    def test_shared_shell_order(self):
        shared = [r for r in CONFIG["permissions"] if r["action"] == "shell"]
        for agent in NON_EDITING:
            rules = [
                r
                for r in CONFIG["agents"][agent]["permissions"]
                if r["action"] == "shell"
            ]
            self.assertEqual(shared, rules)
        self.assertEqual(
            shared[0], {"action": "shell", "resource": "*", "effect": "allow"}
        )
        self.assertTrue(all(r["effect"] == "ask" for r in shared[1:]))


if __name__ == "__main__":
    unittest.main()
