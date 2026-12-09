import { describe, expect, it, vi } from "vitest";
import { creatorChapters, fetchYouTubeTimes, youtubeVideoID } from "./youtube-time";

const id = "qEA2QjU7l2k";
const original = `https://youtu.be/${id}`;
const markers = "00:00 Intro\n03:00 Main topic\n08:00 Example";

describe("official YouTube time metadata", () => {
  it("batches unique approved IDs and keeps only source-provided duration and chapters", async () => {
    const request = vi.fn<typeof fetch>().mockResolvedValue(Response.json({ items: [{
      id, contentDetails: { duration: "PT14M28S" }, snippet: { description: markers },
    }] }));
    const times = await fetchYouTubeTimes([original, original, "https://youtube.com.evil.test/watch?v=" + id], "example-key", request);
    expect(request).toHaveBeenCalledTimes(1);
    const [url, options] = request.mock.calls[0];
    expect(String(url)).toMatch(/^https:\/\/www.googleapis.com\/youtube\/v3\/videos\?/u);
    expect(new URL(String(url)).searchParams.get("id")).toBe(id);
    expect(String(url)).not.toContain("example-key");
    expect(options?.redirect).toBe("error");
    expect(times.get(id)).toEqual({ durationSeconds: 868, chapters: [
      { startSeconds: 0, endSeconds: 180, title: "Intro" },
      { startSeconds: 180, endSeconds: 480, title: "Main topic" },
      { startSeconds: 480, endSeconds: 868, title: "Example" },
    ] });
  });

  it("leaves unconfigured or unavailable metadata unknown and does not fetch attacker destinations", async () => {
    const request = vi.fn<typeof fetch>().mockRejectedValue(new Error("offline"));
    expect(await fetchYouTubeTimes([original], "", request)).toEqual(new Map());
    expect(youtubeVideoID("https://youtube.com.evil.test/watch?v=" + id)).toBeUndefined();
    expect(request).not.toHaveBeenCalled();
    expect(await fetchYouTubeTimes([original], "example-key", request)).toEqual(new Map());
  });

  it("does not turn incomplete, unsorted, or out-of-bounds timestamps into chapters", () => {
    expect(creatorChapters("02:00 One\n03:00 Two\n04:00 Three", 868)).toEqual([]);
    expect(creatorChapters("00:00 One\n03:00 Two\n02:00 Three", 868)).toEqual([]);
    expect(creatorChapters("00:00 One\n03:00 Two\n15:00 Three", 868)).toEqual([]);
  });
});
