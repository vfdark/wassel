import { createServer } from "node:http";

const apiKey = process.env.ELEVENLABS_API_KEY;
if (!apiKey) {
  console.error("Set ELEVENLABS_API_KEY in the server environment.");
  process.exit(1);
}

// Hamid - Friendly, Natural and Positive, from the ElevenLabs Arabic demo.
const voiceID = "A9ATTqUUQ6GHu0coCz8t";
const speechURL = `https://api.elevenlabs.io/v1/text-to-speech/${voiceID}?output_format=mp3_44100_128`;

function reject(response, status) {
  response.writeHead(status, { "Cache-Control": "no-store" });
  response.end();
}

const server = createServer(async (request, response) => {
  if (request.method !== "POST" || request.url !== "/speech") {
    return reject(response, 404);
  }
  if (request.headers["content-type"]?.split(";")[0].trim() !== "application/json") {
    return reject(response, 415);
  }

  const chunks = [];
  let length = 0;
  let input;
  try {
    for await (const chunk of request.iterator({ destroyOnReturn: false })) {
      length += chunk.length;
      if (length > 4096) return reject(response, 413);
      chunks.push(chunk);
    }
    input = JSON.parse(Buffer.concat(chunks).toString("utf8"));
  } catch {
    return reject(response, 400);
  }

  const text = typeof input?.text === "string" ? input.text.trim() : "";
  if (!text || Array.from(text).length > 500) return reject(response, 400);

  const disconnect = new AbortController();
  response.once("close", () => disconnect.abort());
  try {
    const audio = await fetch(speechURL, {
      method: "POST",
      headers: { "xi-api-key": apiKey, "Content-Type": "application/json" },
      body: JSON.stringify({ text, model_id: "eleven_flash_v2_5", language_code: "ar" }),
      signal: AbortSignal.any([disconnect.signal, AbortSignal.timeout(7000)]),
    });
    if (!audio.ok || audio.headers.get("content-type")?.split(";")[0] !== "audio/mpeg") {
      return reject(response, 502);
    }
    const mp3 = Buffer.from(await audio.arrayBuffer());
    response.writeHead(200, { "Content-Type": "audio/mpeg", "Cache-Control": "no-store" });
    response.end(mp3);
  } catch {
    if (!response.destroyed) reject(response, 502);
  }
});

// Local preview. For distribution, put the service behind a protected HTTPS endpoint.
server.listen(Number(process.env.PORT || 8787), "127.0.0.1");
