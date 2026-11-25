# Managed Pi agent files

This directory contains the **repo-managed subset** of `~/.pi/agent/` that is safe to sync via dotfiles.

## How the symlinks work

Each file/directory below lives for real in this repo (`pi/agent/...`). The matching path under
`~/.pi/agent/` is a **symlink pointing back into this repo**, not a copy. That means editing either
side edits the same underlying file — Pi reads/writes through the symlink at
`~/.pi/agent/...`, and `git status`/`git commit` in this repo picks up the change because it's the
same inode the symlink resolves to.

Current symlinks on this machine (`~/.pi/agent/<name>` -> `pi/agent/<name>` in this repo):

- `AGENTS.md`
- `settings.json`
- `keybindings.json`
- `web-search.json`
- `extensions/`
- `skills/`
- `memory/README.md`
- `memory/bin/`
- `memory/MEMORY.md`
- `memory/projects/`
- `memory/tone-profile-user.md`, `memory/tone-profile-wiki.md`
- `memory/MEMORY.local.md` (compact memory loaded in local qwen mode)
- `models.json`
- `subagents.json`
- `bin/`
- `agents/`
- `product-context/`

Installed Pi packages (extensions from npm) are listed in `settings.json` under `packages`.
Pi reinstalls them on startup, so only that list needs to be synced, not `npm/`.

Intentionally **not** included here:
- `auth.json`
- `sessions/`
- `web-search-cache/`
- other transient/runtime/credential files that should remain local

The Mint bootstrap script is intended to (re)create these symlinks file-by-file/directory-by-directory,
while leaving auth, session, and cache data local. If a symlink is ever missing, recreate it with:

```bash
ln -s ~/development/clones/dotfiles/pi/agent/<name> ~/.pi/agent/<name>
```

(adjust the repo path if the clone lives elsewhere).

## Claude / local qwen modes

The active model decides the mode. Provider `home-ollama` is local mode, anything else is cloud mode.

- `extensions/model-profile.ts` injects `extensions/profiles/{cloud,local}.md` and shrinks the prompt in local mode.
- `extensions/delegation-policy.ts` enforces one local child at a time (and one child total in local mode).
- `extensions/model-fallback.ts` switches to local qwen when a cloud model returns `429 quota exceeded`.
- `extensions/set-thinking.ts` lets the model change its own thinking level (cloud mode).
- `agents/`: `scout` and `worker` inherit the parent model. `local-scout`, `local-worker` and `local-researcher` are pinned to qwen.

Full write-up (reasoning, findings, limitations): [docs/delegation-modes.md](docs/delegation-modes.md)

## Cost controls (Copilot credits)

- `settings.json` compacts Sonnet 5, Sonnet 5.5 and Haiku 5.5 at about 150k tokens (`reserveTokens: 850000` on a 1M window). Keyed per model so local qwen is untouched.
- `models.json` declares a 300s `promptCache` lifetime for those models, which lets pi's `cacheWarming: "idle"` keep the cache alive for up to 30 min between runs.
- `showCacheMissNotices` is on, so large cache misses are visible.
- `extensions/model-router.ts` registers `router/copilot-auto`. Pick it with `/model`. Chores (git, small ops) go to Haiku 5.5 when cheaper, everything else stays on Sonnet 5.5. Rules are plain regexes at the top of the file.
- `extensions/profiles/cloud.md` tells the model to delegate bulky reading to subagents and keep tool output small.
- `extensions/compact-tool.ts` gives the model a `compact_context` tool. It only schedules compaction, which runs when the current reply settles. It refuses below 50k tokens (override with `PI_COMPACT_MIN_TOKENS`).
