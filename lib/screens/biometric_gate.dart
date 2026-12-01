import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../utils/app_constants.dart';

/// Shows a lock screen when the app opens and only reveals [child] after the
/// phone's own biometric check (fingerprint / face) or its screen lock
/// (PIN / pattern / password) succeeds.
///
/// Faces and fingerprints are stored by Android, not by this app. Anything
/// enrolled in Settings > Security (old or new) works here automatically.
class BiometricGate extends StatefulWidget {
  const BiometricGate({super.key, required this.child});

  final Widget child;

  /// Call from anywhere (e.g. a Logout button) to show the lock screen again.
  static final ValueNotifier<int> relock = ValueNotifier<int>(0);

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate> {
  final _auth = LocalAuthentication();
  bool _unlocked = false;
  bool _checking = false;
  String _message = 'Verify your identity to open the app.';

  void _onRelock() {
    if (kIsWeb || !mounted) return;
    setState(() {
      _unlocked = false;
      _message = 'You are logged out. Verify to continue.';
    });
  }

  /// Best-effort: store the login time in Firestore (users/{uid}/logins).
  Future<void> _logLogin() async {
    try {
      if (Firebase.apps.isEmpty) return;
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
      if (user == null) return;
      await FirebaseFirestore.instance
          .collection('users').doc(user.uid).collection('logins')
          .add({'at': FieldValue.serverTimestamp(), 'method': 'app_open_lock'});
    } catch (_) {}
  }

  @override
  void dispose() {
    BiometricGate.relock.removeListener(_onRelock);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    BiometricGate.relock.addListener(_onRelock);
    if (kIsWeb) {
      // Biometrics are not available in a browser preview.
      _unlocked = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  Future<void> _unlock() async {
    if (_checking || _unlocked) return;
    setState(() {
      _checking = true;
      _message = 'Waiting for fingerprint or face...';
    });
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        // Phone has no biometrics and no screen lock, so there is nothing to check.
        if (mounted) setState(() => _unlocked = true);
        _logLogin();
        return;
      }
      // biometricOnly is false so the system prompt also offers the phone's
      // PIN / pattern / password if the face or fingerprint is not recognised
      // (for example after the user changed their face data).
      final ok = await _auth.authenticate(
        localizedReason: 'Unlock the LPU dashboard',
      );
      if (ok) _logLogin();
      if (!mounted) return;
      setState(() {
        _unlocked = ok;
        _message = ok ? '' : 'Not verified. Tap Unlock to try again.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not verify. Tap Unlock to try again.');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return widget.child;
    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/images/lpu_logo_transparent.png', width: 96, height: 96),
                const SizedBox(height: 18),
                const Text('LPU Campus',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: lpuMaroon)),
                const SizedBox(height: 8),
                Text(_message, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: lpuMaroon,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  ),
                  onPressed: _checking ? null : _unlock,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Unlock'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
