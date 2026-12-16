import { recognizeSource } from "./recognized";

export interface YouTubeChapter { startSeconds: number; endSeconds: number; title: string }
export interface YouTubeTime { durationSeconds: number; chapters: YouTubeChapter[] }

function wholeSeconds(value: unknown): number | undefined {
  if (typeof value !== "string" || value.length > 30) return;
  const match = /^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$/u.exec(value);
  if (!match) return;
  const n = Number(match[1] ?? 0) * 3600 + Number(match[2] ?? 0) * 60 + Number(match[3] ?? 0);
  return Number.isSafeInteger(n) && n > 0 ? n : undefined;
}

/** Use only creator description marker lists that satisfy YouTube's chapter constraints. */
export function creatorChapters(description: string, durationSeconds: number): YouTubeChapter[] {
  const markers = description.slice(0, 6000).split(/\r?\n/u).flatMap(line => {
    const match = /^\s*(?:(\d{1,3}):)?(\d{1,3}):([0-5]\d)\s+(?:[-–]\s+)?(.+?)\s*$/u.exec(line);
    if (!match || (match[1] && Number(match[2]) > 59)) return [];
    const startSeconds = Number(match[1] ?? 0) * 3600 + Number(match[2]) * 60 + Number(match[3]);
    const title = match[4].trim().slice(0, 150);
    return title ? [{ startSeconds, title }] : [];
  });
  if (markers.length < 3 || markers.length > 100 || markers[0].startSeconds !== 0) return [];
  const chapters = markers.map((marker, i) => ({
    ...marker, endSeconds: markers[i + 1]?.startSeconds ?? durationSeconds,
  }));
  return chapters.every(chapter => chapter.endSeconds <= durationSeconds &&
    chapter.endSeconds - chapter.startSeconds >= 10) ? chapters : [];
}

/** Optional official API. Never fetch a captured URL or follow redirects with the credential. */
export function youtubeVideoID(original: string): string | undefined {
  const source = recognizeSource(original);
  if (source?.sourceType !== "youtube_video") return;
  const id = new URL(source.canonicalUrl).searchParams.get("v");
  return id && /^[\w-]{11}$/u.test(id) ? id : undefined;
}

export async function fetchYouTubeTimes(
  originals: readonly string[], key = process.env.YOUTUBE_DATA_API_KEY, request = fetch,
): Promise<Map<string, YouTubeTime>> {
  const times = new Map<string, YouTubeTime>();
  if (!key) return times;
  const ids = [...new Set(originals.map(youtubeVideoID).filter(id => id !== undefined))].slice(0, 50);
  if (!ids.length) return times;
  const expected = new Set(ids);
  const endpoint = new URL("https://www.googleapis.com/youtube/v3/videos");
  endpoint.search = new URLSearchParams({
    id: ids.join(","), part: "contentDetails,snippet", fields: "items(id,contentDetails(duration),snippet(description))",
  }).toString();
  try {
    const response = await request(endpoint, {
      headers: { "x-goog-api-key": key }, redirect: "error", signal: AbortSignal.timeout(1800),
    });
    if (!response.ok || !response.body) return times;
    const reader = response.body.getReader();
    const decoder = new TextDecoder();
    let size = 0;
    let raw = "";
    try {
      for (;;) {
        const { value, done } = await reader.read();
        if (done) break;
        size += value.byteLength;
        if (size > 512_000) { await reader.cancel(); return times; }
        raw += decoder.decode(value, { stream: true });
      }
      raw += decoder.decode();
    } finally {
      reader.releaseLock();
    }
    const data = JSON.parse(raw);
    if (!Array.isArray(data?.items) || data.items.length > ids.length) return times;
    for (const item of data.items) {
      if (!expected.has(item?.id) || times.has(item.id)) continue;
      const durationSeconds = wholeSeconds(item.contentDetails?.duration);
      if (!durationSeconds) continue;
      const description = typeof item.snippet?.description === "string" ? item.snippet.description : "";
      times.set(item.id, { durationSeconds, chapters: creatorChapters(description, durationSeconds) });
    }
  } catch {
    return times;
  }
  return times;
}
