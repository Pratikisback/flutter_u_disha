// lib/Screens/schemes_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'scheme_details_screen.dart';

// 🔹 Same palette as AccountingDashboard
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class SchemesScreen extends StatefulWidget {
  /// 🆕 For assistant navigation: directly open in "Saved only" mode
  final bool showSavedOnly;

  const SchemesScreen({super.key, this.showSavedOnly = false});

  @override
  State<SchemesScreen> createState() => _SchemesScreenState();
}

class _SchemesScreenState extends State<SchemesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _search = "";
  String _tagFilter =
      "All"; // All / Central / State / Women / SC/ST / Manufacturing / Services
  bool _showOnlySaved = false; // All vs Saved only

  @override
  void initState() {
    super.initState();
    // 🆕 If assistant ne Saved mode se open kiya ho
    _showOnlySaved = widget.showSavedOnly;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilter(Map<String, dynamic> data) {
    final q = _search.trim().toLowerCase();

    final name = (data['name'] ??
        data['schemeName'] ??
        data['title'] ??
        "")
        .toString();
    final shortDesc =
    (data['shortDescription'] ?? data['description'] ?? "").toString();
    final category = (data['category'] ?? "").toString();
    final target = (data['target'] ?? "").toString();
    final tagsListRaw = data['tags'];

    final List<String> tags = tagsListRaw is List
        ? tagsListRaw.map((e) => e.toString().toLowerCase()).toList()
        : <String>[];

    // 🔍 search (name + desc + category + target)
    if (q.isNotEmpty) {
      final blob = (name + shortDesc + category + target).toLowerCase();
      if (!blob.contains(q)) return false;
    }

    // 🎛 tag filter
    if (_tagFilter == "All") return true;

    final tag = _tagFilter.toLowerCase();

    if (tag == "central") {
      if (category.toLowerCase().contains("central") ||
          tags.contains("central")) return true;
      return false;
    }

    if (tag == "state") {
      if (category.toLowerCase().contains("state") ||
          tags.contains("state")) return true;
      return false;
    }

    if (tag == "women") {
      if (tags.contains("women") ||
          target.toLowerCase().contains("women")) return true;
      return false;
    }

    if (tag == "sc/st") {
      if (tags.contains("sc") ||
          tags.contains("st") ||
          tags.contains("sc/st") ||
          target.toLowerCase().contains("sc") ||
          target.toLowerCase().contains("st")) return true;
      return false;
    }

    if (tag == "manufacturing") {
      if (category.toLowerCase().contains("manufacturing") ||
          tags.contains("manufacturing")) return true;
      return false;
    }

    if (tag == "services") {
      if (category.toLowerCase().contains("service") ||
          tags.contains("services")) return true;
      return false;
    }

    return true;
  }

  Future<void> _toggleSavedScheme(
      User? user,
      String schemeId,
      bool isCurrentlySaved,
      ) async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Login required to save schemes."),
        ),
      );
      return;
    }

    final savedRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedSchemes')
        .doc(schemeId);

    try {
      if (isCurrentlySaved) {
        await savedRef.delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Removed from saved schemes.")),
        );
      } else {
        await savedRef.set({
          'schemeId': schemeId,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)); // merge to keep application fields
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Scheme saved.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not update saved state.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final schemesRef = FirebaseFirestore.instance.collection('schemes');
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        title: const Text(
          "Government Schemes",
          style: TextStyle(
            color: Colors.white,
          ),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // 🔍 Search + chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchField(),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _SchemeFilterChip(
                        label: "All",
                        isSelected: _tagFilter == "All",
                        onTap: () => setState(() => _tagFilter = "All"),
                      ),
                      const SizedBox(width: 8),
                      _SchemeFilterChip(
                        label: "Central",
                        isSelected: _tagFilter == "Central",
                        onTap: () => setState(() => _tagFilter = "Central"),
                      ),
                      const SizedBox(width: 8),
                      _SchemeFilterChip(
                        label: "State",
                        isSelected: _tagFilter == "State",
                        onTap: () => setState(() => _tagFilter = "State"),
                      ),
                      const SizedBox(width: 8),
                      _SchemeFilterChip(
                        label: "Women",
                        isSelected: _tagFilter == "Women",
                        onTap: () => setState(() => _tagFilter = "Women"),
                      ),
                      const SizedBox(width: 8),
                      _SchemeFilterChip(
                        label: "SC/ST",
                        isSelected: _tagFilter == "SC/ST",
                        onTap: () => setState(() => _tagFilter = "SC/ST"),
                      ),
                      const SizedBox(width: 8),
                      _SchemeFilterChip(
                        label: "Manufacturing",
                        isSelected: _tagFilter == "Manufacturing",
                        onTap: () =>
                            setState(() => _tagFilter = "Manufacturing"),
                      ),
                      const SizedBox(width: 8),
                      _SchemeFilterChip(
                        label: "Services",
                        isSelected: _tagFilter == "Services",
                        onTap: () => setState(() => _tagFilter = "Services"),
                      ),
                    ],
                  ),
                ),
                // Saved-only filter (only if logged in)
                if (user != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text(
                          "All schemes",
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
                ],
              ],
            ),
          ),

          const SizedBox(height: 4),

          // 📜 list (with savedSchemes support if logged in)
          Expanded(
            child: user == null
                ? _buildSchemesList(
              schemesRef: schemesRef,
              savedIds: const <String>{},
              user: null,
            )
                : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('savedSchemes')
                  .snapshots(),
              builder: (context, savedSnap) {
                if (savedSnap.connectionState ==
                    ConnectionState.waiting) {
                  // still show schemes even if saved snapshot is loading
                  return _buildSchemesList(
                    schemesRef: schemesRef,
                    savedIds: const <String>{},
                    user: user,
                  );
                }

                final savedIds = <String>{};
                if (savedSnap.hasData) {
                  for (final d in savedSnap.data!.docs) {
                    savedIds.add(d.id); // doc id == schemeId
                  }
                }

                return _buildSchemesList(
                  schemesRef: schemesRef,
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

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: "Search schemes (name, sector, target)...",
        hintStyle: const TextStyle(
          color: Color(0xFF6B7280),
          fontSize: 13,
        ),
        prefixIcon: const Icon(Icons.search, color: Colors.white70, size: 20),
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
          borderSide: const BorderSide(color: accentColor, width: 1.3),
        ),
      ),
      onChanged: (value) {
        setState(() => _search = value);
      },
    );
  }

  Widget _buildSchemesList({
    required CollectionReference schemesRef,
    required Set<String> savedIds,
    required User? user,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: schemesRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                "No schemes available right now.\nPlease check again later.",
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor),
              ),
            ),
          );
        }

        final allDocs = snapshot.data!.docs;
        var filteredDocs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          return _matchesFilter(data);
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
                    ? "You have no saved schemes matching this search/filter."
                    : "No schemes match your search/filter.\nTry changing filters.",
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

            final title = (data['name'] ??
                data['schemeName'] ??
                data['title'] ??
                "Unnamed Scheme")
                .toString();

            final category = (data['category'] ?? "General").toString();
            final shortDesc =
            (data['shortDescription'] ?? data['description'] ?? "")
                .toString();

            final minAmount =
            (data['minAmount'] ?? data['minLoan'] ?? "").toString();
            final maxAmount =
            (data['maxAmount'] ?? data['maxLoan'] ?? "").toString();
            final interest =
            (data['interestRate'] ?? "").toString(); // string / num both

            final tagsRaw = data['tags'];
            final List<String> tags = tagsRaw is List
                ? tagsRaw.map((e) => e.toString()).toList()
                : <String>[];

            final isSaved = savedIds.contains(doc.id);

            return _SchemeCard(
              title: title,
              category: category,
              shortDescription: shortDesc,
              minAmount: minAmount,
              maxAmount: maxAmount,
              interestRate: interest,
              tags: tags,
              isSaved: isSaved,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SchemeDetailScreen(
                      doc: doc,
                    ),
                  ),
                );
              },
              onToggleSaved: () =>
                  _toggleSavedScheme(user, doc.id, isSaved),
            );
          },
        );
      },
    );
  }
}

class _SchemeCard extends StatelessWidget {
  final String title;
  final String category;
  final String shortDescription;
  final String minAmount;
  final String maxAmount;
  final String interestRate;
  final List<String> tags;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  const _SchemeCard({
    required this.title,
    required this.category,
    required this.shortDescription,
    required this.minAmount,
    required this.maxAmount,
    required this.interestRate,
    required this.tags,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSaved,
  });

  @override
  Widget build(BuildContext context) {
    final muted = mutedColor;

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
              // Title + category + save icon
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          category,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      IconButton(
                        iconSize: 20,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: onToggleSaved,
                        icon: Icon(
                          isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_outline_rounded,
                          color: isSaved ? Colors.amber.shade400 : muted,
                        ),
                        tooltip: isSaved
                            ? "Remove from saved"
                            : "Save this scheme",
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 8),

              if (shortDescription.isNotEmpty)
                Text(
                  shortDescription,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),

              const SizedBox(height: 10),

              Row(
                children: [
                  if (minAmount.isNotEmpty || maxAmount.isNotEmpty)
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _amountText(minAmount, maxAmount),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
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
                ],
              ),

              const SizedBox(height: 8),

              // Tags + CTA
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isSaved)
                          Chip(
                            label: const Text(
                              "Saved",
                              style: TextStyle(fontSize: 10),
                            ),
                            backgroundColor:
                            Colors.amber.shade400.withOpacity(0.12),
                            side: BorderSide(
                              color: Colors.amber.shade400.withOpacity(0.6),
                            ),
                            padding: EdgeInsets.zero,
                            materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                          ),
                        ...tags.take(3).map((t) {
                          return Chip(
                            label: Text(
                              t,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                            backgroundColor: const Color(0xFF020617),
                            padding: EdgeInsets.zero,
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.12),
                            ),
                            materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      foregroundColor: accentColor,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text("View details"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _amountText(String minAmount, String maxAmount) {
    if (minAmount.isEmpty && maxAmount.isEmpty) {
      return "Amount as per scheme";
    }
    if (minAmount.isNotEmpty && maxAmount.isNotEmpty) {
      return "₹$minAmount – ₹$maxAmount";
    }
    if (minAmount.isNotEmpty) return "From ₹$minAmount";
    return "Up to ₹$maxAmount";
  }
}

class _SchemeFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SchemeFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: isSelected ? Colors.white : mutedColor,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: accentColor,
      backgroundColor: const Color(0xFF020617),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: isSelected
              ? accentColor.withOpacity(0.5)
              : Colors.white.withOpacity(0.08),
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
