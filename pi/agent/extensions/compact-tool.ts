import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

/** Below this the context is already cheap, so compacting would cost more than it saves. */
const MIN_TOKENS = Number(process.env.PI_COMPACT_MIN_TOKENS ?? 50_000);

/**
 * Lets the model compact the session at will.
 * The tool only schedules the compaction. It runs once the current run has settled, so it never
 * interrupts an in-flight turn or its tool calls.
 */
export default function compactTool(pi: ExtensionAPI) {
	let pending: { instructions?: string } | undefined;

	pi.registerTool({
		name: "compact_context",
		label: "Compact Context",
		description:
			"Summarise older conversation history to shrink the context. Use at a natural task boundary when context is large (roughly >100k tokens), or when asked. It runs after your current reply ends, so finish your answer first.",
		promptSnippet: "Compact the session context at a task boundary (runs after this turn).",
		parameters: Type.Object({
			instructions: Type.Optional(
				Type.String({ description: "What the summary must preserve, for example open tasks, key paths, decisions." }),
			),
		}),
		async execute(_toolCallId, params, _signal, _onUpdate, ctx) {
			const tokens = ctx.getContextUsage()?.tokens ?? null;
			if (tokens !== null && tokens < MIN_TOKENS) {
				return {
					content: [{ type: "text", text: `Context is only ~${Math.round(tokens / 1000)}k tokens. Not worth compacting (minimum ${Math.round(MIN_TOKENS / 1000)}k).` }],
					details: {},
				};
			}
			pending = { instructions: params.instructions };
			return {
				content: [{ type: "text", text: "Compaction scheduled. It will run when this reply ends. Finish your answer now and do not call more tools." }],
				details: { tokens },
			};
		},
	});

	pi.on("agent_settled", async (_event: any, ctx: any) => {
		const job = pending;
		if (!job) return;
		pending = undefined;
		ctx.compact({
			customInstructions: job.instructions,
			onComplete: () => ctx.ui.notify("Context compacted.", "info"),
			onError: (error: Error) => ctx.ui.notify(`Compaction failed: ${error.message}`, "error"),
		});
	});
}
