// lib/Screens/scheme_details_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// 🎨 Same palette as accounting dashboard
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class SchemeDetailScreen extends StatefulWidget {
  final DocumentSnapshot doc;

  const SchemeDetailScreen({super.key, required this.doc});

  @override
  State<SchemeDetailScreen> createState() => _SchemeDetailScreenState();
}

class _SchemeDetailScreenState extends State<SchemeDetailScreen> {
  bool _isSaved = false;
  bool _loadingSaved = true;
  User? _user;

  // 🆕 Application tracking state
  String _appStatus =
      'not_applied'; // not_applied / applied / approved / rejected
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
          .collection('savedSchemes')
          .doc(widget.doc.id);

      final snap = await ref.get();

      if (!mounted) return;

      if (snap.exists) {
        final data =
            snap.data() as Map<String, dynamic>? ?? <String, dynamic>{};
        _isSaved = true;
        _appStatus = (data['status'] ?? 'not_applied').toString();
        final notes = (data['notes'] ?? '').toString().trim();
        _appNotes = notes.isEmpty ? null : notes;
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
        const SnackBar(content: Text("Login required to save schemes.")),
      );
      return;
    }

    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedSchemes')
        .doc(widget.doc.id);

    try {
      if (_isSaved) {
        await ref.delete();
        setState(() {
          _isSaved = false;
          _appStatus = 'not_applied';
          _appNotes = null;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Removed from saved schemes.")),
        );
      } else {
        await ref.set({
          'schemeId': widget.doc.id,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        setState(() => _isSaved = true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Scheme saved.")),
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
        .collection('savedSchemes')
        .doc(widget.doc.id);

    try {
      final data = <String, dynamic>{
        'schemeId': widget.doc.id,
        'status': status,
        'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
        'lastUpdatedAt': FieldValue.serverTimestamp(),
      };
      if (status != 'not_applied') {
        data['appliedAt'] = FieldValue.serverTimestamp();
      }

      await ref.set(data, SetOptions(merge: true));

      if (!mounted) return;

      setState(() {
        _isSaved = true;
        _appStatus = status;
        _appNotes =
        (notes ?? '').trim().isEmpty ? null : notes!.trim();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Application status updated.")),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not save application details.")),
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

  Future<void> _shareScheme(
      String title,
      String use,
      String portal,
      ) async {
    final buffer = StringBuffer()
      ..writeln(title)
      ..writeln()
      ..writeln(use);
    if (portal.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln("Apply here: $portal");
    }
    await Share.share(buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data() as Map<String, dynamic>? ?? {};

    final title = (data['title'] ?? "Scheme details").toString();
    final use = (data['use'] ?? "").toString();
    final enterpriseCategory =
    (data['enterprise_category'] ?? "").toString();
    final majorActivity =
    (data['major_activity'] ?? "").toString();
    final typeOfOrg =
    (data['type_of_organisation'] ?? "").toString();
    final documentsRequired =
    (data['documents_required'] ?? "").toString();
    final turnoverCriteria =
    (data['turnover_criteria'] ?? "").toString();
    final portal = (data['portal'] ?? "").toString();
    final id = data['id']?.toString() ?? widget.doc.id;

    final activityTags = majorActivity
        .split('/')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Scheme Details",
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
              tooltip: _isSaved ? "Remove from saved" : "Save scheme",
              onPressed: _toggleSaved,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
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
                  Text(
                    "Scheme ID: $id",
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
                  if (use.isNotEmpty)
                    Text(
                      use,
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
                      if (enterpriseCategory.isNotEmpty)
                        _pill(
                          icon: Icons.workspaces_outline,
                          label: enterpriseCategory,
                        ),
                      ...activityTags.map(
                            (t) => _pill(
                          icon: Icons.factory_rounded,
                          label: t,
                        ),
                      ),
                      if (typeOfOrg.isNotEmpty)
                        _pill(
                          icon: Icons.apartment_rounded,
                          label: typeOfOrg,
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

            // Eligibility
            _SectionCard(
              icon: Icons.verified_user_outlined,
              title: "Eligibility",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (enterpriseCategory.isNotEmpty)
                    _bulletLine(
                      "Enterprise Category: $enterpriseCategory",
                    ),
                  if (majorActivity.isNotEmpty)
                    _bulletLine("Major Activity: $majorActivity"),
                  if (typeOfOrg.isNotEmpty)
                    _bulletLine(
                      "Type of Organisation: $typeOfOrg",
                    ),
                  if (turnoverCriteria.isNotEmpty)
                    _bulletLine(
                      "Turnover Criteria: $turnoverCriteria",
                    ),
                ],
              ),
            ),

            if (documentsRequired.isNotEmpty) ...[
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.description_outlined,
                title: "Documents Required",
                child: _bulletOrParagraph(documentsRequired),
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
                              _shareScheme(title, use, portal),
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

            // 🆕 Application Tracking
            _buildApplicationSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationSection() {
    final user = _user;

    final statusLabel = () {
      switch (_appStatus) {
        case 'applied':
          return 'Applied';
        case 'approved':
          return 'Approved';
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
        case 'approved':
          return Colors.green.shade400;
        case 'rejected':
          return Colors.red.shade400;
        default:
          return mutedColor;
      }
    }();

    return _SectionCard(
      icon: Icons.track_changes_outlined,
      title: "Application tracking",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user == null) ...[
            const Text(
              "Login to track your application for this scheme.",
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
                      Icon(Icons.circle,
                          size: 8, color: statusColor),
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
            if (_appNotes != null)
              Text(
                _appNotes!,
                style: const TextStyle(
                  fontSize: 12,
                  color: mutedColor,
                ),
              )
            else
              const Text(
                "You can record when you applied, acknowledgement number, office visited, etc.",
                style: TextStyle(
                  fontSize: 12,
                  color: mutedColor,
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                _savingApplication ? null : _openApplicationBottomSheet,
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
                      : "Update application status",
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openApplicationBottomSheet() {
    String status = _appStatus;
    final notesController =
    TextEditingController(text: _appNotes ?? "");

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF020617),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final bottomInsets = MediaQuery.of(ctx).viewInsets.bottom;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInsets),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: StatefulBuilder(
              builder: (ctx, setSheetState) {
                Future<void> save() async {
                  await _saveApplicationDetails(
                    status: status,
                    notes: notesController.text,
                  );
                  if (mounted) Navigator.pop(context);
                }

                return Column(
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
                      "Track your scheme application",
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
                          value: 'approved',
                          child: Text("Approved / Sanctioned"),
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
                    TextField(
                      controller: notesController,
                      maxLines: 4,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText:
                        "Notes (where applied, ref no, officer, etc.)",
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: save,
                        child:
                        const Text("Save application details"),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  // 🔹 Small UI helpers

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

  Widget _bulletLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            "• ",
            style: TextStyle(
              fontSize: 14,
              color: Colors.white,
            ),
          ),
        ],
      ),
    )._withText(text);
  }

  Widget _bulletOrParagraph(String text) {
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

// Small extension just to safely attach text to bullet row
extension _BulletPadExt on Padding {
  Widget _withText(String text) {
    final row = child as Row;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: row.crossAxisAlignment!,
        children: [
          row.children.first,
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
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
