import { execFile, spawn } from "node:child_process";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const SOUND = "/usr/share/sounds/freedesktop/stereo/complete.oga";

/**
 * Plays a chime when the top-level agent finishes a response and you are not looking at its tmux pane.
 * "Looking" means the session is attached, this window is active, this pane is active, and no other pane is zoomed over it.
 * Subagent children run without a UI, so they are skipped.
 * Outside tmux nothing plays.
 */
export default function tmuxChime(pi: ExtensionAPI) {
	pi.on("agent_end", async (_event: any, ctx: any) => {
		const pane = process.env.TMUX_PANE;
		if (!pane || !ctx.hasUI) return;

		const fmt = "#{session_attached} #{window_active} #{pane_active}";
		execFile("tmux", ["display-message", "-p", "-t", pane, fmt], (err, stdout) => {
			if (err) return;
			const [attached, windowActive, paneActive] = stdout.trim().split(" ");
			const visible = Number(attached) > 0 && windowActive === "1" && paneActive === "1";
			if (visible) return;
			const p = spawn("paplay", [SOUND], { stdio: "ignore", detached: true });
			p.on("error", () => {});
			p.unref();
		});
	});
}
