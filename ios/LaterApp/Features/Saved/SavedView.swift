import LaterKit
import SwiftUI

struct SavedView: View {
  @Environment(NarrationCoordinator.self) private var coordinator

  var body: some View {
    ShellScreen(title: "Saved") {
      if let model = coordinator.model {
        SavedContent(model: model)
      } else if coordinator.configurationFailed {
        ContentUnavailableView(
          "Couldn't open Saved", systemImage: "exclamationmark.triangle",
          description: Text("Please close and reopen Later to try again."))
      } else {
        ProgressView("Opening Saved")
      }
    }
  }
}

private struct SavedContent: View {
  let model: SavedViewModel
  @Environment(\.scenePhase) private var scenePhase
  @State private var selected: LaterKit.LibraryItem?
  @State private var videoBudget: Int?
  @Environment(\.openURL) private var openURL

  private struct VideoFit: Identifiable {
    let item: LaterKit.LibraryItem
    let fit: SavedYouTube.Fit
    // The same capture also appears in All saves in this lazy stack.
    var id: String { "saved.youtube.fit.\(item.id.uuidString)" }
  }

  private var videos: [VideoFit] {
    guard let videoBudget else { return [] }
    return model.items.compactMap { item in
      guard let fit = item.youtube?.fit(minutes: videoBudget) else { return nil }
      return VideoFit(item: item, fit: fit)
    }
  }
  @Environment(AuthService.self) private var auth
  @State private var confirmingShares = false
  @State private var confirmedShareIDs: [UUID] = []

  var body: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 20) {
        if let captures = model.captures, !captures.unassigned.isEmpty {
          Text(
            "You shared \(captures.unassigned.count) \(captures.unassigned.count == 1 ? "item" : "items") while signed out."
          )
          Button("Save shared items to this account") {
            confirmedShareIDs = captures.unassigned.map { $0.request.requestId }
            confirmingShares = true
          }
          .accessibilityIdentifier("saved.assign-shares")
        }
        if let notice = model.narrationNotice { Text(notice) }
        if let notice = model.captureConfigurationNotice { Text(notice) }
        if let captures = model.captures, let message = captures.message {
          Text(message).accessibilityIdentifier("saved.capture-notice")
          Button("Dismiss") { Task { await captures.dismissNotice() } }
        }
        if model.isOffline {
          Text(
            model.snapshot.hasLoaded
              ? SavedViewModel.offlineNotice : "You're offline. Connect to load Saved."
          )
          .accessibilityIdentifier("saved.offline")
        }
        if let message = model.message {
          Text(message).accessibilityIdentifier("saved.message")
        }
        if model.pendingCount > 0 {
          Button("Retry saved actions (\(model.pendingCount))") {
            Task { await model.retryPending() }
          }
          .disabled(model.isSending)
        }
        if model.showEmpty {
          Text("Nothing saved yet. Share a link to Later, or send it on WhatsApp or email.")
            .accessibilityIdentifier("saved.empty")
        } else if !model.snapshot.hasLoaded && !model.isLoading {
          Button("Load Saved") { Task { await model.reconnect() } }
            .accessibilityIdentifier("saved.retry")
        }
        if let videoBudget {
          Text("YouTube · \(videoBudget) min").font(.headline)
          if videos.isEmpty {
            let hasUnknownTiming = model.items.contains { item in
              item.youtube != nil && item.youtube?.time == nil
            }
            Text(
              hasUnknownTiming
                ? "Some video lengths are unknown. You can still open any save below."
                : "No timed videos fit. You can still open any save below."
            )
            .accessibilityIdentifier("saved.youtube.empty")
          }
          ForEach(videos) { video in
            let (item, fit) = (video.item, video.fit)
            let title = fit.chapter?.title ?? item.displayTitle
            let fitType = fit.chapter == nil ? "Whole video" : "Creator chapter fits"
            let detail = "\((fit.seconds + 59) / 60) min · \(fitType)"
            Button {
              Task {
                if await model.perform(.open, on: item) != nil {
                  openURL(fit.url)
                }
              }
            } label: {
              VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline)
                if let creator = item.creator { Text(creator).font(.subheadline) }
                Text(detail).font(.subheadline)
              }
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding()
              .background(ColorToken.surface.color, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
              [title, item.creator, detail].compactMap { $0 }.joined(separator: ", ")
            )
            .accessibilityIdentifier(video.id)
          }
          Text("All saves").font(.headline)
        }
        ForEach(model.items) { item in
          Button {
            selected = item
          } label: {
            VStack(alignment: .leading, spacing: 8) {
              if let thumbnail = item.youtube?.thumbnail {
                AsyncImage(url: thumbnail) { image in
                  image.resizable().scaledToFit()
                } placeholder: {
                  Image(systemName: "play.rectangle").foregroundStyle(ColorToken.textPrimary.color)
                }
                .frame(width: 96, height: 54)
                .accessibilityHidden(true)
              }
              Text(item.displayTitle).font(.headline)
              Text("\(item.displaySource) · Saved \(item.displayDate)").font(.subheadline)
              Text(model.narration?.statusLabel(for: item) ?? item.statusLabel).font(.subheadline)
              if let reason = model.narration?.reasonLabel(for: item) ?? item.reasonLabel {
                Text(reason).font(.subheadline)
              }
            }
            .foregroundStyle(ColorToken.textPrimary.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(ColorToken.surface.color, in: RoundedRectangle(cornerRadius: 16))
          }
          .buttonStyle(.plain)
          .accessibilityLabel(
            [
              item.displayTitle, item.displaySource, "Saved \(item.displayDate)",
              model.narration?.statusLabel(for: item) ?? item.statusLabel,
              model.narration?.reasonLabel(for: item) ?? item.reasonLabel,
            ].compactMap { $0 }.joined(separator: ", ")
          )
          .accessibilityIdentifier("saved.item.\(item.id.uuidString)")
        }
        if model.isLoading { ProgressView("Loading Saved") }
        if model.hasNextPage {
          Button("Load more") { Task { await model.loadNextPage() } }
            .disabled(model.isLoading)
            .accessibilityIdentifier("saved.more")
        }
      }
      .padding()
    }
    .foregroundStyle(ColorToken.textPrimary.color)
    .safeAreaInset(edge: .bottom) {
      if model.items.contains(where: { $0.youtube != nil }) {
        Picker("Time for YouTube", selection: $videoBudget) {
          Text("Any").tag(nil as Int?)
          ForEach([5, 15, 30, 60], id: \.self) { minutes in
            Text("\(minutes)m").tag(Optional(minutes))
          }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .accessibilityIdentifier("saved.youtube.time")
      }
    }
    .refreshable {
      await model.refresh()
      Task { await model.narration?.process() }
    }
    .onScrollGeometryChange(for: Bool.self) { geometry in
      geometry.contentOffset.y > 10
        && geometry.contentOffset.y + geometry.containerSize.height >= geometry.contentSize.height
          - 80
    } action: { _, atEnd in
      if atEnd { Task { await model.loadNextPage() } }
    }
    .alert("Save these shared items?", isPresented: $confirmingShares) {
      Button("Save to this account") {
        let ids = confirmedShareIDs
        Task {
          await model.captures?.assignConfirmed(ids)
          await model.refresh()
        }
      }
      Button("Cancel", role: .cancel) { confirmedShareIDs = [] }
    } message: {
      Text(
        "Save \(confirmedShareIDs.count) \(confirmedShareIDs.count == 1 ? "item" : "items") to \(auth.session?.user.email ?? "the signed-in account")? Items shared after this confirmation opened will stay unassigned."
      )
    }
    .sheet(item: $selected) { item in SavedDetailView(selected: item, model: model) }
    .task {
      await model.start()
      for await online in SavedConnectivity.updates() {
        if online, scenePhase == .active {
          await model.reconnect()
          Task { await model.narration?.process() }
        }
      }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        Task {
          await model.reconnect()
          Task { await model.narration?.process() }
        }
      }
    }
  }
}

private struct SavedDetailView: View {
  let selected: LaterKit.LibraryItem
  let model: SavedViewModel
  private var item: LaterKit.LibraryItem { model.items.first { $0.id == selected.id } ?? selected }
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL
  @State private var confirmingDone = false
  @State private var showingPlayer = false
  @Environment(NarrationCoordinator.self) private var coordinator

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text(item.displayTitle).font(.title2).accessibilityIdentifier("saved.detail.title")
          if let creator = item.creator, !creator.isEmpty { Text(creator) }
          Text(item.displaySource)
          Text("Saved \(item.displayDate)")
          Text(model.narration?.statusLabel(for: item) ?? item.statusLabel)
          if let reason = model.narration?.reasonLabel(for: item) ?? item.reasonLabel {
            Text(reason)
          }
          if let narration = model.narration, item.listen.state == .narratable {
            Text("Narrated by Later with an iPhone voice · Source: \(item.displaySource)")
            if narration.manifest(for: item) == nil && narration.snapshot.conflicts[item.id] == nil
            {
              Button("Prepare", systemImage: "arrow.down.circle") {
                narration.enqueue(item)
                Task { await narration.process() }
              }
              .disabled(narration.preparing == item.id)
              .accessibilityIdentifier("saved.detail.prepare")
            }
            if let message = narration.message { Text(message) }
          }
          if let message = model.message {
            Text(message).accessibilityIdentifier("saved.detail.message")
          }
          if let message = coordinator.player?.message {
            Text(message).accessibilityIdentifier("saved.detail.player.message")
          }
          if model.narration?.manifest(for: item) != nil, coordinator.player != nil {
            Button("Play", systemImage: "play.fill") {
              showingPlayer = coordinator.startPlayback([item])
            }.accessibilityIdentifier("saved.detail.play")
          }
          Button("Open original", systemImage: "arrow.up.right.square") {
            Task {
              if let destination = await model.perform(.open, on: item) {
                openURL(item.youtube?.original ?? destination)
              }
            }
          }
          .accessibilityIdentifier("saved.detail.open")
          Button("Done with this", systemImage: "checkmark") { confirmingDone = true }
            .accessibilityIdentifier("saved.detail.consume")
        }
        .disabled(model.isSending)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
      }
      .foregroundStyle(ColorToken.textPrimary.color)
      .background(ColorToken.background.color)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Close") { dismiss() }.accessibilityIdentifier("saved.detail.close")
        }
      }
      .navigationDestination(isPresented: $showingPlayer) {
        if let player = coordinator.player { PlayerScreen(engine: player, model: model) }
      }
      .alert("Mark this item done?", isPresented: $confirmingDone) {
        Button("Mark done") { Task { _ = await model.perform(.consume, on: item) } }
        Button("Cancel", role: .cancel) {}
      }
    }
  }
}
