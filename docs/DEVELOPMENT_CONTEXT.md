# Development context

## 1. Project overview

This repository contains the Tinode Swift SDK, the Tinodios sample client,
its SQLite database module, a notification service extension, and tests.
The Tinode server runs separately. Its repository owns the backend protocol
implementation and deployment configuration.

[Package.swift](../Package.swift) uses Swift tools 5.9, exports the
`TinodeSDK` library, and declares iOS 13 as the minimum package platform.
The standalone SDK Xcode project uses Swift 5 language mode and targets
iOS 15 for the library and iOS 14 for its unit test target.

## 2. Architecture

- **SDK.** [Tinode.swift](../TinodeSDK/Tinode.swift) coordinates the
  connection, tracks requests, and dispatches decoded server messages.
  [TinodeError](../TinodeSDK/Tinode.swift) represents connection, protocol,
  state, and server errors.
- **Topics.** [Topic](../TinodeSDK/Topic.swift) defines shared behavior.
  [MeTopic](../TinodeSDK/MeTopic.swift) manages account subscriptions,
  [FndTopic](../TinodeSDK/FndTopic.swift) handles discovery, and
  [ComTopic](../TinodeSDK/ComTopic.swift) handles conversations.
- **Sample app.** [Tinodios](../Tinodios/) uses UIKit and includes chat,
  account management, media, formatting, and calls. Preserve its existing
  presenter, interactor, and router boundaries when changing the UI.
- **Storage.** The SDK exposes [storage interfaces](../TinodeSDK/Storage.swift).
  [TinodiosDB](../TinodiosDB/) uses SQLite.swift to store accounts, topics,
  subscribers, users, and messages for the sample app. Second Social iOS
  maintains its own SQLite wrappers in the frontend repository.
- **Push.** [TinodiosNSExtension](../TinodiosNSExtension/) handles incoming
  push notifications for the sample app.
- **Tests.** [TinodeSDKTests](../TinodeSDKTests/) contains SDK unit tests.
  [TinodiosUITests](../TinodiosUITests/) exercises the sample client.

## 3. Important technical decisions

- Preserve wire names and serialization in the [models](../TinodeSDK/model/).
  Check client and server compatibility when changing public types.
- Keep the SDK independent of any particular app's persistence layer.
  Swift Package Manager exports only the library.
- Use `TinodeEventListener` for incoming events and
  [PromisedReply](../TinodeSDK/PromisedReply.swift) for request completion.
  Downstream clients depend on these callbacks.
- The Second Social frontend normally tracks the SDK's `devel` branch.
  Check which commit the app actually resolves before testing a change.

## 4. Build and deployment

Use Swift Package Manager for the SDK and its package tests. For the
sample app, follow the [README](../README.md) and use the CocoaPods
workspace. The [Podfile](../Podfile) and [lockfile](../Podfile.lock) cover
dependencies including MobileVLCKit and WebRTC. The README describes the
Apple Silicon installation steps.

The SDK sends a Tinode API key in the WebSocket connection request. Push
setup also requires matching Firebase and Tinode server configuration.
Keep actual keys and credentials out of this document and source control.

## 5. Important implementation details

### Connection and history

[Connection](../TinodeSDK/Connection.swift) normalizes HTTPS and WSS
endpoints to WSS and other schemes to WS, supplying a default port when
needed. [WebSocket](../TinodeSDK/WebSocket.swift) handles transport.
Automatic reconnect uses bounded exponential backoff with jitter and
resets after a successful connection. Intentional disconnects can disable
automatic recovery.

Tinode expires pending requests with a gateway timeout. A promised reply
supports success and failure handlers and a blocking wait. Avoid attaching
multiple independent `then` chains to the same promise.

Topic listeners receive the history completion status and optional count
through `onAllMessagesReceived(code:count:)`. This lets a client distinguish
a 204 response from a completed history delivery. The default implementation
forwards to the older count-only callback for compatibility.

### Rich text

[Drafty](../TinodeSDK/model/Drafty.swift) represents formatted text and
entities. [DraftyTest](../TinodeSDKTests/DraftyTest.swift) covers formatting,
Unicode offsets, links, mentions, hashtags, shortening, and releasing the
span tree after traversal.

### Multi-user DM public profiles

[TheCard](../TinodeSDK/model/TheCard.swift) carries a viewer-specific
profile. Two participants in the same DM can receive different titles and
photos because each sees the other members.

| Field | Meaning |
| --- | --- |
| `fn` | Display title for this viewer. |
| `photo`, `photo2` | Up to two portraits supplied by the server. |
| `dmCount` | Other active participants, including those without a photo. |
| `dmLeft` | Other participants marked as having left the DM. |

The additional fields are optional so older cards still decode. Keep the
following cases separate when merging public metadata.

- **Full DM snapshot.** Incoming DM topic metadata with a title replaces
  both photo slots, even when neither photo is present. Older snapshots
  with `dmCount` also replace the photo set and departure count.
- **Departure count alone.** A card containing only `dmLeft` updates that
  count and preserves the photos and active count. Zero clears the badge.
- **Omitted public profile.** An existing subscription retains its cached
  profile when a bulk response omits `public`. This can leave an older
  name or photo visible until a fresh profile arrives.

The SDK preserves the individual photos when encoding, decoding, and
copying a card. The Second Social frontend composes the avatar from a copy
and saves one image on the viewer's SQLite topic. It uses the same layout
for Tinode updates and Zodiac batch profiles. Rendering the count badges
and choosing when to refresh cached profiles belong to the frontend.

## 6. Current development progress

[SDK draft #3][sdk] adds the DM fields and merge behavior. The
[companion iOS draft #304][ios] pins SDK commit `348eeece` for review.
The frontend also includes the event chat loading fix and a Debug simulator
launch option for local services.

[MultiDMCardTests](../TinodeSDKTests/MultiDMCardTests.swift) passed on an
iOS 26.5 simulator. It checks copying and JSON round trips, a group shrinking
from four other participants to one, and resetting the departure count.
The companion frontend passed 20 focused tests using that SDK commit,
covering avatars, chat-list synchronization, and environment selection.

## 7. Outstanding issues

- A cached profile can remain stale when a bulk reply omits public data.
  A general refresh policy is separate from the DM avatar work.
- Transport, reconnect, and request expiry need more focused coverage.
  The generic `TinodeSDKTests.swift` still contains placeholder tests.
- The Swift package and the sample app have different build requirements.
  Verify backend compatibility against the corresponding server revision.

## 8. Next steps

1. Keep the companion drafts in review until both sides are ready.
2. After the SDK lands, restore the frontend dependency to `devel`, verify
   the resolved revision, and rerun the avatar and chat-list tests.
3. When changing the protocol, exercise older payloads, partial updates,
   and the consuming app's persistence path.

## 9. References

- [SDK Xcode project](../TinodeSDK.xcodeproj/project.pbxproj)
- [Subscription merging](../TinodeSDK/model/Subscription.swift)
- [User profile merging](../TinodeSDK/User.swift)
- [Second Social iOS](https://github.com/secondsocialcorp/frontend-ios)

[sdk]: https://github.com/secondsocialcorp/tinode-sdk/pull/3
[ios]: https://github.com/secondsocialcorp/frontend-ios/pull/304
