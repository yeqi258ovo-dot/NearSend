import 'dart:convert';

/// Independent of LocalSend protocol versions. No database rows on the wire.
abstract final class NearSendProtocol {
  static const version = 1;
  static const port = 53318;
  static const prefix = '/nearsend/v1';
  static const maxBodyBytes = 256 * 1024;
  static const maxMembers = 1000;
}

enum ProtocolErrorCode { malformed, incompatibleVersion, identityMismatch, unauthorized, conflict, expired, deleted, throttled, fullSyncRequired }

class ProtocolException implements Exception {
  final ProtocolErrorCode code;
  final String? stage;
  const ProtocolException(this.code, {this.stage});
  @override
  String toString() => 'NearSendProtocolError(${code.name}${stage == null ? '' : ', stage=$stage'})';
}

typedef JsonObject = Map<String, Object?>;

JsonObject decodeObject(String input) {
  if (utf8.encode(input).length > NearSendProtocol.maxBodyBytes) throw const ProtocolException(ProtocolErrorCode.malformed);
  try {
    return object(jsonDecode(input));
  } catch (_) {
    throw const ProtocolException(ProtocolErrorCode.malformed);
  }
}

JsonObject object(Object? value) {
  if (value is! Map<String, Object?>) throw const ProtocolException(ProtocolErrorCode.malformed);
  return value;
}

void fields(JsonObject json, Set<String> required, [Set<String> optional = const {}]) {
  if (!json.keys.toSet().containsAll(required) || json.keys.any((key) => !required.contains(key) && !optional.contains(key))) {
    throw const ProtocolException(ProtocolErrorCode.malformed);
  }
}

String textField(JsonObject json, String key, {int max = 128}) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty || value.length > max || value.contains('\u0000')) {
    throw const ProtocolException(ProtocolErrorCode.malformed);
  }
  return value;
}

int intField(JsonObject json, String key, {int min = 0, int max = 9007199254740991}) {
  final value = json[key];
  // Keep JSON integers exact on every target, including future browser tooling.
  if (value is! int || value < min || value > max) throw const ProtocolException(ProtocolErrorCode.malformed);
  return value;
}

DateTime dateField(JsonObject json, String key) => DateTime.fromMillisecondsSinceEpoch(intField(json, key, max: 8640000000000000), isUtc: true);

void requireVersion(JsonObject json) {
  if (intField(json, 'version', min: 1) != NearSendProtocol.version) throw const ProtocolException(ProtocolErrorCode.incompatibleVersion);
}

String fingerprint(String value) {
  if (!RegExp(r'^[0-9A-F]{64}$').hasMatch(value)) throw const ProtocolException(ProtocolErrorCode.identityMismatch);
  return value;
}

T enumField<T extends Enum>(JsonObject json, String key, List<T> values) {
  final name = textField(json, key);
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw const ProtocolException(ProtocolErrorCode.malformed);
}
