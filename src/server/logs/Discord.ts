// Recovery-only replacement for the historical Discord notifier.
// Never embed webhook credentials in code or image layers.
import { request } from "https";
import { URL } from "url";

export async function sendDiscordMessage(content: string): Promise<void> {
  const configuredUrl = process.env.DISCORD_WEBHOOK_URL;
  if (!configuredUrl) return;

  try {
    const target = new URL(configuredUrl);
    if (
      target.protocol !== "https:" ||
      target.hostname !== "discord.com" ||
      target.username ||
      target.password ||
      (target.port && target.port !== "443") ||
      !target.pathname.startsWith("/api/webhooks/")
    ) {
      throw new Error("Invalid Discord webhook destination");
    }

    const payload = JSON.stringify({ content, username: "Mars Bot" });
    await new Promise<void>((resolve, reject) => {
      const req = request(target, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Content-Length": Buffer.byteLength(payload),
        },
      }, (res) => {
        res.resume();
        const status = res.statusCode || 0;
        if (status >= 200 && status < 300) {
          resolve();
        } else {
          reject(new Error("Discord returned a non-success status"));
        }
      });
      req.on("error", () => reject(new Error("Discord request failed")));
      req.setTimeout(5000, () => req.destroy(new Error("Discord request timed out")));
      req.end(payload);
    });
  } catch {
    // Don't log the URL, token, or notification contents.
    console.error("Discord notification failed");
  }
}
