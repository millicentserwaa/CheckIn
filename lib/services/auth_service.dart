import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Current user
  static User? get currentUser => _auth.currentUser;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign up
  static Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String name,
    required DateTime dateOfBirth,
    required String gender,
    required bool hasHypertension,
    required bool hasDiabetes,
    required bool hasPriorStroke,
    required bool hasHeartFailure,
    required bool hasVascularDisease,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Save profile to Firestore
    await _db.collection('users').doc(credential.user!.uid).set({
      'name': name,
      'email': email,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'gender': gender,
      'hasHypertension': hasHypertension,
      'hasDiabetes': hasDiabetes,
      'hasPriorStroke': hasPriorStroke,
      'hasHeartFailure': hasHeartFailure,
      'hasVascularDisease': hasVascularDisease,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLogin': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  // Sign in
  static Future<UserCredential?> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Update last login
    await _db.collection('users').doc(credential.user!.uid).update({
      'lastLogin': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  // Sign out
  static Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get user profile from Firestore
  static Future<Map<String, dynamic>?> getUserProfile() async {
    if (currentUser == null) return null;
    final doc = await _db.collection('users').doc(currentUser!.uid).get();
    return doc.data();
  }

  // Update user profile
  static Future<void> updateUserProfile(Map<String, dynamic> data) async {
    if (currentUser == null) return;
    await _db.collection('users').doc(currentUser!.uid).update(data);
  }
}