# Source playbooks

The why skill spawns one investigator per available evidence category, each reading a single source-specific playbook below. The playbooks are concrete examples for common MCPs. Adapt them for a different MCP in the same category.

| Category               | Playbook                                               | Tooling         |
| ---------------------- | ------------------------------------------------------ | --------------- |
| Source control history | [`code-archaeology.md`](./sources/code-archaeology.md) | git, `gh`, `tg` |
| Issue / ticket tracker | [`linear.md`](./sources/linear.md)                     | Linear          |
| Real-time team chat    | [`slack.md`](./sources/slack.md)                       | Slack           |

Cross-cutting:

- [`incident-postmortem.md`](./sources/incident-postmortem.md). Add this if the target code looks defensive (null checks, retry, timeout, rate limit, feature flag, egress guard, OOM handler).
