import type { Message } from "@earendil-works/pi-ai";
import type { ExtensionAPI, ModelRoute, ModelRouteRequest } from "@earendil-works/pi-coding-agent";

/**
 * Rules-based router: one selectable model (`router/copilot-auto`) that sends chores to Haiku
 * and everything else to Sonnet, in the same conversation.
 *
 * No classifier model is involved. Only prompts that clearly look like chores (git, acks, small
 * ops) can go to Haiku. Anything unrecognised stays on Sonnet.
 *
 * Cache rules (switching models loses that model's prompt cache):
 * - Tool follow-ups, retries and compaction summaries stay on the model that handled the turn.
 * - Short acks ("yes please") stay on whatever model is already working.
 * - A chore only goes to Haiku when the estimated cost is lower, using each model's price table,
 *   the current context size and whether that model's cache is still warm (about 5 min).
 *
 * Usage: /model router/copilot-auto (not the default model on purpose).
 */

const PROVIDER = "github-copilot";
const HEAVY = "claude-sonnet-5.5";
const LIGHT = "claude-haiku-5.5";
const CACHE_TTL_MS = 270_000;

/** Words that mean real work, even when a chore word is present ("fix it and commit"). */
const HEAVY_RE =
	/\b(fix|bug|debug|implement|add|create|build|refactor|rewrite|write|design|architect\w*|investigate|analy[sz]e|review|migrate|optimi[sz]e|change|update|make|instead|rename|why|how (do|does|would|should)|explain|plan|test|error|fail\w*|broken|doesn'?t work|not working)\b/i;

/** Clear git chores. */
const GIT_RE = /\b(commit|commits|amend|push|stash|squash|cherry-?pick|git (status|diff|log|add|checkout|branch|stash|pull|fetch)|switch to (the )?branch|checkout)\b/i;

/** Small mechanical ops and skill triggers. */
const OPS_RE =
	/\b(run (the )?(tests?|lint|linter|formatter|build|typecheck)|print (a |the |my )?(standup|todo|note)|standup|lemme know|let me know|notify me|remove todo|tick off|mark (it )?done|turn (them |it )?(all )?(on|off)|delete (it|that|this|them)|what'?s the status|status update|give me a status|pause)\b/i;

/** Short acknowledgements and steering. Stay on the current model. */
const ACK_RE =
	/^\s*(yes|yeah|yep|yup|ok|okay|sure|go on|go ahead|do it|please|thanks|thank you|continue|proceed|perfect|nice|great|looks good|lgtm|stop|wait|no|nope|try (option )?\d|option \d|sounds good)\b/i;

export type Kind = "heavy" | "chore" | "ack";

export function classify(text: string): { kind: Kind; git: boolean } {
	const t = text.trim();
	if (!t) return { kind: "heavy", git: false };
	if (t.length <= 30 && ACK_RE.test(t) && !HEAVY_RE.test(t)) return { kind: "ack", git: false };
	if (t.length > 400 || t.includes("```") || HEAVY_RE.test(t)) return { kind: "heavy", git: false };
	const git = GIT_RE.test(t);
	if (git || OPS_RE.test(t)) return { kind: "chore", git };
	return { kind: "heavy", git: false };
}

type Rates = { cacheRead: number; cacheWrite: number };

function ratesFor(model: any, ctxTokens: number): Rates {
	const base = model?.cost ?? { cacheRead: 0, cacheWrite: 0 };
	let r: any = base;
	for (const tier of base.tiers ?? []) {
		if (ctxTokens > tier.inputTokensAbove && (r === base || tier.inputTokensAbove > r.inputTokensAbove)) r = tier;
	}
	return { cacheRead: r.cacheRead ?? base.cacheRead ?? 0, cacheWrite: r.cacheWrite ?? base.cacheWrite ?? 0 };
}

function lastUserText(messages: readonly Message[]): string {
	const content = messages.filter((m) => m.role === "user").at(-1)?.content ?? "";
	if (typeof content === "string") return content;
	return content.flatMap((b: any) => (b.type === "text" ? [b.text] : [])).join("\n");
}

function contextTokens(messages: readonly Message[]): number {
	const last: any = messages.filter((m) => m.role === "assistant" && (m as any).usage).at(-1);
	const u = last?.usage;
	return u ? (u.input ?? 0) + (u.cacheRead ?? 0) + (u.cacheWrite ?? 0) : 0;
}

function isWarm(messages: readonly Message[], modelId: string, now: number): boolean {
	const last: any = messages.filter((m: any) => m.role === "assistant" && m.model === modelId).at(-1);
	return !!last && typeof last.timestamp === "number" && now - last.timestamp < CACHE_TTL_MS;
}

/** Estimated cost (USD) of the next `turns` turns on a model, counting only context handling. */
export function estimate(model: any, ctx: number, warm: boolean, turns: number): number {
	const r = ratesFor(model, ctx);
	return (ctx * ((warm ? r.cacheRead : r.cacheWrite) + (turns - 1) * r.cacheRead)) / 1e6;
}

export default function modelRouter(pi: ExtensionAPI) {
	pi.registerVirtualModel({
		provider: "router",
		id: "copilot-auto",
		name: "Auto (Sonnet/Haiku rules)",
		thinkingLevels: ["low", "medium", "high"],
		contextWindow: 1_000_000,
		maxTokens: 128_000,
		route(request: ModelRouteRequest, ctx): ModelRoute {
			const heavy = ctx.modelRegistry.find(PROVIDER, HEAVY);
			const light = ctx.modelRegistry.find(PROVIDER, LIGHT);
			if (!heavy || !light) throw new Error(`router needs ${PROVIDER}/${HEAVY} and ${PROVIDER}/${LIGHT}`);
			const level = request.thinkingLevel;
			const keep = request.failed ?? request.previous;

			// Follow-ups, retries and compaction summaries stay on the same model to keep its cache.
			if (request.reason !== "user") {
				return keep ? { model: keep.model, thinkingLevel: keep.thinkingLevel ?? level } : { model: heavy, thinkingLevel: level };
			}

			const { kind, git } = classify(lastUserText(request.messages));
			if (kind === "heavy") return { model: heavy, thinkingLevel: level };
			if (kind === "ack") {
				return keep ? { model: keep.model, thinkingLevel: keep.thinkingLevel ?? level } : { model: heavy, thinkingLevel: level };
			}

			// Chore: use Haiku only if it is cheaper given context size and cache warmth.
			const now = Date.now();
			// Before the first response the system prompt and tools are still about 30k tokens.
			const tokens = Math.max(contextTokens(request.messages), 30_000);
			const turns = git ? 5 : 2;
			const costHeavy = estimate(heavy, tokens, isWarm(request.messages, HEAVY, now), turns);
			const costLight = estimate(light, tokens, isWarm(request.messages, LIGHT, now), turns);
			const onLight = keep?.model.id === LIGHT;
			// Slight bias to stay put, since flipping back later can cost a cache write.
			const pickLight = onLight ? costLight <= costHeavy * 1.5 : costLight < costHeavy * 0.8;
			return { model: pickLight ? light : heavy, thinkingLevel: pickLight ? "low" : level };
		},
	});
}
