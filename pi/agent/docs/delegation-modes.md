# Cloud / local delegation modes

Written 2026-11-24. Records why Pi is set up to run on Claude by default, fall back to a local qwen model, and delegate work to subagents.

## Use case

- Primary model is Claude Sonnet 5.5 via GitHub Copilot. Fallback is qwen3.6:35b-a3b on the home Ollama server (provider `home-ollama`).
- Two different situations need two different behaviours:
  - **Cloud mode (Claude primary):** save quota by keeping the main context small. Delegate heavy reading to subagents, in parallel. Use the free local qwen only for simple, explicit jobs.
  - **Local mode (qwen primary):** the model is slower and weaker, and the home PC can only run one qwen process. Keep the main context tiny and delegate one child at a time.
- Mode is decided by the active model: provider `home-ollama` means local, anything else means cloud.

## Drivers

- **Billing:** Copilot is token-based (AI credits, 1 credit = $0.01, monthly allowance resets 00:00 UTC on the 1st). Sonnet 5.5 costs $2.00 per million fresh input tokens, $0.10 cached input, $2.50 cache write, $10.00 output.
  - A stable parent context is cheap to re-read, so delegating small jobs costs more than it saves (a child starts cold).
  - Output and thinking tokens are the most expensive, hence default thinking `medium` and children at `low`.
- **Hardware:** RTX 4070 (12GB), 23GB RAM. One model loaded at a time. Server settings: context 65536, flash attention on, KV cache q8_0, `OLLAMA_NUM_PARALLEL=1`, `OLLAMA_MAX_LOADED_MODELS=1`, `OLLAMA_KEEP_ALIVE=30m`. These live in the systemd override on the home PC and are not tracked in this repo.
- **Quota error seen:** `Error: 429 quota exceeded`.

## How it works

| Piece | File | What it does |
|---|---|---|
| Defaults | `settings.json` | Claude Sonnet 5.5, thinking medium. Qwen compaction override (reserve 34000, keep 8000, so it compacts near 32k). `scout` and `worker` run at thinking low under `home-ollama`. |
| Qwen reasoning fix | `models.json` | `reasoning: true`, `off` mapped to `none`, `supportsReasoningEffort`. Without it Pi sent no reasoning setting at all. |
| Profiles | `extensions/profiles/{cloud,local}.md` | Delegation rules injected into the system prompt for each mode, with a standing authorization to delegate. |
| Prompt shaping | `extensions/model-profile.ts` | Injects the profile. In local mode it shortens skill descriptions and hides the web and full-transcript tools. |
| Policy | `extensions/delegation-policy.ts` | Cloud: at most ONE local qwen child at a time. Local: one child only, forced onto qwen, forced to run in the background, and the parent cannot use other tools while it runs. |
| Quota fallback | `extensions/model-fallback.ts` | On `429` plus `quota`, switches to qwen, sets thinking low, and continues the task. Stays on qwen until you switch back with `/model`. |
| Thinking tool | `extensions/set-thinking.ts` | Lets Claude set its own thinking level (cloud mode only). |
| Compact memory | `memory/MEMORY.local.md`, `persistent-memory.ts`, `conversation-summary.ts` | Local mode loads a small memory and a short summary instruction instead of the full ones. |
| Agents | `agents/` | `scout` and `worker` inherit the parent model. `local-scout` (read only), `local-worker` (edit, bash, all skills) and `local-researcher` (web) are pinned to qwen with short literal prompts. |
| Shared helper | `extensions/lib/mode.ts` | Mode detection and a count of running subagent runs (reads pi-subagents run files under `/tmp`). |

Rules in short:
- Delegate when a job would pull more than about 5k tokens of raw material into the main context. Do not delegate small jobs.
- Children that may need a decision run with `async: true`, ask via `contact_supervisor`, and the parent answers with `subagent_supervisor`. A blocking (`async: false`) child cannot ask questions.
- Qwen is for mechanical, closed-ended, easily verified jobs only. Its output is treated as a hint.

## Findings from testing (qwen side)

- Thinking `off` made qwen answer from memory or print tool calls as text on "read X and tell me Y" prompts (0 of 4 correct). Thinking `low` got 4 of 4. So local agents use `low`. Literal "Run: ..." briefs worked at either level.
- Looking up one fact in long text works up to about 39k tokens. Counting by eye fails above about 10k tokens, so counting must use tools.
- Input past the 65k window is silently cut to about 32k by Ollama.
- Prompt reading speed is about 640 tokens per second. Summarizing 29k tokens took about 52s and 54k took about 93s, which is why compaction triggers near 32k.
- Model memory stayed at 8.9GB whether the context held 15k or 54k tokens, so a big context costs time, not RAM.
- Shortening skill descriptions to 70 characters still picked the right skill 15 of 15 times.
- Prompt size in local mode went from about 31.6KB system prompt plus 16.5KB tool definitions to about 15KB plus 11KB.

## Limitations and open points

- Tuned numbers are starting values: compaction (34000/8000), the 5k delegation threshold, the 16k and 8k qwen limits, the 15-line output cap. Revisit after real use.
- The 5k threshold comes from price maths, not measured usage. Check real Copilot usage before changing it.
- Whether Claude actually delegates as often as intended has not been measured.
- Switching to qwen by hand with `/model` keeps the current thinking level. Only the automatic fallback sets it to low.
- The local policy depends on pi-subagents run files in `/tmp/pi-subagents-uid-<uid>/async-subagent-runs/`. A change to that format would break the one-at-a-time check.
- A qwen parent may still try to poll while its child runs. The block message stops the tool call, but it wastes a turn.
- The Ollama server settings above are documented here only, not versioned.

## Changing things

- Switch the default model or thinking level: `settings.json`.
- Change delegation rules: edit `extensions/profiles/*.md` (reload the session to apply).
- Change which model counts as local: `extensions/lib/mode.ts` (`LOCAL_PROVIDER`, `LOCAL_MODEL_ID`).
- Loosen or tighten the child limits: `extensions/delegation-policy.ts`.
- Add a local agent: copy one of `agents/local-*.md`, keep the explicit prompt and `contact_supervisor` rule.
