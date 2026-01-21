import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthProvider extends ChangeNotifier {
  final _fireAuth = FirebaseAuth.instance;
  User? _user;
  bool _isLoading = false; // Changed to private
  String? _errorMessage; // Changed to private

  AuthProvider() {
    _fireAuth.authStateChanges().listen((User? user) {
      _user = user;
      notifyListeners();
    });
  }

  User? get user => _user;

  bool get isAuthenticated => _user != null;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get currentUserId => _user?.uid;

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // Method untuk login dengan Firebase
  Future<bool> login(String email, String password) async {
    _isLoading = true; // Use private variable
    _errorMessage = null; // Use private variable
    notifyListeners();

    try {
      await _fireAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _isLoading = false; // Use private variable
      notifyListeners();
      await storeUserEmail(); // Call this method after successful login/signup
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false; // Use private variable
      _errorMessage = e.message; // Use private variable
      notifyListeners();
      return false;
    }
  }

  // Method untuk register dengan Firebase
  Future<bool> register(String email, String password) async {
    _isLoading = true; // Use private variable
    _errorMessage = null; // Use private variable
    notifyListeners();

    try {
      await _fireAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      _isLoading = false; // Use private variable
      notifyListeners();
      await storeUserEmail(); // Call this method after successful login/signup
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false; // Use private variable
      _errorMessage = _getMessageFromErrorCode(e.code); // Use private variable
      notifyListeners();
      return false;
    }
  }

  // Method untuk mengkonversi kode error Firebase menjadi pesan yang mudah dibaca
  String _getMessageFromErrorCode(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Email sudah digunakan';
      case 'invalid-email':
        return 'Format email tidak valid';
      case 'weak-password':
        return 'Password terlalu lemah';
      case 'user-not-found':
        return 'User tidak ditemukan';
      case 'wrong-password':
        return 'Password salah';
      default:
        return 'Terjadi kesalahan';
    }
  }

  Future<void> logout() async {
    try {
      await _fireAuth.signOut();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to logout';
      notifyListeners();
    }
  }

  Future<String?> getUserEmail(String uid) async {
    try {
      // Get user document from Firestore
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (userDoc.exists) {
        return userDoc.data()?['email'] as String?;
      }

      // If not in Firestore, try getting from Authentication
      final userRecord = await FirebaseAuth.instance
          .fetchSignInMethodsForEmail(currentUser?.email ?? '');

      if (userRecord.isNotEmpty) {
        return currentUser?.email;
      }

      return null;
    } catch (e) {
      print('Error getting user email: $e');
      return null;
    }
  }

  Future<void> storeUserEmail() async {
    try {
      if (currentUser != null && currentUser!.email != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .set({
          'email': currentUser!.email,
        }, SetOptions(merge: true));
      }
    } catch (e) {
      print('Error storing user email: $e');
    }
  }
}
