import 'package:flutter/material.dart';
import '../controllers/call_controller.dart';
import 'call_page.dart';

class LobbyPage extends StatefulWidget {
  const LobbyPage({super.key});

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  final _controller = CallController();
  final _roomInputCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.init();
    _controller.addListener(_onStateChange);
  }

  void _onStateChange() {
    if (!mounted) return;

    // Room তৈরি বা join হলে CallPage এ যাও
    if (_controller.callState == CallState.waiting ||
        _controller.callState == CallState.connecting ||
        _controller.callState == CallState.connected) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CallPage(controller: _controller),
        ),
      );
      return;
    }

    // Error দেখাও
    if (_controller.callState == CallState.error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_controller.errorMessage ?? 'Unknown error'),
        backgroundColor: Colors.redAccent,
      ));
    }

    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChange);
    _roomInputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              _buildHeader(),
              const Spacer(flex: 2),
              _buildActions(),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF58A6FF).withAlpha(300),
            border: Border.all(color: const Color(0xFF58A6FF).withAlpha(350)),
          ),
          child: const Icon(
            Icons.videocam_rounded,
            size: 44,
            color: Color(0xFF58A6FF),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Video Call',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'WebRTC + Firebase Signaling',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withAlpha(350),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    if (_controller.isLoading) {
      return Column(
        children: [
          const CircularProgressIndicator(color: Color(0xFF58A6FF)),
          const SizedBox(height: 14),
          Text(
            _controller.statusMessage,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Create Room
        ElevatedButton.icon(
          onPressed: _controller.createRoom,
          icon: const Icon(Icons.add_call, size: 20),
          label: const Text('Create Room', style: TextStyle(fontSize: 16)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF238636),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(child: Divider(color: Colors.white12)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('or', style: TextStyle(color: Colors.white24)),
            ),
            Expanded(child: Divider(color: Colors.white12)),
          ],
        ),
        const SizedBox(height: 14),
        // Join Room
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _roomInputCtrl,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                  color: Colors.white,
                ),
                decoration: InputDecoration(
                  hintText: 'ROOM ID',
                  hintStyle: TextStyle(
                    color: Colors.white.withAlpha(200),
                    letterSpacing: 3,
                    fontSize: 16,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF161B22),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF30363D)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF30363D)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: Color(0xFF58A6FF), width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: () => _controller.joinRoom(_roomInputCtrl.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F6FEB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text('Join', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
