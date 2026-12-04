# ADR 0001 — v1 control transport: HTTPS + bounded Long Poll

Status: accepted by the user, 2026-09-22. Implementation scope: Phase 2B-1A.

Replace the previously recommended HTTPS + WSS event transport with TLS 1.3
mTLS HTTPS commands, bounded HTTPS Long Poll, and cursor/snapshot sync.
`NearSend_最终开发确认说明_v1.3.md` remains the highest product specification.
This decision changes no room, membership, lease, cleanup, chat, file, creator,
admin, background, notification or five-platform behavior.

Keep Flutter 3.41.9 / Dart 3.11.5, LocalSend identity and native TLS. Do not
merge the failed WebSocket guard branch, fork a codec, add RSA signing, or
rewrite the historical feasibility reports. Capability explicitly advertises
`https+long-poll` / transportVersion 1; old WSS capabilities are incompatible.

## Implementation boundary

1A delivers an explicitly started/stopped transport foundation, bounded protocol,
SQLite read adapter, pinned client, deny-by-default authorization interface and
tests. It does NOT wire a listener into app init or expose local repositories as
commands. No token issuer, bootstrap registration route, remote join, heartbeat,
membership lifecycle, discovery scan, chat, index, admin or product UI is added.
Until the separately reviewed 1B authority/bootstrap adapter is provided, the
default runtime serves only public capability and rejects protected routes.
Public trust material is supplied locally; it is not identity or membership.

Runtime failures are confined to this instance. The default port is 53318;
tests bind loopback port 0. No automatic port fallback. No LocalSend networking,
identity generation, Rust/FRB, multicast, upload protocol or startup changes.

## Multi-room decision

One active poll per device/session/host, carrying a bounded window of independent
room cursors. Client cursor state is durable and paged, not an in-memory list of
all rooms. Windows advance in stable room-id order, wrapping after the end.
Always advance after ONE batch, including hasMore, errors requiring room resync,
and a hot room; do not drain a hot window before serving another.

Within a window the host returns at most one notice per room per round, rotating
the starting room via a scheduling hint. The hint is not a cursor, authority or
global sequence. With several windows, distribute at most one second of idle
wait across a full sweep (floor division, potentially zero); a single window can
wait 25 seconds. Thus an event outside the currently waiting window is discovered
on the next fair sweep, rather than after 25 seconds per room. Network/service
time is additional; no constant latency is promised for arbitrarily many rooms.
Concurrent room joins are picked up at the next cursor-store sweep. Budgets limit
work per request, NEVER room membership count. More rooms cost more bounded
requests, not more permanent connections. No host-global sequence is invented.

## Large content and stable snapshots

Polls carry small immutable event notices, not full projections/text. Each notice
references `(hostInstance, roomId, sequence)`; authenticated chunk requests use
byte offsets and lengths. Split UTF-8 bytes are assembled before decoding. A
client advances its durable cursor ONLY after complete validation and atomic
application; downloaded notices alone do not advance it. Missing retained content
returns fullSyncRequired, never truncated data or a skipped sequence.

The current schema-v2 adapter can stream SQLite BLOB slices of existing journal
payloads without loading an entire payload. A journal-backed room-state snapshot
is the latest immutable state event at its exact sequence/revision. Retention
expiry invalidates it explicitly. It does not provide chat/history/index data.
Migrated sequence-zero rooms lacking a state event return snapshotUnavailable;
1B/2B-2 must add a bounded snapshot producer before full lifecycle enablement.

Future complete snapshots use immutable, expiring manifests with a fixed base
cursor/revision, keyset-paged sections and chunked content references. Create
them by bounded disk/SQLite materialization, not a giant object or a read
transaction held over network waits. The client stages pages on disk and commits
only a complete manifest, then catches up from the base cursor. Generation,
authorization, instance and expiry are checked on every page/chunk. Resource
pressure may defer/retry creation, but may not cap logical history or truncate
content. Existing Phase 2A 256 KiB / 1000-member projection guards remain legacy
implementation limits, NOT new product rules; replace that projection writer
before large-room/content business is introduced. No schema migration in 1A.

## Security

Pin the actual host leaf before HttpClient sees the socket. Server identity is
from the actual client TLS certificate; mTLS does not grant room permission.
Tokens are headers only. A trusted local authorizer must check token binding,
hostInstance, current generation, membership, lease and read permissions on each
request and again before delivery. Cursors/references are never credentials.
Trust/session/generation changes fence old connections, waiters and client pools.
Polling never renews lease or changes presence/membership.

EOF observation uses only public SecureSocket/Stream APIs; see the separate
review. HTTP parsing stays in the SDK. No compression, redirects, proxy, 0-RTT or
unbounded waiter/send queue. Header size policy is post-parse; SDK ~1 MiB parser
limit remains a known exposure bounded by connection/deadline admission.
