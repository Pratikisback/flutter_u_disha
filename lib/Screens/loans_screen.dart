// lib/Screens/loans_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'loan_details_screen.dart';

// 🔹 Same palette as accounting_dashboard_screen.dart
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class LoansScreen extends StatefulWidget {
  /// 🆕 For assistant navigation: directly open in "Saved only" view
  final bool showSavedOnly;

  const LoansScreen({super.key, this.showSavedOnly = false});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _search = "";
  bool _showOnlySaved = false; // All vs Saved only

  @override
  void initState() {
    super.initState();
    _showOnlySaved = widget.showSavedOnly;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesSearch(Map<String, dynamic> data) {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return true;

    // search against all values combined, so koi bhi field ho kaam aa jaaye
    final blob = data.values
        .map((e) => e?.toString().toLowerCase() ?? "")
        .join(" ");

    return blob.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final loansQuery =
    FirebaseFirestore.instance.collection('loans'); // <- collection name
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Loans & Credit",
          style: TextStyle(
            color: Colors.white,
          ),
        ),
      ),
      body: Column(
        children: [
          // 🔍 Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search loans (bank, purpose, category...)",
                hintStyle: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 13,
                ),
                prefixIcon:
                const Icon(Icons.search, color: Colors.white70, size: 20),
                filled: true,
                fillColor: const Color(0xFF020617),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF1F2937)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF1F2937)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                  const BorderSide(color: accentColor, width: 1.3),
                ),
              ),
              onChanged: (value) {
                setState(() => _search = value);
              },
            ),
          ),

          // Saved filter chips (sirf logged-in user ke liye)
          if (user != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text(
                      "All loans",
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: !_showOnlySaved,
                    onSelected: (_) {
                      setState(() => _showOnlySaved = false);
                    },
                    selectedColor: accentColor,
                    backgroundColor: const Color(0xFF020617),
                    labelStyle: TextStyle(
                      color: !_showOnlySaved ? Colors.white : mutedColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text(
                      "Saved only",
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: _showOnlySaved,
                    onSelected: (_) {
                      setState(() => _showOnlySaved = true);
                    },
                    selectedColor: accentColor,
                    backgroundColor: const Color(0xFF020617),
                    labelStyle: TextStyle(
                      color: _showOnlySaved ? Colors.white : mutedColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: user == null
                ? _buildLoansList(
              loansQuery: loansQuery,
              savedIds: const <String>{},
              user: null,
            )
                : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('savedLoans')
                  .snapshots(),
              builder: (context, savedSnap) {
                final savedIds = <String>{};
                if (savedSnap.hasData) {
                  for (final d in savedSnap.data!.docs) {
                    savedIds.add(d.id); // doc id == loanId
                  }
                }
                return _buildLoansList(
                  loansQuery: loansQuery,
                  savedIds: savedIds,
                  user: user,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoansList({
    required Query loansQuery,
    required Set<String> savedIds,
    required User? user,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: loansQuery.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                "No loan products available right now.\nPlease check again later.",
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor),
              ),
            ),
          );
        }

        final allDocs = snapshot.data!.docs;

        // 🔍 Search filter
        var filteredDocs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          return _matchesSearch(data);
        }).toList();

        // Saved-only filter
        final onlySaved = _showOnlySaved && user != null;
        if (onlySaved) {
          filteredDocs =
              filteredDocs.where((doc) => savedIds.contains(doc.id)).toList();
        }

        if (filteredDocs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                onlySaved
                    ? "You have no saved loans matching this search."
                    : "No loans match your search.\nTry different keywords.",
                textAlign: TextAlign.center,
                style: const TextStyle(color: mutedColor),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          itemCount: filteredDocs.length,
          itemBuilder: (context, index) {
            final doc = filteredDocs[index];
            final data = doc.data() as Map<String, dynamic>? ?? {};

            // Common field guesses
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

            final isSaved = savedIds.contains(doc.id);

            return _LoanCard(
              title: title,
              bankName: bankName,
              purpose: purpose,
              minAmount: minAmount,
              maxAmount: maxAmount,
              interestRate: interestRate,
              tenure: tenure,
              isSaved: isSaved,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LoanDetailScreen(doc: doc),
                  ),
                );
              },
              onToggleSaved: () =>
                  _toggleSavedLoan(user, doc.id, isSaved),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleSavedLoan(
      User? user,
      String loanId,
      bool isCurrentlySaved,
      ) async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Login required to save loans."),
        ),
      );
      return;
    }

    final savedRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedLoans')
        .doc(loanId);

    try {
      if (isCurrentlySaved) {
        await savedRef.delete();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Removed from saved loans.")),
        );
      } else {
        await savedRef.set({
          'loanId': loanId,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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
}

class _LoanCard extends StatelessWidget {
  final String title;
  final String bankName;
  final String purpose;
  final String minAmount;
  final String maxAmount;
  final String interestRate;
  final String tenure;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  const _LoanCard({
    required this.title,
    required this.bankName,
    required this.purpose,
    required this.minAmount,
    required this.maxAmount,
    required this.interestRate,
    required this.tenure,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSaved,
  });

  @override
  Widget build(BuildContext context) {
    String amountText() {
      if (minAmount.isEmpty && maxAmount.isEmpty) {
        return "As per scheme norms";
      }
      if (minAmount.isNotEmpty && maxAmount.isNotEmpty) {
        return "₹$minAmount – ₹$maxAmount";
      }
      if (minAmount.isNotEmpty) return "From ₹$minAmount";
      return "Up to ₹$maxAmount";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title + bank + save icon
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                        if (bankName.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            bankName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: mutedColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: onToggleSaved,
                    icon: Icon(
                      isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      color: isSaved ? Colors.amber.shade400 : mutedColor,
                    ),
                    tooltip:
                    isSaved ? "Remove from saved" : "Save this loan",
                  ),
                ],
              ),

              const SizedBox(height: 8),

              if (purpose.isNotEmpty)
                Text(
                  purpose,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: mutedColor,
                  ),
                ),

              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.payments_outlined,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            amountText(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (interestRate.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.percent,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "$interestRate%",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (tenure.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          tenure,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onTap,
                  style: TextButton.styleFrom(
                    foregroundColor: accentColor,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  icon:
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text("View details"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
