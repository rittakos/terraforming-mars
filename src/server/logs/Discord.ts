import axios from "axios";

// A Discord webhook URL-ed:
const WEBHOOK_URL = "https://discord.com/api/webhooks/1428394477013434398/rBdcbPaeaQ_-0Z1DKIMqwTP5fgYwhJQtKwkmyAE3TDruuMaff4v8aY_WZJLu3YV5S5RO";

// Az üzenetküldő függvény
export async function sendDiscordMessage(content: string) {
  try {
    await axios.post(WEBHOOK_URL, {
      content, // egyszerű szöveg
      username: "Mars Bot", // opcionális: feladó neve
      avatar_url: "https://i.imgur.com/AfFp7pu.png", // opcionális: avatar kép
    });
    console.log("✅ Discord message sent!");
  } catch (error) {
    console.error("❌ Error while sendig discord message:", error);
  }
}