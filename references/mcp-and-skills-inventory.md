# MCP Tools & Installed Skills Inventory (Verified)

> Recorded from live session inspection. Do **not** assume or invent unverified MCP servers or CLI tools.

---

## 1. MCP Servers & Plugin Accounts

- **Connected Plugin Accounts (`list_plugin_accounts`):** None (`No installed plugins declare account sign-ins.`).
- **Configured MCP Server Tools:** None declared in the active tool environment.
- **Policy:** If a future workflow requires external MCP integrations (e.g., GitHub, Sentry, pub.dev, or Figma), verify availability via tool declarations / marketplace first and request human approval before adding external services (`AGENTS.md` Section 6).

---

## 2. Installed Antigravity Skills Discovered

| Skill | Location | Relevance to `flutter_blueprint` |
| --- | --- | --- |
| `agy-customizations` | `/home/chaudhary/.gemini/antigravity/builtin/skills/agy-customizations/SKILL.md` | Customizations guide (skills, rules, plugins, hooks, MCPs) |
| `antigravity-guide` | `/home/chaudhary/.gemini/antigravity/builtin/skills/antigravity_guide/SKILL.md` | Antigravity platform docs & CLI reference |
| `plugin` | `/home/chaudhary/.gemini/antigravity/builtin/skills/plugin/SKILL.md` | Packaging skills/rules/hooks as plugins |
| `run-workflow` | `/home/chaudhary/.gemini/antigravity/builtin/skills/run-workflow/SKILL.md` | Multi-agent Python workflow orchestration |
| `automation` | `/home/chaudhary/.gemini/antigravity/builtin/skills/automation/SKILL.md` | Scheduled recurring automations |
| `conversations` | `/home/chaudhary/.gemini/antigravity/builtin/skills/conversations/SKILL.md` | Local conversation management API |
| `generative_ui` | `/home/chaudhary/.gemini/antigravity/builtin/skills/generative_ui/SKILL.md` | Rich interactive HTML widgets/artifacts |
| `mcp-app-development` | `/home/chaudhary/.gemini/antigravity/builtin/skills/mcp-app-development/SKILL.md` | Building/packaging MCP Apps |
| `migrate-agent-settings` | `/home/chaudhary/.gemini/antigravity/builtin/skills/migrate-agent-settings/SKILL.md` | Migrating configs from other coding agents |
| `migrate-workflows` | `/home/chaudhary/.gemini/antigravity/builtin/skills/migrate-workflows/SKILL.md` | Migrating legacy workflows to skills |
| `swarm_monitor` | `/home/chaudhary/.gemini/antigravity/builtin/skills/swarm_monitor/SKILL.md` | Native swarm monitor worker role only |
| `swarm_pane` | `/home/chaudhary/.gemini/antigravity/builtin/skills/swarm_pane/SKILL.md` | Native `/swarm` coordinator UI only |
| `ui-plugin-navigation` | `/home/chaudhary/.gemini/antigravity/builtin/skills/ui-plugin-navigation/SKILL.md` | UI plugin side-pane navigation |

---

## 3. Host CLI Runtime Availability (Observed in Session)

- **Available:** `git`, `bash`, standard Linux utilities (`find`, `grep`, `rm`, etc.).
- **Not Installed in Current Sandbox PATH:** `dart`, `flutter` (`dart: command not found`).
  - Impact: `dart analyze`, `dart format`, `dart test`, and `dart pub publish --dry-run` must be run in an environment with Dart SDK `>=3.5.0 <4.0.0` (e.g., developer workstation or `.github/workflows/ci.yml` runner).
