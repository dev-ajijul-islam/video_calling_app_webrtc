import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/call_controller.dart';
import '../widgets/video_view.dart';
import '../widgets/call_controls.dart';
import '../widgets/status_bar.dart';
import 'lobby_page.dart';

class CallPage extends StatefulWidget {
  final CallController controller;

  const CallPage({super.key, required this.controller});

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  CallController get _ctrl => widget.controller;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onStateChange);
  }

  void _onStateChange() {
    if (!mounted) return;

    // Call Lobby ত
    if (_ctrl.callState == CallState.idle) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LobbyPage()),
      );
      return;
    }

    setState(() {});
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onStateChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back button call end
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _ctrl.endCall();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Status Bar — room ID, connection state
              CallStatusBar(
                roomId: _ctrl.roomId ?? '',
                statusMessage: _ctrl.statusMessage,
                isConnected: _ctrl.callState == CallState.connected,
                onCopyRoomId: () => _copyRoomId(context),
              ),
              // Video Area
              Expanded(
                child: VideoView(
                  localRenderer: _ctrl.localRenderer,
                  remoteRenderer: _ctrl.remoteRenderer,
                  hasRemoteVideo: _ctrl.hasRemoteVideo,
                  statusMessage: _ctrl.statusMessage,
                  roomId: _ctrl.roomId,
                  onSwitchCamera: _ctrl.switchCamera,
                ),
              ),
              // Controls — mute, camera, flip, end call
              CallControls(
                isMuted: _ctrl.isMuted,
                isCameraOff: _ctrl.isCameraOff,
                onToggleMute: _ctrl.toggleMute,
                onToggleCamera: _ctrl.toggleCamera,
                onSwitchCamera: _ctrl.switchCamera,
                onEndCall: _ctrl.endCall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _copyRoomId(BuildContext context) {
    if (_ctrl.roomId == null) return;
    Clipboard.setData(ClipboardData(text: _ctrl.roomId!));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Room ID copied!'),
        duration: Duration(seconds: 2),
        backgroundColor: Color(0xFF238636),
      ),
    );
  }
}
