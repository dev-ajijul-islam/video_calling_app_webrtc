import 'package:flutter/material.dart';

class CallStatusBar extends StatelessWidget {
  final String roomId;
  final String statusMessage;
  final bool isConnected;
  final VoidCallback onCopyRoomId;

  const CallStatusBar({
    super.key,
    required this.roomId,
    required this.statusMessage,
    required this.isConnected,
    required this.onCopyRoomId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF161B22),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          // Connection state dot
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isConnected
                  ? Colors.greenAccent
                  : statusMessage.contains('Waiting')
                  ? Colors.orange
                  : const Color(0xFF58A6FF),
              boxShadow: isConnected
                  ? [
                      BoxShadow(
                        color: Colors.greenAccent.withAlpha(500),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          // Status message
          Expanded(
            child: Text(
              statusMessage,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          // Room ID chip — tap করলে copy হয়
          GestureDetector(
            onTap: onCopyRoomId,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF58A6FF)),
                color: const Color(0xFF58A6FF).withAlpha(100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    roomId,
                    style: const TextStyle(
                      color: Color(0xFF58A6FF),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.copy_rounded,
                    size: 12,
                    color: Color(0xFF58A6FF),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
