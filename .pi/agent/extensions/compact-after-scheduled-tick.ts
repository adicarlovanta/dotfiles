import { appendFileSync } from "node:fs";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Compacts the session once the agent settles after a run that a pi-scheduler
// trigger started, so each scheduled loop tick leaves a small context behind.
export default function compactAfterScheduledTick(pi: ExtensionAPI) {
	let tickRunning = false;
	const log = (msg: string) => appendFileSync("/tmp/compact-after-tick.log", `${new Date().toISOString()} ${msg}\n`);
	log("loaded");

	pi.on("before_agent_start", (event) => {
		log(`before_agent_start type=${event.messageType} customType=${event.message?.customType}`);
		if (event.messageType === "custom" && event.message?.customType === "scheduler-trigger") {
			tickRunning = true;
		}
	});

	pi.on("agent_settled", (event, ctx) => {
		log(`agent_settled tick=${tickRunning} aborted=${event.aborted}`);
		if (!tickRunning) return;
		tickRunning = false;
		if (event.aborted) return;
		ctx.compact({
			onComplete: () => log("compact complete"),
			onError: (error) => {
				log(`compact error ${error.message}`);
				if (ctx.hasUI) ctx.ui.notify(`Tick compaction failed: ${error.message}`, "error");
			},
		});
	});
}
