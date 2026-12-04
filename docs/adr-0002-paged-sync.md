# ADR 0002: incremental events and immutable paged snapshots

Status: design and compatibility implementation accepted by the user; frozen
at ab241ed. This acceptance is not acceptance of the entire Phase 2B-1B.

The frozen v1.3 product is unchanged. The preflight at 329e4cb demonstrated that
whole-room event encoding rejected valid joins (including rooms with only one
active member and many historical departed records). Increasing limits or
discarding generations is not a fix.

Decision: schema 3, transportVersion 2; preserve HTTPS/TLS 1.3 mTLS/actual peer
fingerprint/TOFU and independent room authorization. New journal entries hold
one small header and indexed immutable record changes. A transaction-local SQL
write set captures only changed members, including atomic bulk lease expiry.
Multiple logical events in one command retain their order and one outer commit.

Snapshot capture copies public scalar metadata and text fields inside one SQLite
write transaction. Network reads never hold that transaction. The base sequence
and all records refer to that capture, not the latest delta event. Sequence-zero
migrated rooms work without invented history. Departed generations are included.

Metadata excludes names; UTF-8 name bytes have independent bounded slices. The
client stages each fragment, validates UTF-8 incrementally, and applies rows and
the cursor in one transaction. No all-room DTO or giant JSON document is built.
Generation rollback, historical row disappearance, host/cache role confusion,
tombstone resurrection and epoch reuse are rejected. Local settings survive.

Legacy event payloads and their sequence/revision remain byte-for-byte intact
on migration; old DTOs remain available for bounded legacy reads only. New
capability refuses v1 transport peers rather than silently emitting lossy full
projections. Old schema fixtures and historical reports are not rewritten.

Costs: SQLite materialization takes disk and writer time. Repeated SQLite text
concatenation is not a zero-copy BLOB writer; very large individual fields need
performance measurement. No native-memory bound is inferred from a Dart chunk
counter. Temporary task counts and lifetimes are bounded; room/member/content
counts are not product-limited. Disk failure rolls back, never truncates data.

This repair adds no dependency, identity, SDK upgrade, UI or LAN enablement.
