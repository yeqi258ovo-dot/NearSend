# Long-Poll synchronization contract, transportVersion 2

Supersedes the synchronization payload rules in long-poll-v1.md, which remains
historical evidence. Prefix `/nearsend/v1`, outer `version:1`, authentication
`mtls-cert-sha256-v1`, transport `https+long-poll`. Capability transportVersion is
now 2. No WSS fallback and no changes to LocalSend discovery/upload protocols.

All routes below are protected POSTs, actual TLS client identity + current room
permission/fence before DB access and before response. No token in a URL. Client
actual host pin precedes HTTP data. An identifier/cursor grants no authority.

## Events

`/events/poll` keeps the existing fair multi-room scheduling, wait/noChange,
hasMore, retention-gap and hostInstance rules. Each notice additionally carries
formatVersion, itemCount and readPath. Format 1 references the exact old payload
through `/resources/read`. Format 2 uses `/events/read`; its resource describes
roomId/sequence/itemCount, NOT a fictional whole-event byte size.

`/events/read` takes version, hostInstance, roomId, sequence, itemIndex, offset,
length (1..16384). It returns one record fragment plus its immutable descriptor.
The room sequence advances only after EVERY record of that logical event is
verified and atomically applied. The record index/offset is download progress,
not a room cursor. baseRevision must equal the currently applied revision and
sequence must be its immediate successor. Failed commands roll back mutations,
write set, journal items, sequence and receipt together.

Records: index 0 is public room metadata (or the sole deletion tombstone);
following records are complete post-change member metadata, ordered by device
fingerprint. All metadata fields are allowlisted. Name/displayName is a separate
UTF-8 text field; it never expands a metadata JSON object. Members are upserts,
including left/removed records, never historical generation deletions.

## Snapshots

`/snapshots/open` takes version, hostInstance, roomId. Response contains a
descriptor: format=room-records-v2, mode=snapshot, resourceId, roomId, actual host
fingerprint, hostInstance, base sequence, revision, baseRevision=0, itemCount,
capturedAt, expiresAt. Capture includes all retained member generations and
current observed lease times, but no private/local settings. It does not renew
leases or perform lifecycle transitions. A deleted room yields only a tombstone
when the independent authorizer permits terminal status; normal private access
after revocation is not restored by this API.

`/snapshots/read` has the event-read fields plus snapshotId. The host verifies
instance, room, sequence, owner fingerprint and session binding. All pages come
from the immutable copy. An open replaces this session's prior snapshot for this
room; clients must not combine captures. The in-process legacy latest-event
helper is never used by the v2 HTTP snapshot route.

## Fragment representation and recovery

Each response has version, descriptor, itemIndex, kind, entityKey, metadata,
offset, totalBytes and base64 data. Maximum decoded fragment is 16 KiB; metadata
is at most 8 KiB. Existing HTTP response budget includes base64/envelope overhead.
Offsets are UTF-8 BYTES, including across multi-byte code points. Empty text is
legal only for a deletion record; names must be non-empty and contain no NUL.
No fixed total name/history/member limit is inferred from a fragment budget.

Client staging stores the validated host/instance, local session epoch, immutable
descriptor and next item/offset. It never stores bearer tokens. A repeated
begin with the same descriptor/epoch resumes progress; a conflicting/out-of-order
fragment is rejected without advancing it. Callers query progress after an
uncertain result rather than assuming a failed send was not persisted. On crash,
complete staged data can be revalidated/applied; partial data never replaces
readable cache. Current auth/fence is required after restart. All records and
cursor commit together, with tombstone and generation guards.

## Engineering resource and retention policy

Defaults: up to 8 temporary host snapshots, 4 client imports, 5-minute absolute
task lifetimes, one bounded record fragment per response. These are work slots,
not rooms or members. Snapshot capture/read task storage is proportional to the
captured data, not a fixed whole-room payload allocation; active count/lifetime
are bounded. SQLite/disk capacity is finite. No claim of a fixed process RSS or
unlimited disk is made; disk/transaction-cost pressure needs platform measurement.

The journal normally retains 128 logical events. A live snapshot may hold its
catch-up tail, bounded by 1024 events and 8 MiB of item payload per room. Exceeding
that temporary hold invalidates the snapshot and resumes normal pruning; it does
not reject the authority mutation or delete member history/tombstones. Expiry,
resource loss and cursor gaps require full sync. Host restart invalidates old
instance tasks. Explicit device/session/context revoke and Runtime stop discard
host snapshot copies. Expired durable client staging is reclaimed on next begin;
old epochs/fences cannot apply it in the meantime.

An event read racing pruning fails with fullSyncRequired. Unknown legacy format
on the v2 record endpoint is rejected; callers use the notice's format/readPath.
Small body/header limits, EOF cancellation, deadlines, request/poll/connection
budgets, host pin and authorization continue unchanged. Polls never renew the
30-minute membership lease. LAN remains disabled pending separate acceptance.
