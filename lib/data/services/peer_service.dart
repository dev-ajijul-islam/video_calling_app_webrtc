import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../core/constants/webrtc_constants.dart';

class PeerService {
  RTCPeerConnection? peer;
  MediaStream? localStream;

  // ── Camera + Mic ──────────────────────────────────
  Future<MediaStream> getLocalMedia() async {
    localStream = await navigator.mediaDevices
        .getUserMedia(WebRTCConstants.mediaConstraints);
    return localStream!;
  }

  Future<RTCPeerConnection> createPeer({
    required Function(MediaStream stream) onRemoteStream,
    required Function(RTCPeerConnectionState state) onConnectionChange,
  }) async {
    peer = await createPeerConnection(WebRTCConstants.iceConfig);

    // ── Local tracks → Peer  add ──────────────────
    if (localStream != null) {
      for (final track in localStream!.getTracks()) {
        await peer!.addTrack(track, localStream!);
      }
    }

    // ── Remote Track Handle ──────────────────────────────
    // unified-plan এ onTrack ই সঠিক way।
    // Web এ event.streams empty হতে পারে,
    // তাই streams না পেলে নিজে stream বানাই।
    peer!.onTrack = (RTCTrackEvent event) async {
      debugPrint('[PeerService] onTrack: kind=${event.track.kind}');
      if (event.track.kind != 'video') return;

      if (event.streams.isNotEmpty) {
        onRemoteStream(event.streams[0]);
      } else {
        // Web fallback: manually stream তৈরি করো
        final stream = await createLocalMediaStream('remote_stream');
        await stream.addTrack(event.track);
        onRemoteStream(stream);
      }
    };

    // ── Connection State Monitor ─────────────────────────
    peer!.onConnectionState = (state) {
      debugPrint('[PeerService] ConnectionState: ${state.name}');
      onConnectionChange(state);
    };

    // ── Debug Logs ───────────────────────────────────────
    peer!.onIceConnectionState = (state) {
      debugPrint('[PeerService] ICE: ${state.name}');
    };

    peer!.onSignalingState = (state) {
      debugPrint('[PeerService] Signaling: ${state.name}');
    };

    peer!.onIceGatheringState = (state) {
      debugPrint('[PeerService] ICE Gathering: ${state.name}');
    };

    return peer!;
  }

  // ── Mute/Unmute ──────────────────────────────────────────
  void setMuted(bool muted) {
    localStream?.getAudioTracks().forEach((t) => t.enabled = !muted);
  }

  // ── Camera On/Off ────────────────────────────────────────
  void setCameraEnabled(bool enabled) {
    localStream?.getVideoTracks().forEach((t) => t.enabled = enabled);
  }

  // ── Camera Switch (front/back) ───────────────────────────
  void switchCamera() {
    final tracks = localStream?.getVideoTracks();
    if (tracks != null && tracks.isNotEmpty) {
      Helper.switchCamera(tracks[0]);
    }
  }

  // ── Cleanup ──────────────────────────────────────────────
  Future<void> dispose() async {
    localStream?.getTracks().forEach((t) => t.stop());
    await localStream?.dispose();
    localStream = null;
    await peer?.close();
    peer = null;
  }
}
