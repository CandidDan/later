import Foundation

public struct SavedYouTube: Codable, Equatable, Sendable {
  public struct Chapter: Codable, Equatable, Sendable {
    public let startSeconds: Int
    public let endSeconds: Int
    public let title: String
  }

  public struct Time: Codable, Equatable, Sendable {
    public let durationSeconds: Int
    public let chapters: [Chapter]
  }

  public struct Fit: Equatable, Sendable {
    public let seconds: Int
    public let chapter: Chapter?
    public let url: URL
  }

  public let id: String
  public let thumbnailUrl: String
  public let time: Time?

  private var validID: Bool {
    id.range(of: #"^[A-Za-z0-9_-]{11}$"#, options: .regularExpression) != nil
  }

  public var original: URL? {
    guard validID else { return nil }
    return URL(string: "https://www.youtube.com/watch?v=\(id)")
  }

  public var thumbnail: URL? {
    guard validID, thumbnailUrl == "https://i.ytimg.com/vi/\(id)/mqdefault.jpg" else { return nil }
    return URL(string: thumbnailUrl)
  }

  public func fit(minutes: Int) -> Fit? {
    guard validID, (1...60).contains(minutes), let time, time.durationSeconds > 0 else {
      return nil
    }
    let budget = minutes * 60
    if time.durationSeconds <= budget,
      let url = original
    {
      return Fit(seconds: time.durationSeconds, chapter: nil, url: url)
    }
    let available = time.chapters.filter { chapter in
      chapter.startSeconds >= 0 && chapter.endSeconds <= time.durationSeconds
        && chapter.endSeconds > chapter.startSeconds
        && chapter.endSeconds - chapter.startSeconds <= budget
        && !chapter.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    guard let match = available.first(where: { $0.startSeconds > 0 }) ?? available.first,
      let url = URL(string: "https://www.youtube.com/watch?v=\(id)&t=\(match.startSeconds)s")
    else { return nil }
    return Fit(seconds: match.endSeconds - match.startSeconds, chapter: match, url: url)
  }
}
