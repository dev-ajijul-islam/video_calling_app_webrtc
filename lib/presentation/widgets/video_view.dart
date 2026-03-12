// ─────────────────────────────────────────────────────────────
// FILE: lib/presentation/widgets/video_view.dart
//
// Video area।
// Remote video → full screen background
// Local video → Picture-in-Picture (bottom right corner)
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class VideoView extends StatelessWidget {
  final RTCVideoRenderer localRenderer;
  final RTCVideoRenderer remoteRenderer;
  final bool hasRemoteVideo;
  final String statusMessage;
  final String? roomId;
  final VoidCallback onSwitchCamera;

  const VideoView({
    super.key,
    required this.localRenderer,
    required this.remoteRenderer,
    required this.hasRemoteVideo,
    required this.statusMessage,
    required this.onSwitchCamera,
    this.roomId,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Remote Video (Full Screen) ───────────────────
        Container(
          color: const Color(0xFF0D1117),
          child: RTCVideoView(
            remoteRenderer,
            objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
          ),
        ),

        // ── Remote Placeholder ( video) ──────────
        if (!hasRemoteVideo)
          _RemotePlaceholder(
            statusMessage: statusMessage,
            roomId: roomId,
          ),

        // ── Local Video PiP (Bottom Right) ───────────────
        Positioned(
          right: 12,
          bottom: 12,
          child: _LocalVideoPiP(
            renderer: localRenderer,
            onSwitchCamera: onSwitchCamera,
          ),
        ),
      ],
    );
  }
}

// ── Remote Placeholder ────────────────────────────────────────
class _RemotePlaceholder extends StatelessWidget {
  final String statusMessage;
  final String? roomId;

  const _RemotePlaceholder({
    required this.statusMessage,
    this.roomId,
  });

  @override
  Widget build(BuildContext context) {
    final isWaiting = statusMessage.contains('Waiting');

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withAlpha(400),
              border: Border.all(color: Colors.white10),
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 42,
              color: Colors.white12,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isWaiting && roomId != null
                ? 'Share Room ID: $roomId'
                : statusMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white30, fontSize: 14),
          ),
          if (isWaiting && roomId != null) ...[
            const SizedBox(height: 6),
            const Text(
              'Tap Room ID above to copy',
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Local Video PiP ───────────────────────────────────────────
class _LocalVideoPiP extends StatelessWidget {
  final RTCVideoRenderer renderer;
  final VoidCallback onSwitchCamera;

  const _LocalVideoPiP({
    required this.renderer,
    required this.onSwitchCamera,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSwitchCamera,
      child: Container(
        width: 95,
        height: 135,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(500),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RTCVideoView(
                renderer,
                mirror: true,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
              // Flip icon hint
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.flip_camera_ios_rounded,
                    size: 12,
                    color: Colors.white60,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
