import 'protocol.dart';

/// Per-request engineering budgets, NEVER total room/content product limits.
abstract final class PollProtocol {
  static const rooms = 16;
  static const events = 64;
  static const minBytes = 8192;
  static const maxBytes = 65536;
  static const chunkBytes = 16384;
  static const waitMs = 25000;
}

class RoomCursor {
  final String roomId;
  final int sequence;
  const RoomCursor(this.roomId, this.sequence);
  JsonObject toJson() => {'roomId': roomId, 'sequence': sequence};
  factory RoomCursor.fromJson(JsonObject json) {
    fields(json, {'roomId', 'sequence'});
    return RoomCursor(textField(json, 'roomId'), intField(json, 'sequence'));
  }
}

class PollRequest {
  final String hostInstance;
  final List<RoomCursor> cursors;
  final int waitMs, maxEvents, maxBytes, startRoom;
  const PollRequest({
    required this.hostInstance,
    required this.cursors,
    this.waitMs = 25000,
    this.maxEvents = 64,
    this.maxBytes = 65536,
    this.startRoom = 0,
  });
  JsonObject toJson() => {
    'version': 1,
    'hostInstance': hostInstance,
    'cursors': cursors.map((c) => c.toJson()).toList(),
    'waitMs': waitMs,
    'maxEvents': maxEvents,
    'maxBytes': maxBytes,
    'startRoom': startRoom,
  };
  factory PollRequest.fromJson(JsonObject json) {
    fields(json, {'version', 'hostInstance', 'cursors', 'waitMs', 'maxEvents', 'maxBytes', 'startRoom'});
    requireVersion(json);
    final list = json['cursors'];
    if (list is! List || list.isEmpty || list.length > PollProtocol.rooms) throw const ProtocolException(ProtocolErrorCode.malformed);
    final cursors = list.map((v) => RoomCursor.fromJson(object(v))).toList(growable: false);
    if (cursors.map((v) => v.roomId).toSet().length != cursors.length) throw const ProtocolException(ProtocolErrorCode.malformed);
    return PollRequest(
      hostInstance: textField(json, 'hostInstance'),
      cursors: List.unmodifiable(cursors),
      waitMs: intField(json, 'waitMs', max: PollProtocol.waitMs),
      maxEvents: intField(json, 'maxEvents', min: 1, max: PollProtocol.events),
      maxBytes: intField(json, 'maxBytes', min: PollProtocol.minBytes, max: PollProtocol.maxBytes),
      startRoom: intField(json, 'startRoom', max: cursors.length - 1),
    );
  }
}

class EventResource {
  final String roomId;
  final int sequence, totalBytes;
  const EventResource({required this.roomId, required this.sequence, required this.totalBytes});
  JsonObject toJson() => {'roomId': roomId, 'sequence': sequence, 'totalBytes': totalBytes};
}

class EventNotice {
  final EventResource resource;
  final int revision;
  final String kind;
  final int formatVersion, itemCount;
  const EventNotice({required this.resource, required this.revision, required this.kind, this.formatVersion = 1, this.itemCount = 0});
  JsonObject toJson() => {
    'roomId': resource.roomId,
    'sequence': resource.sequence,
    'revision': revision,
    'kind': kind,
    'formatVersion': formatVersion,
    'itemCount': itemCount,
    'readPath': formatVersion == 1 ? '/resources/read' : '/events/read',
    'resource': formatVersion == 1 ? resource.toJson() : {'roomId': resource.roomId, 'sequence': resource.sequence, 'itemCount': itemCount},
  };
}

class ResourceRequest {
  final String hostInstance, roomId;
  final int sequence, offset, length;
  const ResourceRequest({required this.hostInstance, required this.roomId, required this.sequence, required this.offset, required this.length});
  JsonObject toJson() => {'version': 1, 'hostInstance': hostInstance, 'roomId': roomId, 'sequence': sequence, 'offset': offset, 'length': length};
  factory ResourceRequest.fromJson(JsonObject json) {
    fields(json, {'version', 'hostInstance', 'roomId', 'sequence', 'offset', 'length'});
    requireVersion(json);
    return ResourceRequest(
      hostInstance: textField(json, 'hostInstance'),
      roomId: textField(json, 'roomId'),
      sequence: intField(json, 'sequence', min: 1),
      offset: intField(json, 'offset'),
      length: intField(json, 'length', min: 1, max: PollProtocol.chunkBytes),
    );
  }
}

class SnapshotRequest {
  final String hostInstance, roomId;
  const SnapshotRequest(this.hostInstance, this.roomId);
  JsonObject toJson() => {'version': 1, 'hostInstance': hostInstance, 'roomId': roomId};
  factory SnapshotRequest.fromJson(JsonObject json) {
    fields(json, {'version', 'hostInstance', 'roomId'});
    requireVersion(json);
    return SnapshotRequest(textField(json, 'hostInstance'), textField(json, 'roomId'));
  }
}
