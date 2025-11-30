// lib/Screens/loan_detail_screen.dart
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// 🎨 Same palette as rest of dark UI
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class LoanDetailScreen extends StatefulWidget {
  final DocumentSnapshot doc;

  const LoanDetailScreen({super.key, required this.doc});

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  bool _isSaved = false;
  bool _loadingSaved = true;
  User? _user;

  // 🆕 Application tracking state
  String _appStatus =
      'not_applied'; // not_applied / applied / sanctioned / disbursed / rejected
  double? _appAmount;
  int? _appTenureMonths;
  String? _appNotes;
  bool _savingApplication = false;

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    final user = _user;
    if (user == null) {
      setState(() {
        _isSaved = false;
        _loadingSaved = false;
      });
      return;
    }

    try {
      final ref = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('savedLoans')
          .doc(widget.doc.id);

      final snap = await ref.get();

      if (!mounted) return;

      if (snap.exists) {
        final data =
            snap.data() as Map<String, dynamic>? ?? <String, dynamic>{};
        _isSaved = true;
        _appStatus = (data['status'] ?? 'not_applied').toString();
        final amt = data['appliedAmount'];
        if (amt is num) _appAmount = amt.toDouble();
        final t = data['tenureMonths'];
        if (t is int) _appTenureMonths = t;
        _appNotes = (data['notes'] ?? '').toString().trim().isEmpty
            ? null
            : data['notes'].toString();
      } else {
        _isSaved = false;
      }

      setState(() {
        _loadingSaved = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaved = false;
        _loadingSaved = false;
      });
    }
  }

  Future<void> _toggleSaved() async {
    final user = _user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Login required to save loans.")),
      );
      return;
    }

    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedLoans')
        .doc(widget.doc.id);

    try {
      if (_isSaved) {
        await ref.delete();
        setState(() {
          _isSaved = false;
          _appStatus = 'not_applied';
          _appAmount = null;
          _appTenureMonths = null;
          _appNotes = null;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Removed from saved loans.")),
        );
      } else {
        await ref.set({
          'loanId': widget.doc.id,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        setState(() => _isSaved = true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Loan saved.")),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not update saved state.")),
      );
    }
  }

  Future<void> _saveApplicationDetails({
    required String status,
    required double? amount,
    required int? tenureMonths,
    required String? notes,
  }) async {
    final user = _user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Login required to track application."),
        ),
      );
      return;
    }

    setState(() {
      _savingApplication = true;
    });

    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedLoans')
        .doc(widget.doc.id);

    try {
      final data = <String, dynamic>{
        'loanId': widget.doc.id,
        'status': status,
        'appliedAmount': amount,
        'tenureMonths': tenureMonths,
        'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
        'lastUpdatedAt': FieldValue.serverTimestamp(),
      };

      // If user has actually applied, set appliedAt if not set
      if (status != 'not_applied') {
        data['appliedAt'] = FieldValue.serverTimestamp();
      }

      await ref.set(data, SetOptions(merge: true));

      if (!mounted) return;

      setState(() {
        _isSaved = true; // ensure marked as saved
        _appStatus = status;
        _appAmount = amount;
        _appTenureMonths = tenureMonths;
        _appNotes = (notes ?? '').trim().isEmpty ? null : notes!.trim();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Application details updated."),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Could not save application details."),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _savingApplication = false);
      }
    }
  }

  Future<void> _openWebsite(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;

    Uri? uri = Uri.tryParse(trimmed);
    if (uri == null) return;

    if (!uri.hasScheme) {
      uri = Uri.parse("https://$trimmed");
    }

    try {
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open website.")),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not open website.")),
      );
    }
  }

  Future<void> _shareLoan(
      String title,
      String bankName,
      String purpose,
      String portal,
      ) async {
    final buffer = StringBuffer()
      ..writeln(title)
      ..writeln(bankName)
      ..writeln()
      ..writeln(purpose);
    if (portal.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln("Apply here: $portal");
    }
    await Share.share(buffer.toString());
  }

  double? _parseInterestRate(String raw) {
    if (raw.trim().isEmpty) return null;
    final match = RegExp(r'(\d+(\.\d+)?)').firstMatch(raw);
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data() as Map<String, dynamic>? ?? {};

    // 🔹 Common field mappings
    final title = (data['loan_name'] ??
        data['title'] ??
        data['scheme'] ??
        "Loan details")
        .toString();

    final bankName = (data['bank_name'] ??
        data['lender'] ??
        data['institution'] ??
        data['nodal_agency'] ??
        "")
        .toString();

    final purpose =
    (data['purpose'] ?? data['use'] ?? "").toString();

    final minAmount = (data['min_amount'] ??
        data['minLoan'] ??
        data['min_loan_amount'] ??
        "")
        .toString();

    final maxAmount = (data['max_amount'] ??
        data['maxLoan'] ??
        data['max_loan_amount'] ??
        "")
        .toString();

    final interestRate =
    (data['interest_rate'] ?? data['interest'] ?? "").toString();

    final tenure =
    (data['tenure'] ?? data['max_tenure'] ?? "").toString();

    final collateral =
    (data['collateral'] ?? data['security'] ?? "").toString();

    final margin =
    (data['margin'] ?? data['margin_money'] ?? "").toString();

    final processingFee =
    (data['processing_fee'] ?? "").toString();

    final repayment =
    (data['repayment'] ?? data['repayment_type'] ?? "").toString();

    final eligibility =
    (data['eligibility'] ?? data['eligibility_criteria'] ?? "").toString();

    final documents =
    (data['documents_required'] ?? data['documents'] ?? "").toString();

    final portal =
    (data['portal'] ?? data['apply_link'] ?? "").toString();

    final id = data['id']?.toString() ?? widget.doc.id;

    final parsedInterestRate = _parseInterestRate(interestRate);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Loan Details",
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          if (_loadingSaved)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.0),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: Icon(
                _isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_outline_rounded,
                color: _isSaved ? Colors.amber.shade400 : Colors.white70,
              ),
              tooltip: _isSaved ? "Remove from saved" : "Save loan",
              onPressed: _toggleSaved,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF4F46E5),
                    Color(0xFF6366F1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bankName.isNotEmpty)
                    Text(
                      bankName,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  Text(
                    "Loan ID: $id",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (purpose.isNotEmpty)
                    Text(
                      purpose,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (minAmount.isNotEmpty || maxAmount.isNotEmpty)
                        _pill(
                          icon: Icons.payments_outlined,
                          label: _amountText(minAmount, maxAmount),
                        ),
                      if (interestRate.isNotEmpty)
                        _pill(
                          icon: Icons.percent,
                          label: "$interestRate% interest (approx.)",
                        ),
                      if (tenure.isNotEmpty)
                        _pill(
                          icon: Icons.schedule_rounded,
                          label: "Tenure: $tenure",
                        ),
                      if (_isSaved)
                        _pill(
                          icon: Icons.bookmark_rounded,
                          label: "Saved",
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Key terms
            _SectionCard(
              icon: Icons.info_outline,
              title: "Key Terms",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (minAmount.isNotEmpty || maxAmount.isNotEmpty)
                    _bulletLine(
                      "Loan Amount: ${_amountText(minAmount, maxAmount)}",
                    ),
                  if (interestRate.isNotEmpty)
                    _bulletLine("Interest Rate: $interestRate%"),
                  if (tenure.isNotEmpty)
                    _bulletLine("Tenure: $tenure"),
                  if (margin.isNotEmpty)
                    _bulletLine("Margin: $margin"),
                  if (processingFee.isNotEmpty)
                    _bulletLine("Processing Fee: $processingFee"),
                  if (repayment.isNotEmpty)
                    _bulletLine("Repayment: $repayment"),
                ],
              ),
            ),

            if (collateral.isNotEmpty) ...[
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.security_outlined,
                title: "Collateral / Security",
                child: Text(
                  collateral,
                  style: const TextStyle(
                    color: mutedColor,
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
              ),
            ],

            if (eligibility.isNotEmpty) ...[
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.verified_user_outlined,
                title: "Eligibility",
                child: _bulletOrParagraph(eligibility),
              ),
            ],

            if (documents.isNotEmpty) ...[
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.description_outlined,
                title: "Documents Required",
                child: _bulletOrParagraph(documents),
              ),
            ],

            if (portal.isNotEmpty) ...[
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.how_to_reg_outlined,
                title: "How to Apply",
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.link,
                          size: 16,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            portal,
                            style: const TextStyle(
                              color: accentColor,
                              decoration: TextDecoration.underline,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _openWebsite(portal),
                          icon: const Icon(
                            Icons.open_in_new,
                            size: 16,
                          ),
                          label: const Text("Open portal"),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: portal),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Link copied to clipboard."),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text("Copy link"),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _shareLoan(title, bankName, purpose, portal),
                          icon: const Icon(Icons.share, size: 16),
                          label: const Text("Share"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // 🆕 Application tracking + EMI helper
            _buildApplicationSection(parsedInterestRate),

            const SizedBox(height: 16),

            // All data debug panel
            _SectionCard(
              icon: Icons.list_alt_outlined,
              title: "All Loan Information",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: data.entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${e.key}: ",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            "${e.value}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: mutedColor,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationSection(double? parsedInterestRate) {
    final user = _user;
    final statusLabel = () {
      switch (_appStatus) {
        case 'applied':
          return 'Applied';
        case 'sanctioned':
          return 'Sanctioned';
        case 'disbursed':
          return 'Disbursed';
        case 'rejected':
          return 'Rejected';
        default:
          return 'Not applied';
      }
    }();

    final statusColor = () {
      switch (_appStatus) {
        case 'applied':
          return Colors.blue.shade400;
        case 'sanctioned':
          return Colors.orange.shade400;
        case 'disbursed':
          return Colors.green.shade400;
        case 'rejected':
          return Colors.red.shade400;
        default:
          return mutedColor;
      }
    }();

    return _SectionCard(
      icon: Icons.track_changes_outlined,
      title: "Application & EMI",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user == null) ...[
            const Text(
              "Login to track your application and calculate EMI for this loan.",
              style: TextStyle(fontSize: 12, color: mutedColor),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Please login from the main screen."),
                  ),
                );
              },
              icon: const Icon(Icons.login, size: 16),
              label: const Text("Login to track"),
            ),
          ] else ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 8,
                        color: statusColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_appAmount != null || _appTenureMonths != null)
              Text(
                [
                  if (_appAmount != null)
                    "Applied amount: ₹${_appAmount!.toStringAsFixed(0)}",
                  if (_appTenureMonths != null)
                    "Tenure: ${_appTenureMonths} months",
                ].join(" • "),
                style: const TextStyle(
                  fontSize: 12,
                  color: mutedColor,
                ),
              ),
            if (_appNotes != null) ...[
              const SizedBox(height: 4),
              Text(
                _appNotes!,
                style: const TextStyle(
                  fontSize: 12,
                  color: mutedColor,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _savingApplication
                        ? null
                        : () => _openApplicationBottomSheet(parsedInterestRate),
                    icon: _savingApplication
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.edit_note, size: 18),
                    label: Text(
                      _savingApplication
                          ? "Saving..."
                          : "Update / Track Application & EMI",
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
            if (parsedInterestRate == null)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  "Note: Interest rate not clearly defined in data, EMI will use your own rate if needed.",
                  style: TextStyle(
                    fontSize: 11,
                    color: mutedColor,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _openApplicationBottomSheet(double? parsedInterestRate) {
    final amountController = TextEditingController(
      text: _appAmount != null ? _appAmount!.toStringAsFixed(0) : '',
    );
    final tenureController = TextEditingController(
      text: _appTenureMonths != null ? _appTenureMonths.toString() : '',
    );
    final notesController = TextEditingController(
      text: _appNotes ?? '',
    );
    String status = _appStatus;
    double? calculatedEmi;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF020617),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> calcEmi() async {
              final amt = double.tryParse(amountController.text.trim());
              final t = int.tryParse(tenureController.text.trim());
              final rate = parsedInterestRate;

              if (amt == null || amt <= 0 || t == null || t <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "Enter a valid loan amount and tenure (in months) to calculate EMI.",
                    ),
                  ),
                );
                return;
              }

              final r = (rate ?? 10) / 12 / 100; // monthly rate
              final n = t;
              final emi = r == 0
                  ? amt / n
                  : amt * r * pow(1 + r, n) / (pow(1 + r, n) - 1);

              setSheetState(() {
                calculatedEmi = emi;
              });
            }

            Future<void> save() async {
              final amt = double.tryParse(amountController.text.trim());
              final t = int.tryParse(tenureController.text.trim());

              await _saveApplicationDetails(
                status: status,
                amount: amt,
                tenureMonths: t,
                notes: notesController.text,
              );

              if (mounted) Navigator.pop(context);
            }

            final bottomInsets = MediaQuery.of(ctx).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.only(
                bottom: bottomInsets,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const Text(
                      "Track application & calculate EMI",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: status,
                      dropdownColor: const Color(0xFF020617),
                      decoration: const InputDecoration(
                        labelText: "Application status",
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'not_applied',
                          child: Text("Not applied"),
                        ),
                        DropdownMenuItem(
                          value: 'applied',
                          child: Text("Applied"),
                        ),
                        DropdownMenuItem(
                          value: 'sanctioned',
                          child: Text("Sanctioned"),
                        ),
                        DropdownMenuItem(
                          value: 'disbursed',
                          child: Text("Disbursed"),
                        ),
                        DropdownMenuItem(
                          value: 'rejected',
                          child: Text("Rejected"),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setSheetState(() {
                          status = v;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: amountController,
                            keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: false,
                            ),
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              labelText: "Applied amount (₹)",
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: tenureController,
                            keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: false,
                            ),
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              labelText: "Tenure (months)",
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: "Notes (branch visit, ref no, etc.)",
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: calcEmi,
                          icon: const Icon(Icons.calculate, size: 16),
                          label: const Text("Calculate EMI"),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          parsedInterestRate != null
                              ? "Using approx. $parsedInterestRate% p.a."
                              : "Using default rate if not available.",
                          style: const TextStyle(
                            fontSize: 11,
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ),
                    if (calculatedEmi != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Approx. EMI: ₹${calculatedEmi!.toStringAsFixed(0)} / month",
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: save,
                        child: const Text("Save application details"),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static String _amountText(String minAmount, String maxAmount) {
    if (minAmount.isEmpty && maxAmount.isEmpty) {
      return "As per scheme norms";
    }
    if (minAmount.isNotEmpty && maxAmount.isNotEmpty) {
      return "₹$minAmount – ₹$maxAmount";
    }
    if (minAmount.isNotEmpty) return "From ₹$minAmount";
    return "Up to ₹$maxAmount";
  }

  static Widget _pill({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }

  static Widget _bulletLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "• ",
            style: TextStyle(
              fontSize: 14,
              color: Colors.white,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: mutedColor,
                height: 1.4,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _bulletOrParagraph(String text) {
    final parts = text
        .split(RegExp(r'[,\n•\-]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.length <= 1) {
      return Text(
        text,
        style: const TextStyle(
          color: mutedColor,
          height: 1.4,
          fontSize: 13,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: parts.map(_bulletLine).toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
