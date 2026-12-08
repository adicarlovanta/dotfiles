import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

type ThinkingLevel = ReturnType<ExtensionAPI["getThinkingLevel"]>;

type PendingModelSettings = {
	model?: { provider: string; id: string };
	thinkingLevel: ThinkingLevel;
};

let pendingModelSettings: PendingModelSettings | undefined;

export default function clearExtension(pi: ExtensionAPI) {
	pi.on("session_start", async (event, ctx) => {
		if (event.reason !== "new" || !pendingModelSettings) return;
		const settings = pendingModelSettings;
		pendingModelSettings = undefined;

		if (settings.model) {
			const isSameModel =
				ctx.model?.provider === settings.model.provider &&
				ctx.model?.id === settings.model.id;
			if (!isSameModel) {
				const model = ctx.modelRegistry.find(settings.model.provider, settings.model.id);
				if (model) {
					await pi.setModel(model);
				}
			}
		}

		if (pi.getThinkingLevel() !== settings.thinkingLevel) {
			pi.setThinkingLevel(settings.thinkingLevel);
		}
	});

	pi.registerCommand("clear", {
		description: "Clear conversation history and start a new session",
		handler: async (_args, ctx) => {
			pendingModelSettings = {
				model: ctx.model ? { provider: ctx.model.provider, id: ctx.model.id } : undefined,
				thinkingLevel: pi.getThinkingLevel(),
			};

			try {
				const result = await ctx.newSession({
					withSession: async (newCtx) => {
						newCtx.ui.notify("New session started", "info");
					},
				});
				if (result.cancelled) {
					pendingModelSettings = undefined;
				}
			} catch (error) {
				pendingModelSettings = undefined;
				throw error;
			}
		},
	});
}
