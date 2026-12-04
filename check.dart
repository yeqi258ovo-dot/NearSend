import 'capabilities.dart';
import 'long_poll.dart';
import 'protocol.dart';

void main() {
  final advertised = NearSendCapability(
    hostFingerprint: List.filled(64, 'A').join(),
    hostInstance: 'demo-host',
  );
  final capability = NearSendCapability.fromJson(advertised.toJson());
  final request = PollRequest(
    hostInstance: capability.hostInstance,
    cursors: const [RoomCursor('room-a', 7), RoomCursor('room-b', 2)],
  );
  final parsed = PollRequest.fromJson(request.toJson());
  if (parsed.hostInstance != 'demo-host' ||
      parsed.cursors.length != 2 ||
      parsed.cursors[0].roomId != 'room-a' ||
      parsed.cursors[0].sequence != 7 ||
      parsed.cursors[1].roomId != 'room-b' ||
      parsed.cursors[1].sequence != 2) {
    throw StateError('Round-trip changed a room cursor');
  }

  final duplicate = PollRequest(
    hostInstance: capability.hostInstance,
    cursors: const [RoomCursor('room-a', 7), RoomCursor('room-a', 8)],
  );
  try {
    PollRequest.fromJson(duplicate.toJson());
  } on ProtocolException catch (error) {
    if (error.code != ProtocolErrorCode.malformed) rethrow;
    print('Capability, per-room cursors and duplicate-room checks passed.');
    return;
  }
  throw StateError('Duplicate room cursor was accepted');
}
