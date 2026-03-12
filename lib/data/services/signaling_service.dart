import 'dart:async';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/webrtc_constants.dart';

class SignalingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference _roomRef(String roomId) =>
      _db.collection(WebRTCConstants.roomsCollection).doc(roomId);

  Future<String> createRoom(
    RTCPeerConnection peer,
    Function(RTCIceCandidate) onIceCandidate,
  ) async {
    final roomId = const Uuid().v4().substring(0, 8).toUpperCase();
    final ref = _roomRef(roomId);

    // Room
    await ref.set({
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'waiting',
    });

    // ICE candidates → Firebase এ save
    peer.onIceCandidate = (candidate) => onIceCandidate(candidate);

    // Offer Create
    final offer = await peer.createOffer(WebRTCConstants.offerConstraints);

    // setLocalDescription , Firebase
    await peer.setLocalDescription(offer);

    await ref.update({
      'offer': {'type': offer.type, 'sdp': offer.sdp},
    });

    return roomId;
  }

  Future<bool> joinRoom(
    String roomId,
    RTCPeerConnection peer,
    Function(RTCIceCandidate) onIceCandidate,
  ) async {
    final ref = _roomRef(roomId);
    final snap = await ref.get();

    if (!snap.exists) return false;

    final data = snap.data() as Map<String, dynamic>;
    if (data['offer'] == null) return false;

    peer.onIceCandidate = (candidate) => onIceCandidate(candidate);

    // Caller Offer  remote description
    final offerData = data['offer'];
    await peer.setRemoteDescription(
      RTCSessionDescription(offerData['sdp'], offerData['type']),
    );

    // Answer local description
    final answer = await peer.createAnswer();
    await peer.setLocalDescription(answer);

    // Answer Firebase
    await ref.update({
      'answer': {'type': answer.type, 'sdp': answer.sdp},
      'status': 'connected',
    });

    return true;
  }

  // ── ICE Candidate Save  ───────────────────────────────
  Future<void> saveCallerCandidate(
    String roomId,
    RTCIceCandidate candidate,
  ) async {
    await _roomRef(roomId)
        .collection(WebRTCConstants.callerCandidates)
        .add(_candidateToMap(candidate));
  }

  Future<void> saveCalleeCandidate(
    String roomId,
    RTCIceCandidate candidate,
  ) async {
    await _roomRef(roomId)
        .collection(WebRTCConstants.calleeCandidates)
        .add(_candidateToMap(candidate));
  }

  Map<String, dynamic> _candidateToMap(RTCIceCandidate c) => {
    'candidate': c.candidate,
    'sdpMid': c.sdpMid,
    'sdpMLineIndex': c.sdpMLineIndex,
  };

  // ── Answer  Listen  (Caller) ──────────────
  StreamSubscription listenForAnswer(
    String roomId,
    RTCPeerConnection peer,
    VoidCallback onAnswerReceived,
  ) {
    return _roomRef(roomId).snapshots().listen((snap) async {
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      if (data['answer'] == null) return;

      //  set
      final remoteDesc = await peer.getRemoteDescription();
      if (remoteDesc != null) return;

      await peer.setRemoteDescription(
        RTCSessionDescription(data['answer']['sdp'], data['answer']['type']),
      );
      onAnswerReceived();
    });
  }

  // ── Callee ICE Listen (Caller ) ───────────────
  StreamSubscription listenCalleeCandidates(
    String roomId,
    RTCPeerConnection peer,
  ) {
    return _roomRef(roomId)
        .collection(WebRTCConstants.calleeCandidates)
        .snapshots()
        .listen((snap) => _applyNewCandidates(snap, peer));
  }

  // ── Caller  ICE Listen  (Callee) ───────────────
  StreamSubscription listenCallerCandidates(
    String roomId,
    RTCPeerConnection peer,
  ) {
    return _roomRef(roomId)
        .collection(WebRTCConstants.callerCandidates)
        .snapshots()
        .listen((snap) => _applyNewCandidates(snap, peer));
  }

  void _applyNewCandidates(QuerySnapshot snap, RTCPeerConnection peer) {
    for (final change in snap.docChanges) {
      if (change.type == DocumentChangeType.added) {
        final d = change.doc.data() as Map<String, dynamic>;
        peer.addCandidate(
          RTCIceCandidate(d['candidate'], d['sdpMid'], d['sdpMLineIndex']),
        );
      }
    }
  }

  // ── Room Delete  ──────────────────────────────────────
  Future<void> deleteRoom(String roomId) async {
    final ref = _roomRef(roomId);
    for (final sub in [
      WebRTCConstants.callerCandidates,
      WebRTCConstants.calleeCandidates,
    ]) {
      final docs = await ref.collection(sub).get();
      for (final doc in docs.docs) {
        await doc.reference.delete();
      }
    }
    await ref.delete();
  }
}
