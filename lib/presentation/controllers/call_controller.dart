import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../data/services/peer_service.dart';
import '../../data/services/signaling_service.dart';

enum CallState { idle, loading, waiting, connecting, connected, error }

class CallController extends ChangeNotifier {
  // ── Services ─────────────────────────────────────────────
  final PeerService _peerService = PeerService();
  final SignalingService _signaling = SignalingService();

  // ── Renderers (UI  video show ) ───────────────
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  // ── Firebase Subscriptions ───────────────────────────────
  final List<StreamSubscription> _subs = [];

  // ── ICE Candidate Queue ──────────────────────────────────

  final List<RTCIceCandidate> _pendingCandidates = [];
  bool _remoteDescReady = false;

  // ── State ─────────────────────────────────────────────────
  CallState _callState = CallState.idle;
  String? _roomId;
  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _hasRemoteVideo = false;
  String _statusMessage = 'Ready';
  String? _errorMessage;

  // ── Getters ───────────────────────────────────────────────
  CallState get callState => _callState;
  String? get roomId => _roomId;
  bool get isMuted => _isMuted;
  bool get isCameraOff => _isCameraOff;
  bool get hasRemoteVideo => _hasRemoteVideo;
  String get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool get isInCall =>
      _callState == CallState.connected || _callState == CallState.connecting;
  bool get isLoading => _callState == CallState.loading;
  bool get isWaiting => _callState == CallState.waiting;
  MediaStream? get localStream => _peerService.localStream;

  // ── Init ─────────────────────────────────────────────────
  Future<void> init() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  // ── CREATE ROOM (Caller) ─────────────────────────────────
  Future<void> createRoom() async {
    _setState(CallState.loading, 'Starting camera...');

    try {
      // 1. Camera/Mic
      final stream = await _peerService.getLocalMedia();
      localRenderer.srcObject = stream;
      notifyListeners();

      // 2. Peer create
      await _peerService.createPeer(
        onRemoteStream: _onRemoteStream,
        onConnectionChange: _onConnectionStateChange,
      );

      _setState(CallState.loading, 'Creating room...');

      // 3. Firebase  room + offer
      final roomId = await _signaling.createRoom(_peerService.peer!, (
        candidate,
      ) {
        if (_roomId != null) {
          _signaling.saveCallerCandidate(_roomId!, candidate);
        }
      });
      _roomId = roomId;

      // 4. Answer listen
      _subs.add(
        _signaling.listenForAnswer(
          roomId,
          _peerService.peer!,
          _onAnswerReceived,
        ),
      );

      // 5. Callee  ICE candidates  listen
      _subs.add(_signaling.listenCalleeCandidates(roomId, _peerService.peer!));

      _setState(CallState.waiting, 'Waiting for someone to join...');
    } catch (e) {
      _setError('Failed to create room: $e');
    }
  }

  // ── JOIN ROOM (Callee) ───────────────────────────────────
  Future<void> joinRoom(String roomId) async {
    final id = roomId.trim().toUpperCase();
    if (id.isEmpty) return;

    _setState(CallState.loading, 'Starting camera...');

    try {
      // 1. Camera/Mic
      final stream = await _peerService.getLocalMedia();
      localRenderer.srcObject = stream;
      notifyListeners();

      // 2. Peer
      await _peerService.createPeer(
        onRemoteStream: _onRemoteStream,
        onConnectionChange: _onConnectionStateChange,
      );

      _setState(CallState.loading, 'Joining room $id...');

      // 3. Firebase  offer , answer
      final joined = await _signaling.joinRoom(
        id,
        _peerService.peer!,
        (candidate) => _signaling.saveCalleeCandidate(id, candidate),
      );

      if (!joined) {
        _setError('Room "$id" not found!');
        return;
      }

      _roomId = id;

      // joinRoom  setRemoteDescription
      _remoteDescReady = true;
      await _applyPendingCandidates();

      // 4. Caller  ICE candidates listen
      _subs.add(_signaling.listenCallerCandidates(id, _peerService.peer!));

      _setState(CallState.connecting, 'Connecting...');
    } catch (e) {
      _setError('Failed to join room: $e');
    }
  }

  // ── END CALL ─────────────────────────────────────────────
  Future<void> endCall() async {
    // Subscriptions বন্ধ করো
    for (final sub in _subs) await sub.cancel();
    _subs.clear();

    // WebRTC cleanup
    await _peerService.dispose();

    // Renderer clear
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;

    // Pending candidates clear
    _pendingCandidates.clear();
    _remoteDescReady = false;

    // Firebase room delete
    if (_roomId != null) {
      await _signaling.deleteRoom(_roomId!);
    }

    // State reset
    _roomId = null;
    _isMuted = false;
    _isCameraOff = false;
    _hasRemoteVideo = false;

    _setState(CallState.idle, 'Ready');
  }

  // ── MUTE TOGGLE ──────────────────────────────────────────
  void toggleMute() {
    _isMuted = !_isMuted;
    _peerService.setMuted(_isMuted);
    notifyListeners();
  }

  // ── CAMERA TOGGLE ────────────────────────────────────────
  void toggleCamera() {
    _isCameraOff = !_isCameraOff;
    _peerService.setCameraEnabled(!_isCameraOff);
    notifyListeners();
  }

  // ── CAMERA SWITCH ────────────────────────────────────────
  void switchCamera() => _peerService.switchCamera();

  // ── PRIVATE: Remote Stream Handle ───────────────────────
  void _onRemoteStream(MediaStream stream) {
    debugPrint('[CallController] Remote stream received');
    remoteRenderer.srcObject = stream;
    _hasRemoteVideo = true;
    notifyListeners();
  }

  // ── PRIVATE: Connection State Change ────────────────────
  void _onConnectionStateChange(RTCPeerConnectionState state) {
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _setState(CallState.connected, '🟢 Connected');
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        _setState(CallState.connecting, '🔴 Disconnected');
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        _setState(CallState.error, '❌ Connection failed');
      case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
        _setState(CallState.idle, 'Closed');
      default:
        _setState(CallState.connecting, state.name);
    }
  }

  // ── PRIVATE: Answer Received ─────────────────────────────
  Future<void> _onAnswerReceived() async {
    debugPrint('[CallController] Answer received');
    _remoteDescReady = true;
    await _applyPendingCandidates();
    _setState(CallState.connecting, 'Answer received, connecting...');
  }

  // ── PRIVATE: Pending ICE Candidates Apply ────────────────
  Future<void> _applyPendingCandidates() async {
    if (_peerService.peer == null) return;
    for (final c in _pendingCandidates) {
      await _peerService.peer!.addCandidate(c);
    }
    _pendingCandidates.clear();
    debugPrint('[CallController] Applied pending candidates');
  }

  // ── PRIVATE: State Helpers ───────────────────────────────
  void _setState(CallState state, String message) {
    _callState = state;
    _statusMessage = message;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    _callState = CallState.error;
    _errorMessage = message;
    _statusMessage = message;
    notifyListeners();
  }

  // ── Dispose ──────────────────────────────────────────────
  @override
  Future<void> dispose() async {
    await endCall();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}