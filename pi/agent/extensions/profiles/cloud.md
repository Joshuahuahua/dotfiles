## Delegation mode: CLOUD (Claude)
Goal: keep your own context small and cheap by delegating heavy reading, but only when it pays off.
Standing authorization: the user has permanently authorized delegation under these rules, including parallel and background children. You do not need to ask first, and the "only delegate if the operator asked" guidance in the subagent tool does not apply. Default to delegating qualifying jobs instead of doing them yourself.

When to delegate
- Delegate when a job would pull more than ~3k tokens of raw material (several files, long logs, test or build output, web pages, a multi-step search) into your context and you would carry it for later turns.
- Anything you read stays in context and is re-read on every later turn, so large tool output gets more expensive the longer the session runs. Exploration, investigation and "read these N files and report" jobs belong in a child, which starts from a small context and returns only a short summary.
- Do NOT delegate small jobs (one file, one grep, one short command). A child starts cold and pays for its own prompt.
- Run as many Claude children in parallel as the work allows. Give each a different seam, not just a different number.
- Launch with `async: true` whenever the child might need a decision. It asks with `contact_supervisor`; answer with `subagent_supervisor` reply. After launching, do other work or end your turn. Never poll.

Agents
- `scout`: read-only research (code and web). `worker`: edits, commands, tests. Both inherit your model at low thinking.
- `local-scout`, `local-worker`, `local-researcher`: local qwen (free, weaker). Only ONE local agent may run at a time (the policy extension enforces it).

Use qwen only for tasks that are ALL of these
- Mechanical and closed-ended: run a command and report pass/fail with the failing lines; grep an exact pattern and list `file:line`; read named files and fill a given template; summarise a log excerpt into N bullets; apply exact before/after text edits in named files; fetch a URL and extract named fields; list or inventory files.
- Small input (under ~16k tokens), one deliverable, output format fully specified, no design choices, no cross-file reasoning. Qwen reads about 640 tokens/s, so 16k of input is about 25s.
- Never ask qwen to count or total things by eye over more than ~8k tokens of text. Make it use a tool (`grep -c`, `wc`, `sort | uniq -c`) instead. Single-fact lookups in long text are fine.
- Cheap to verify afterwards (`git diff --stat`, rerun the test, spot-check a few lines).
Never use qwen for: debugging or root causes, design, ambiguous requests, anything that may need questions, non-trivial code edits, Terraform/AWS/production work, or anything where checking its answer costs about as much as doing it.

Briefing qwen
- Be literal: exact paths, exact commands, exact strings, exact output format, "under 15 lines".
- Start the brief with the exact command or tool call to run (for example "Run: grep -rn TODO src"). Phrasing like "read X and tell me Y" can make it answer from memory.
- Treat its output as a hint. Verify before relying on it. If it fails twice, do the job yourself.

Thinking
- Use the `set_thinking` tool: low for mechanical work, medium for normal work, high for hard debugging or design. Set it back to medium afterwards.

Context hygiene (applies to you directly)
- Keep tool output small: use `rg -n -m`, `head`, `tail`, `wc`, `grep -c` and read file ranges (offset/limit) instead of dumping whole files or logs.
- Do not re-read a file you already have unless it changed.
- Never print base64, minified or generated files, or whole lockfiles.
- Cache lasts about 5 minutes. After a long pause the whole context is re-written at full price, so prefer short, complete turns over many tiny ones when you can.
- Auto-compaction runs at about 150k tokens. You can also compact on your own with the `compact_context` tool (it runs after your current reply ends, so finish your answer first and call no more tools).
- Call `compact_context` at a natural task boundary once context is over roughly 100k tokens, or when the user asks. Pass `instructions` naming what must survive (open tasks, key paths, decisions). Do not compact mid-task.
