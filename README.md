# NearSend

NearSend extends LocalSend with rooms for small groups on the same LAN. A single host owns each room. Guests follow room changes using bounded HTTPS long polling. File contents travel through LocalSend’s existing transfer mechanism.

This repository publishes the Dart wire models and two engineering decisions from NearSend development. The desktop application and LAN runtime are outside the scope of this source excerpt. The project paused during Windows two-device acceptance.

## Try the protocol

With Dart 3.11.5, run `dart check.dart` from this directory. The example round-trips independent cursors for two rooms and checks rejection of duplicate room cursors. It runs offline and opens no network connections.

- [Capability](capabilities.dart) identifies HTTPS long polling, transport version 2 and the mTLS authentication scheme.
- [Poll and snapshot models](long_poll.dart) define per-room cursors and bounded requests. [Shared protocol helpers](protocol.dart) validate decoded fields and protocol versions.
- [Long-poll decision](docs/adr-0001-long-poll.md) records the initial transport design. [Paged-sync decision](docs/adr-0002-paged-sync.md) describes the switch to incremental records and immutable paged snapshots. [Wire format v2](docs/long-poll-v2.md) documents the current contract.

The Dart source comes from the paused NearSend project. The imports point to adjacent files so the examples run independently. NearSend builds on [LocalSend](https://github.com/localsend/localsend). The upstream license is included in [LICENSE](LICENSE).
