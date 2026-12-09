import Foundation
import Testing

@testable import LaterKit

struct SavedYouTubeTests {
  let id = "qEA2QjU7l2k"

  @Test func wholeVideoFitsFifteenMinutesAndUsesOriginalVideoID() {
    let video = SavedYouTube(
      id: id, thumbnailUrl: "", time: .init(durationSeconds: 868, chapters: []))
    #expect(video.fit(minutes: 5) == nil)
    #expect(video.fit(minutes: 15)?.seconds == 868)
    #expect(video.fit(minutes: 15)?.chapter == nil)
    #expect(video.fit(minutes: 15)?.url.absoluteString == "https://www.youtube.com/watch?v=\(id)")
  }

  @Test func verifiedChapterOpensAtItsNonzeroMarker() {
    let video = SavedYouTube(
      id: id, thumbnailUrl: "",
      time: .init(
        durationSeconds: 868,
        chapters: [
          .init(startSeconds: 0, endSeconds: 400, title: "Overview"),
          .init(startSeconds: 400, endSeconds: 620, title: "Worked example"),
          .init(startSeconds: 620, endSeconds: 868, title: "Recap"),
        ]))
    let result = video.fit(minutes: 5)
    #expect(result?.chapter?.title == "Worked example")
    #expect(result?.seconds == 220)
    #expect(result?.url.absoluteString == "https://www.youtube.com/watch?v=\(id)&t=400s")
  }

  @Test func olderCachedYouTubeItemWithoutTimingKeepsTheOriginal() throws {
    let page = try JSONDecoder().decode(
      LibraryPage.self,
      from: Data(
        #"{"items":[{"captureId":"00000000-0000-4000-8000-000000000002","title":"Old save","sourceUrl":"https://youtu.be/qEA2QjU7l2k","kind":"video","savedAt":"2026-11-11T12:00:00Z","listen":{"state":"open_original"},"youtube":{"id":"qEA2QjU7l2k","thumbnailUrl":""}}]}"#
          .utf8))
    let item = try #require(page.items.first)
    #expect(item.sourceUrl == "https://youtu.be/qEA2QjU7l2k")
    #expect(item.youtube?.original?.absoluteString == "https://www.youtube.com/watch?v=\(id)")
    #expect(item.youtube?.fit(minutes: 60) == nil)
  }

  @Test func unknownTimeAndUnexpectedThumbnailAreNotTrusted() {
    let video = SavedYouTube(id: id, thumbnailUrl: "https://elsewhere.example/", time: nil)
    #expect(video.fit(minutes: 60) == nil)
    #expect(video.thumbnail == nil)
  }
}
