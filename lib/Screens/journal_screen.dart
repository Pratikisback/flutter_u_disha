// lib/Screens/journal_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Services/accounting_service.dart';
import 'accounting_add_transaction.dart';

/// 🎨 Shared palette (same as AccountingDashboard)
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";
  String _typeFilter = "All"; // All / Debit / Credit

  // 🔹 Date range filter state
  String _dateFilter = "This month"; // All time / This month / Last month / Custom
  DateTime? _fromDate; // for custom
  DateTime? _toDate;   // for custom

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Ab yeh dynamic handle karega: Timestamp, String, ya DateTime tino
  String formatDate(dynamic rawDate) {
    try {
      if (rawDate is Timestamp) {
        final d = rawDate.toDate();
        return "${d.day.toString().padLeft(2, '0')}/"
            "${d.month.toString().padLeft(2, '0')}/"
            "${d.year}";
      } else if (rawDate is DateTime) {
        final d = rawDate;
        return "${d.day.toString().padLeft(2, '0')}/"
            "${d.month.toString().padLeft(2, '0')}/"
            "${d.year}";
      } else if (rawDate is String) {
        // fallback: purana string date support -> yyyy-mm-dd
        final parts = rawDate.split("-");
        if (parts.length == 3) {
          return "${parts[2].padLeft(2, '0')}/"
              "${parts[1].padLeft(2, '0')}/"
              "${parts[0]}";
        }
        return rawDate;
      } else {
        return "-";
      }
    } catch (e) {
      return "-";
    }
  }

  DateTime _parseToDateTime(dynamic rawDate) {
    if (rawDate is Timestamp) {
      return rawDate.toDate();
    } else if (rawDate is String) {
      final parts = rawDate.split("-");
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]) ?? 2000;
        final m = int.tryParse(parts[1]) ?? 1;
        final d = int.tryParse(parts[2]) ?? 1;
        return DateTime(y, m, d);
      }
    } else if (rawDate is DateTime) {
      return rawDate;
    }
    return DateTime.now();
  }

  // 🔹 Date filter logic
  bool _isWithinDateFilter(DateTime date) {
    // strip time
    final d = DateTime(date.year, date.month, date.day);

    if (_dateFilter == "All time") return true;

    final now = DateTime.now();
    late DateTime start;
    late DateTime end;

    if (_dateFilter == "This month") {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0);
    } else if (_dateFilter == "Last month") {
      final firstThisMonth = DateTime(now.year, now.month, 1);
      final lastPrevMonth = firstThisMonth.subtract(const Duration(days: 1));
      start = DateTime(lastPrevMonth.year, lastPrevMonth.month, 1);
      end = DateTime(lastPrevMonth.year, lastPrevMonth.month + 1, 0);
    } else if (_dateFilter == "Custom") {
      if (_fromDate == null || _toDate == null) return true; // jab tak user select kare
      start = DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
      end = DateTime(_toDate!.year, _toDate!.month, _toDate!.day);
    } else {
      return true;
    }

    return !d.isBefore(start) && !d.isAfter(end);
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final initialStart = _fromDate ?? DateTime(now.year, now.month, 1);
    final initialEnd = _toDate ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
      builder: (ctx, child) {
        // dark-themed date picker
        return Theme(
          data: Theme.of(ctx).copyWith(
            dialogBackgroundColor: const Color(0xFF020617),
            colorScheme: const ColorScheme.dark(
              primary: accentColor,
              surface: Color(0xFF020617),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _dateFilter = "Custom";
        _fromDate = picked.start;
        _toDate = picked.end;
      });
    }
  }

  bool _matchesFilters(_JournalEntry e) {
    // date filter
    if (!_isWithinDateFilter(e.date)) {
      return false;
    }

    // type filter
    if (_typeFilter != "All" && e.type != _typeFilter) {
      return false;
    }

    // search text
    final q = _searchText.trim().toLowerCase();
    if (q.isEmpty) return true;

    return e.account.toLowerCase().contains(q) ||
        e.description.toLowerCase().contains(q) ||
        e.paymentMode.toLowerCase().contains(q) ||
        e.type.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final accService = Provider.of<AccountingService>(context, listen: false);

    String _formatShortDate(DateTime d) =>
        "${d.day.toString().padLeft(2, '0')}/"
            "${d.month.toString().padLeft(2, '0')}/"
            "${d.year}";

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Journal",
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            tooltip: "Export Journal as PDF",
            onPressed: () async {
              await accService.exportJournalToPdf();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("PDF exported successfully!")),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: accService.getJournalEntries(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(accentColor),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "No transactions yet.\nTap + to add one.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: mutedColor),
              ),
            );
          }

          final docs = snapshot.data!.docs;

          // 🔹 Convert docs → typed list (RAW)
          final List<_JournalEntry> allEntries = docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;

            final rawDate = data["date"];
            final date = _parseToDateTime(rawDate);

            final account = (data["account"] ?? "-").toString();
            final type = (data["type"] ?? "-").toString(); // Debit / Credit
            final desc = (data["description"] ?? "-").toString();
            final amount = (data["amount"] ?? 0).toDouble();

            // 🆕 paymentMode support (old entries default = Cash)
            final paymentMode = (data["paymentMode"] ?? "Cash").toString();

            return _JournalEntry(
              id: doc.id,
              date: date,
              account: account,
              type: type,
              description: desc,
              amount: amount,
              paymentMode: paymentMode,
            );
          }).toList();

          // Latest entries on top
          allEntries.sort((a, b) => b.date.compareTo(a.date));

          // 🔎 Apply search + filters (date + type + search)
          final visibleEntries =
          allEntries.where(_matchesFilters).toList(growable: false);

          // Summary numbers based on VISIBLE entries
          double totalDebit = 0;
          double totalCredit = 0;
          for (final e in visibleEntries) {
            if (e.type == "Debit") {
              totalDebit += e.amount;
            } else {
              totalCredit += e.amount;
            }
          }

          return Column(
            children: [
              // 🔍 Search + filters
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Search by account, note, mode...",
                        hintStyle: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 13,
                        ),
                        prefixIcon:
                        const Icon(Icons.search, color: mutedColor),
                        filled: true,
                        fillColor: cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                          const BorderSide(color: Colors.white24),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: accentColor),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchText = value;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    // Type filter row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: "All",
                            isSelected: _typeFilter == "All",
                            onTap: () {
                              setState(() => _typeFilter = "All");
                            },
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: "Debit only",
                            isSelected: _typeFilter == "Debit",
                            onTap: () {
                              setState(() => _typeFilter = "Debit");
                            },
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: "Credit only",
                            isSelected: _typeFilter == "Credit",
                            onTap: () {
                              setState(() => _typeFilter = "Credit");
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // 🔹 Date filter row
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Date range",
                          style: TextStyle(
                            fontSize: 11,
                            color: mutedColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChip(
                                label: "This month",
                                isSelected: _dateFilter == "This month",
                                onTap: () {
                                  setState(() => _dateFilter = "This month");
                                },
                              ),
                              const SizedBox(width: 8),
                              _FilterChip(
                                label: "Last month",
                                isSelected: _dateFilter == "Last month",
                                onTap: () {
                                  setState(() => _dateFilter = "Last month");
                                },
                              ),
                              const SizedBox(width: 8),
                              _FilterChip(
                                label: "Custom",
                                isSelected: _dateFilter == "Custom",
                                onTap: () {
                                  _pickCustomDateRange();
                                },
                              ),
                              const SizedBox(width: 8),
                              _FilterChip(
                                label: "All time",
                                isSelected: _dateFilter == "All time",
                                onTap: () {
                                  setState(() {
                                    _dateFilter = "All time";
                                    _fromDate = null;
                                    _toDate = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        if (_dateFilter == "Custom" &&
                            _fromDate != null &&
                            _toDate != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              "${_formatShortDate(_fromDate!)}  →  ${_formatShortDate(_toDate!)}",
                              style: const TextStyle(
                                fontSize: 11,
                                color: mutedColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // 🔹 Summary strip on top
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummarySmallTile(
                            label: "Total Debit",
                            value: "₹ ${totalDebit.toStringAsFixed(2)}",
                            color: const Color(0xFF22C55E),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SummarySmallTile(
                            label: "Total Credit",
                            value: "₹ ${totalCredit.toStringAsFixed(2)}",
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (visibleEntries.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      "No entries match your filter.",
                      style: TextStyle(color: mutedColor),
                    ),
                  ),
                )
              else
              // 🔹 List of entries (grouped by date)
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 80,
                      top: 4,
                    ),
                    itemCount: visibleEntries.length,
                    itemBuilder: (context, index) {
                      final e = visibleEntries[index];
                      final isDebit = e.type == "Debit";
                      final accent = isDebit
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444);

                      final dateLabel = formatDate(e.date);
                      final showDateHeader = index == 0 ||
                          formatDate(visibleEntries[index - 1].date) !=
                              dateLabel;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showDateHeader) ...[
                            const SizedBox(height: 8),
                            Text(
                              dateLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: mutedColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                  color: Colors.black.withOpacity(0.35),
                                ),
                              ],
                              border: Border(
                                left: BorderSide(
                                  color: accent,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                // Amount + account + desc
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "₹ ${e.amount.toStringAsFixed(2)}",
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: accent,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        e.account,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      if (e.description.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          e.description,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(color: mutedColor),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // Type chip + payment mode chip + delete
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: accent.withOpacity(0.12),
                                        borderRadius:
                                        BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isDebit
                                                ? Icons.call_made
                                                : Icons.call_received,
                                            size: 14,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isDebit ? "DEBIT" : "CREDIT",
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: accent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius:
                                        BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        e.paymentMode,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                          color: mutedColor,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    IconButton(
                                      iconSize: 18,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.redAccent,
                                      ),
                                      tooltip: "Delete entry",
                                      onPressed: () async {
                                        final confirm =
                                        await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            backgroundColor:
                                            const Color(0xFF020617),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                              BorderRadius.circular(16),
                                            ),
                                            title: const Text(
                                              "Delete entry?",
                                              style: TextStyle(
                                                  color: Colors.white),
                                            ),
                                            content: const Text(
                                              "This will permanently delete this journal entry.",
                                              style: TextStyle(
                                                  color: mutedColor),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(
                                                        ctx, false),
                                                child: const Text("Cancel"),
                                              ),
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(
                                                        ctx, true),
                                                child: const Text(
                                                  "Delete",
                                                  style: TextStyle(
                                                    color: Colors.redAccent,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );

                                        if (confirm == true) {
                                          await accService
                                              .deleteJournalEntry(e.id);
                                          if (mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    "Entry deleted successfully."),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("Add transaction"),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddTransactionScreen(),
            ),
          );
        },
      ),
    );
  }
}

class _JournalEntry {
  final String id; // 🔑 Firestore doc id
  final DateTime date;
  final String account;
  final String type; // Debit / Credit
  final String description;
  final double amount;
  final String paymentMode; // 🆕 NEW FIELD

  _JournalEntry({
    required this.id,
    required this.date,
    required this.account,
    required this.type,
    required this.description,
    required this.amount,
    required this.paymentMode,
  });
}

class _SummarySmallTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummarySmallTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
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
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isSelected ? Colors.white : mutedColor,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: accentColor,
      backgroundColor: cardColor,
      side: BorderSide(
        color: isSelected ? accentColor : Colors.white12,
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
