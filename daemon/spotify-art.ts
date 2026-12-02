const MAX_ART_BYTES = 512 * 1024;

export function isSpotifyArtworkUrl(value: unknown): value is string {
  return typeof value === "string" && /^https:\/\/i\.scdn\.co\/image\/[a-f0-9]{32,64}$/i.test(value);
}

export async function fetchSpotifyArtwork(url: string, signal: AbortSignal): Promise<string> {
  if (!isSpotifyArtworkUrl(url)) return "";
  const response = await fetch(url, { redirect: "error", signal: AbortSignal.any([signal, AbortSignal.timeout(8000)]) });
  const mime = response.headers.get("content-type")?.split(";")[0];
  if (!response.ok || !response.body || (mime !== "image/jpeg" && mime !== "image/png")
    || Number(response.headers.get("content-length")) > MAX_ART_BYTES) {
    await response.body?.cancel();
    return "";
  }

  const chunks: Buffer[] = [];
  let length = 0;
  for await (const chunk of response.body) {
    length += chunk.length;
    if (length > MAX_ART_BYTES) return "";
    chunks.push(Buffer.from(chunk));
  }
  return length ? `data:${mime};base64,${Buffer.concat(chunks).toString("base64")}` : "";
}
