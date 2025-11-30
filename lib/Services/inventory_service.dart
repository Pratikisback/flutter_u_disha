import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InventoryService {
  final _db = FirebaseFirestore.instance;

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get _itemsCol =>
      _db.collection('users').doc(uid).collection('inventoryItems');

  /// Add or update item
  Future<void> upsertItem({
    String? id,
    required String name,
    required String sku,
    required String category,
    required String unit,
    required double currentStock,
    double? minStock,
    String? notes,
  }) async {
    final baseData = <String, dynamic>{
      'name': name,
      'sku': sku,
      'category': category,
      'unit': unit,
      'currentStock': currentStock,
      'minStock': minStock ?? 0,
      'notes': notes ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (id == null) {
      // New item: also set createdAt
      await _itemsCol.add({
        ...baseData,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Existing item: merge updates
      await _itemsCol.doc(id).set(baseData, SetOptions(merge: true));
    }
  }

  Future<void> deleteItem(String id) async {
    await _itemsCol.doc(id).delete();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getItemsStream() {
    // Base ordering by name; UI applies additional sort client-side
    return _itemsCol.orderBy('name').snapshots();
  }

  /// Adjust stock (for future stock in/out log)
  ///
  /// For MVP: just updates currentStock and updatedAt.
  /// Future: from here you can also write into a `stockLogs` subcollection.
  Future<void> adjustStock(String id, double newStock) async {
    await _itemsCol.doc(id).set({
      'currentStock': newStock,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
