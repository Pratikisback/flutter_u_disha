// lib/Screens/profile_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'scheme_details_screen.dart';
import 'loan_details_screen.dart';
import 'udyam_form.dart'; // for editing business details

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;

  User? _user;
  Timestamp? _createdAt;

  // Business profile (enterprise) data
  Map<String, dynamic>? _enterprise;
  bool _enterpriseLoading = true;

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    _loadProfile();
    _loadEnterprise();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = _user;
      if (user == null) {
        _error = "User not logged in.";
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (doc.exists) {
          final data = doc.data() ?? {};
          _nameCtrl.text =
              (data['displayName'] ?? data['name'] ?? user.displayName ?? '')
                  .toString();
          _phoneCtrl.text =
              (data['phone'] ?? data['phoneNumber'] ?? '').toString();
          _createdAt = data['createdAt'] is Timestamp
              ? data['createdAt'] as Timestamp
              : null;
        } else {
          _nameCtrl.text = user.displayName ?? '';
          _phoneCtrl.text = user.phoneNumber ?? '';
          _createdAt = null;
        }
      }
    } catch (e) {
      _error = e.toString();
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
    });
  }

  // Load enterprise (business) profile
  Future<void> _loadEnterprise() async {
    setState(() {
      _enterpriseLoading = true;
    });

    try {
      final user = _user;
      if (user == null) {
        _enterprise = null;
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('enterprises')
            .doc(user.uid)
            .get();
        _enterprise = doc.data();
      }
    } catch (_) {
      _enterprise = null;
    }

    if (!mounted) return;
    setState(() {
      _enterpriseLoading = false;
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _user;
    if (user == null) return;

    setState(() {
      _saving = true;
    });

    try {
      final usersRef =
      FirebaseFirestore.instance.collection('users').doc(user.uid);

      await usersRef.set({
        'displayName': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': user.email,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await user.updateDisplayName(_nameCtrl.text.trim());

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile updated successfully.")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error updating profile: $e")),
      );
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
    });
  }

  String _formatCreatedAt() {
    if (_createdAt == null) return "-";
    final d = _createdAt!.toDate();
    return "${d.day.toString().padLeft(2, '0')}/"
        "${d.month.toString().padLeft(2, '0')}/"
        "${d.year}";
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : user == null
          ? const Center(
        child: Text(
          "No user logged in.",
          style: TextStyle(color: Colors.red),
        ),
      )
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                        color: Colors.red.shade800, fontSize: 13),
                  ),
                ),
              ],

              // 👤 Top card: basic user info
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.indigo.shade100,
                        child: Text(
                          (user.email ?? "U")
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nameCtrl.text.isEmpty
                                  ? "Your Name"
                                  : _nameCtrl.text,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email ?? "-",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Joined: ${_formatCreatedAt()}",
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 🏢 Business profile card
              _buildBusinessProfileCard(),

              const SizedBox(height: 20),

              // ✏️ Editable personal details
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Personal details",
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: "Full name",
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) {
                                if (v == null ||
                                    v.trim().isEmpty) {
                                  return "Please enter your name";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phoneCtrl,
                              decoration: const InputDecoration(
                                labelText: "Mobile number",
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (v) {
                                if (v == null ||
                                    v.trim().isEmpty) {
                                  return null; // optional
                                }
                                if (v.trim().length < 8) {
                                  return "Enter a valid number";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 🔖 Saved Schemes
              _SavedSchemesSection(userId: user.uid),

              const SizedBox(height: 16),

              // 💸 Saved Loans
              _SavedLoansSection(userId: user.uid),

              const SizedBox(height: 24),

              // Logout & save buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                        await FirebaseAuth.instance.signOut();
                        if (!mounted) return;
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text("Logout"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _saveProfile,
                      icon: _saving
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.check),
                      label: Text(
                        _saving ? "Saving..." : "Save changes",
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🧾 Business profile card builder
  Widget _buildBusinessProfileCard() {
    if (_enterpriseLoading) {
      return Card(
        elevation: 2,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 10),
              Text("Loading business profile..."),
            ],
          ),
        ),
      );
    }

    // No enterprise yet → show call to action
    if (_enterprise == null) {
      return Card(
        elevation: 2,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Business profile",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.grey.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "No Udyam / enterprise details yet.\n"
                          "Add your business details to get better scheme and loan suggestions.",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UdyamForm(
                                initialData: null,
                                fromProfile: true,
                              ),
                            ),
                          );
                          if (result == true) {
                            await _loadEnterprise();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "Business profile saved successfully."),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: const Text("Add business details"),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final name =
    (_enterprise!['enterpriseName'] ?? "Business Name").toString();
    final udyam = (_enterprise!['udyamNumber'] ?? "Not set").toString();

    // Support both new and old key names for backward compatibility
    final category = (_enterprise!['enterprise_category'] ??
        _enterprise!['category'] ??
        "")
        .toString();
    final activity = (_enterprise!['major_activity'] ??
        _enterprise!['activityType'] ??
        "")
        .toString();
    final orgType = (_enterprise!['type_of_organisation'] ??
        _enterprise!['orgType'] ??
        "")
        .toString();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.business_center_rounded, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: "Edit business details",
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UdyamForm(
                          initialData: _enterprise,
                          fromProfile: true,
                        ),
                      ),
                    );
                    if (result == true) {
                      await _loadEnterprise();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                          Text("Business profile updated successfully."),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "Udyam No: $udyam",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 6),
            if (category.isNotEmpty || activity.isNotEmpty || orgType.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (category.isNotEmpty)
                    _bizChip(Icons.work_outline, category),
                  if (activity.isNotEmpty)
                    _bizChip(Icons.factory_outlined, activity),
                  if (orgType.isNotEmpty)
                    _bizChip(Icons.apartment_outlined, orgType),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static Widget _bizChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade800),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// 🔖 Saved Schemes Section
class _SavedSchemesSection extends StatelessWidget {
  final String userId;

  const _SavedSchemesSection({required this.userId});

  @override
  Widget build(BuildContext context) {
    return _ProfileSectionCard(
      title: "Saved schemes",
      icon: Icons.bookmark_outline_rounded,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('savedSchemes')
            .orderBy('createdAt', descending: true)
            .limit(5)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }

          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return Text(
              "No schemes saved yet.\nSave useful schemes to see them here.",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            );
          }

          final savedDocs = snap.data!.docs;

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: savedDocs.length,
            separatorBuilder: (_, __) => const Divider(height: 10),
            itemBuilder: (context, index) {
              final savedDoc = savedDocs[index];
              final schemeId = savedDoc.id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('schemes')
                    .doc(schemeId)
                    .get(),
                builder: (context, schemeSnap) {
                  if (!schemeSnap.hasData || !schemeSnap.data!.exists) {
                    return ListTile(
                      dense: true,
                      title: Text(
                        "Scheme $schemeId",
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: const Text(
                        "Details not available",
                        style: TextStyle(fontSize: 11),
                      ),
                    );
                  }

                  final data =
                      schemeSnap.data!.data() as Map<String, dynamic>? ?? {};
                  final title =
                  (data['title'] ?? "Scheme $schemeId").toString();
                  final category =
                  (data['enterprise_category'] ?? "").toString();

                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.account_balance_outlined,
                        size: 20),
                    title: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: category.isEmpty
                        ? null
                        : Text(
                      category,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    trailing:
                    const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SchemeDetailScreen(doc: schemeSnap.data!),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

/// 💸 Saved Loans Section
class _SavedLoansSection extends StatelessWidget {
  final String userId;

  const _SavedLoansSection({required this.userId});

  @override
  Widget build(BuildContext context) {
    return _ProfileSectionCard(
      title: "Saved loans",
      icon: Icons.savings_outlined,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('savedLoans')
            .orderBy('createdAt', descending: true)
            .limit(5)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }

          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return Text(
              "No loans saved yet.\nSave suitable loan products to see them here.",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            );
          }

          final savedDocs = snap.data!.docs;

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: savedDocs.length,
            separatorBuilder: (_, __) => const Divider(height: 10),
            itemBuilder: (context, index) {
              final savedDoc = savedDocs[index];
              final loanId = savedDoc.id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('loans')
                    .doc(loanId)
                    .get(),
                builder: (context, loanSnap) {
                  if (!loanSnap.hasData || !loanSnap.data!.exists) {
                    return ListTile(
                      dense: true,
                      title: Text(
                        "Loan $loanId",
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: const Text(
                        "Details not available",
                        style: TextStyle(fontSize: 11),
                      ),
                    );
                  }

                  final data =
                      loanSnap.data!.data() as Map<String, dynamic>? ?? {};
                  final title = (data['loan_name'] ??
                      data['title'] ??
                      data['scheme'] ??
                      "Loan $loanId")
                      .toString();
                  final bankName = (data['bank_name'] ??
                      data['lender'] ??
                      data['institution'] ??
                      "")
                      .toString();

                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.account_balance_outlined,
                        size: 20),
                    title: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: bankName.isEmpty
                        ? null
                        : Text(
                      bankName,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    trailing:
                    const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LoanDetailScreen(doc: loanSnap.data!),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// Reusable wrapper card for sections inside profile
class _ProfileSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _ProfileSectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: Colors.indigo),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
