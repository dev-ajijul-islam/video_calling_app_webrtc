class WebRTCConstants {
  WebRTCConstants._();

  // ── Firestore ─────────────────────────────────────────────
  static const String roomsCollection = 'webrtc_rooms';
  static const String callerCandidates = 'callerCandidates';
  static const String calleeCandidates = 'calleeCandidates';

  static const Map<String, dynamic> iceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {'urls': 'stun:stun3.l.google.com:19302'},
    ],
    'sdpSemantics': 'unified-plan',
  };

  static const Map<String, dynamic> mediaConstraints = {
    'audio': true,
    'video': {
      'mandatory': {
        'minWidth': '640',
        'minHeight': '480',
        'minFrameRate': '24',
      },
      'facingMode': 'user',
      'optional': [],
    },
  };

  // ── Offer Constraints ─────────────────────────────────────
  static const Map<String, dynamic> offerConstraints = {
    'offerToReceiveAudio': true,
    'offerToReceiveVideo': true,
  };
}
