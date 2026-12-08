import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function clearExtension(pi: ExtensionAPI) {
	pi.registerCommand("clear", {
		description: "Clear conversation history and start a new session",
		handler: async (_args, ctx) => {
			await ctx.newSession({
				withSession: async (newCtx) => {
					newCtx.ui.notify("New session started", "info");
				},
			});
		},
	});
}
