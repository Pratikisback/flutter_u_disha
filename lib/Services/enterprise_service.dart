import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EnterpriseService {
  final _db = FirebaseFirestore.instance;

  Future<DocumentSnapshot<Map<String, dynamic>>?> getEnterprise() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return null;

      final doc = await _db.collection('enterprises').doc(uid).get();
      return doc;
    } catch (e) {
      return null;
    }
  }

  Future<bool> saveEnterprise(Map<String, dynamic> data) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return false;

      await _db.collection('enterprises').doc(uid).set(
        data,
        SetOptions(merge: true),
      );

      return true;
    } catch (e) {
      return false;
    }
  }
}
