import 'protocol.dart';

class NearSendCapability {
  final String hostFingerprint;
  final String hostInstance;
  const NearSendCapability({required this.hostFingerprint, required this.hostInstance});
  static const authentication = 'mtls-cert-sha256-v1';
  static const transport = 'https+long-poll';
  static const transportVersion = 2;
  JsonObject toJson() => {
    'version': 1,
    'hostFingerprint': hostFingerprint,
    'hostInstance': hostInstance,
    'transport': transport,
    'transportVersion': transportVersion,
    'authentication': authentication,
  };
  factory NearSendCapability.fromJson(JsonObject json) {
    fields(json, {'version', 'hostFingerprint', 'hostInstance', 'transport', 'transportVersion', 'authentication'});
    requireVersion(json);
    if (json['transport'] != transport || json['transportVersion'] != transportVersion || json['authentication'] != authentication) {
      throw const ProtocolException(ProtocolErrorCode.incompatibleVersion);
    }
    return NearSendCapability(hostFingerprint: fingerprint(textField(json, 'hostFingerprint')), hostInstance: textField(json, 'hostInstance'));
  }
}
