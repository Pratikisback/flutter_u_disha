// lib/Services/accounting_service.dart
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:pdf/widgets.dart' as pw;

class AccountingService {
  final _db = FirebaseFirestore.instance;

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  /// Add new transaction entry
  Future<void> addTransaction({
    required DateTime date,
    required String account,
    required String type, // Debit / Credit
    required double amount,
    String? description,
    String? paymentMode, // 🆕 payment mode support
  }) async {
    try {
      await _db
          .collection("users")
          .doc(uid)
          .collection("accountingEntries")
          .add({
        "date": Timestamp.fromDate(date),
        "account": account,
        "type": type,
        "amount": amount,
        "description": description ?? "",
        "paymentMode": paymentMode ?? "Cash", // 🆕 default Cash if null
        "createdAt": FieldValue.serverTimestamp(),
      });
      print("Transaction added successfully!");
    } catch (e) {
      print("Error adding transaction: $e");
    }
  }

  /// 🔹 Opening balance / Capital introduced (double entry)
  ///
  /// This will create:
  ///  - Debit  : [assetAccount] (default: Cash)
  ///  - Credit : [capitalAccount] (default: Owner's Capital)
  /// Both marked as isOpeningBalance = true
  Future<void> setOpeningBalance({
    required DateTime date,
    required double amount,
    String capitalAccount = "Owner's Capital",
    String assetAccount = "Cash",
  }) async {
    try {
      final userRef = _db.collection("users").doc(uid);
      final entriesRef = userRef.collection("accountingEntries");

      final batch = _db.batch();

      final baseData = <String, dynamic>{
        "date": Timestamp.fromDate(date),
        "amount": amount,
        "description": "Opening balance / capital introduced",
        "paymentMode": "Cash",
        "createdAt": FieldValue.serverTimestamp(),
        "isOpeningBalance": true,
      };

      // Debit: Asset (Cash / Bank etc.)
      final debitRef = entriesRef.doc();
      batch.set(debitRef, {
        ...baseData,
        "account": assetAccount,
        "type": "Debit",
      });

      // Credit: Owner's Capital
      final creditRef = entriesRef.doc();
      batch.set(creditRef, {
        ...baseData,
        "account": capitalAccount,
        "type": "Credit",
      });

      await batch.commit();
      print("Opening balance set successfully.");
    } catch (e) {
      print("Error setting opening balance: $e");
      rethrow;
    }
  }

  /// (Optional helper) Check if any opening balance exists
  Future<bool> hasOpeningBalance() async {
    try {
      final snap = await _db
          .collection("users")
          .doc(uid)
          .collection("accountingEntries")
          .where("isOpeningBalance", isEqualTo: true)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (e) {
      print("Error checking opening balance: $e");
      return false;
    }
  }

  /// Journal Entries (All)
  Stream<QuerySnapshot> getJournalEntries() {
    return _db
        .collection("users")
        .doc(uid)
        .collection("accountingEntries")
        .orderBy("date", descending: true)
        .snapshots();
  }

  /// Ledger for specific account (fetches all entries, filtering done in UI)
  Stream<QuerySnapshot> getLedgerEntriesNormalized(String accountName) {
    return _db
        .collection("users")
        .doc(uid)
        .collection("accountingEntries")
        .snapshots();
  }

  /// EXPORT: Journal → Excel (.xlsx)
  Future<void> exportJournalToExcel() async {
    if (kIsWeb) {
      // Web me yeh plugin nahi chalta
      print("Excel export not supported on Web (mobile pe run karo).");
      return;
    }

    try {
      final excel = Excel.createExcel();
      final sheet = excel['Journal'];

      // Header row (🆕 Payment Mode add kiya)
      sheet.appendRow([
        "Date",
        "Account",
        "Type",
        "Payment Mode",
        "Amount",
        "Description",
      ]);

      final snap = await _db
          .collection("users")
          .doc(uid)
          .collection("accountingEntries")
          .orderBy("date")
          .get();

      for (var doc in snap.docs) {
        final data = doc.data();

        final date = data["date"] is Timestamp
            ? (data["date"] as Timestamp)
            .toDate()
            .toString()
            .split(" ")
            .first
            : data["date"].toString();

        sheet.appendRow([
          date,
          data["account"] ?? "",
          data["type"] ?? "",
          data["paymentMode"] ?? "", // 🆕
          data["amount"].toString(),
          data["description"] ?? "",
        ]);
      }

      final dir = await getApplicationDocumentsDirectory();
      final path = "${dir.path}/u_disha_journal.xlsx";

      final fileBytes = excel.encode();
      if (fileBytes != null) {
        final file = File(path)
          ..createSync(recursive: true)
          ..writeAsBytesSync(fileBytes);
        print("Excel Saved At: ${file.path}");
        await OpenFilex.open(file.path);
      }
    } catch (e) {
      print("Excel Export Error: $e");
    }
  }

  /// EXPORT: Journal → PDF
  Future<void> exportJournalToPdf() async {
    if (kIsWeb) {
      print("PDF export not supported on Web (mobile pe run karo).");
      return;
    }

    try {
      final pdf = pw.Document();

      final snap = await _db
          .collection("users")
          .doc(uid)
          .collection("accountingEntries")
          .orderBy("date")
          .get();

      pdf.addPage(
        pw.MultiPage(
          build: (context) {
            final rows = <pw.TableRow>[
              // Header row (🆕 Payment Mode add)
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      "Date",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      "Account",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      "Type",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      "Payment Mode",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      "Amount",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      "Description",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ],
              ),
              ...snap.docs.map((doc) {
                final data = doc.data();
                final date = data["date"] is Timestamp
                    ? (data["date"] as Timestamp)
                    .toDate()
                    .toString()
                    .split(" ")
                    .first
                    : data["date"].toString();

                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(date),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                          (data["account"] ?? "").toString()),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child:
                      pw.Text((data["type"] ?? "").toString()),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                          (data["paymentMode"] ?? "").toString()),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        (data["amount"] ?? "").toString(),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        (data["description"] ?? "").toString(),
                      ),
                    ),
                  ],
                );
              }),
            ];

            return [
              pw.Text(
                "U-DISHA Journal Report",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                "Generated on: ${DateTime.now().toString().split(" ").first}",
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.SizedBox(height: 12),
              pw.Table(
                border: pw.TableBorder.all(width: 0.3),
                children: rows,
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      final dir = await getApplicationDocumentsDirectory();
      final path = "${dir.path}/u_disha_journal.pdf";
      final file = File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);

      print("PDF Saved At: ${file.path}");
      await OpenFilex.open(file.path);
    } catch (e) {
      print("PDF Export Error: $e");
    }
  }

  /// Delete a single journal / accounting entry by id
  Future<void> deleteJournalEntry(String entryId) async {
    try {
      await _db
          .collection("users")
          .doc(uid)
          .collection("accountingEntries")
          .doc(entryId)
          .delete();
      print("Journal entry deleted: $entryId");
    } catch (e) {
      print("Error deleting journal entry: $e");
    }
  }
}
