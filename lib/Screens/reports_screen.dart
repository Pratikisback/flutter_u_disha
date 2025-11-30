// lib/Screens/reports_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Services/accounting_service.dart';

/// 🎨 Shared palette (match with Journal & Ledger)
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  // ----- Date range filter state -----
  String _dateFilter = "This month"; // All time / This month / Last month / Custom
  DateTime? _fromDate;
  DateTime? _toDate;

  // ----- Classification helpers -----
  bool _isIncome(String acc) {
    acc = acc.toLowerCase();
    return acc == "sales" ||
        acc == "sales revenue" ||
        acc == "service revenue" ||
        acc == "commission" ||
        acc.contains("income");
  }

  bool _isExpense(String acc) {
    acc = acc.toLowerCase();
    return acc == "rent" ||
        acc == "salary" ||
        acc == "wages" ||
        acc == "purchase" ||
        acc == "purchases" ||
        acc == "electricity" ||
        acc.contains("expense") ||
        acc.contains("charges");
  }

  bool _isAsset(String acc) {
    acc = acc.toLowerCase();
    return acc == "cash" ||
        acc == "bank" ||
        acc == "petty cash" ||
        acc == "inventory" ||
        acc == "debtors" ||
        acc == "accounts receivable";
  }

  bool _isLiability(String acc) {
    acc = acc.toLowerCase();
    return acc == "creditors" ||
        acc == "accounts payable" ||
        acc == "loans" ||
        acc == "loan payable";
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

  bool _isWithinDateFilter(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);

    if (_dateFilter == "All time") return true;

    final now = DateTime.now();
    DateTime start;
    DateTime end;

    if (_dateFilter == "This month") {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0);
    } else if (_dateFilter == "Last month") {
      final firstThisMonth = DateTime(now.year, now.month, 1);
      final lastPrevMonth = firstThisMonth.subtract(const Duration(days: 1));
      start = DateTime(lastPrevMonth.year, lastPrevMonth.month, 1);
      end = DateTime(lastPrevMonth.year, lastPrevMonth.month + 1, 0);
    } else if (_dateFilter == "Custom") {
      if (_fromDate == null || _toDate == null) return true;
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
    );

    if (picked != null) {
      setState(() {
        _dateFilter = "Custom";
        _fromDate = picked.start;
        _toDate = picked.end;
      });
    }
  }

  String _formatShortDate(DateTime d) =>
      "${d.day.toString().padLeft(2, '0')}/"
          "${d.month.toString().padLeft(2, '0')}/"
          "${d.year}";

  @override
  Widget build(BuildContext context) {
    final accService = Provider.of<AccountingService>(context, listen: false);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Reports",
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_for_offline_rounded),
            tooltip: "Export (Excel / PDF)",
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: cardColor,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                ),
                builder: (ctx) {
                  return SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.grid_on, color: Colors.white),
                          title: const Text(
                            "Export Journal as Excel",
                            style: TextStyle(color: Colors.white),
                          ),
                          onTap: () async {
                            Navigator.pop(ctx);
                            if (kIsWeb) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Export only works on Android/iOS app (not Web).",
                                  ),
                                ),
                              );
                              return;
                            }
                            await accService.exportJournalToExcel();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Excel exported successfully."),
                              ),
                            );
                          },
                        ),
                        ListTile(
                          leading:
                          const Icon(Icons.picture_as_pdf, color: Colors.white),
                          title: const Text(
                            "Export Journal as PDF",
                            style: TextStyle(color: Colors.white),
                          ),
                          onTap: () async {
                            Navigator.pop(ctx);
                            if (kIsWeb) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Export only works on Android/iOS app (not Web).",
                                  ),
                                ),
                              );
                              return;
                            }
                            await accService.exportJournalToPdf();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("PDF exported successfully."),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: accService.getJournalEntries(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(accentColor),
              ),
            );
          }

          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                "No Finance Data Yet!\nAdd some transactions to see reports.",
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor),
              ),
            );
          }

          // ---------- AGGREGATIONS (respect date filter) ----------
          double totalDebit = 0;
          double totalCredit = 0;

          // Trial balance
          final Map<String, double> debitByAccount = {};
          final Map<String, double> creditByAccount = {};

          // P&L
          final Map<String, double> incomeByAccount = {};
          final Map<String, double> expenseByAccount = {};
          double totalIncome = 0;
          double totalExpense = 0;

          // Balance sheet
          final Map<String, double> assetByAccount = {};
          final Map<String, double> liabilityByAccount = {};
          double totalAssets = 0;
          double totalLiabilities = 0;

          for (var d in docs) {
            final data = d.data() as Map<String, dynamic>;

            final entryDate = _parseToDateTime(data['date']);
            if (!_isWithinDateFilter(entryDate)) {
              continue; // skip out-of-range entries
            }

            final type = (data['type'] ?? '').toString(); // Debit / Credit
            final amount = (data['amount'] ?? 0).toDouble();
            final acc = (data['account'] ?? '').toString();

            // Trial balance aggregates
            if (type == "Debit") {
              totalDebit += amount;
              debitByAccount[acc] = (debitByAccount[acc] ?? 0) + amount;
            } else if (type == "Credit") {
              totalCredit += amount;
              creditByAccount[acc] = (creditByAccount[acc] ?? 0) + amount;
            }

            // P&L classification
            if (_isIncome(acc)) {
              if (type == "Credit") {
                incomeByAccount[acc] =
                    (incomeByAccount[acc] ?? 0) + amount;
                totalIncome += amount;
              } else if (type == "Debit") {
                incomeByAccount[acc] =
                    (incomeByAccount[acc] ?? 0) - amount;
                totalIncome -= amount;
              }
            } else if (_isExpense(acc)) {
              if (type == "Debit") {
                expenseByAccount[acc] =
                    (expenseByAccount[acc] ?? 0) + amount;
                totalExpense += amount;
              } else if (type == "Credit") {
                expenseByAccount[acc] =
                    (expenseByAccount[acc] ?? 0) - amount;
                totalExpense -= amount;
              }
            }

            // Balance sheet classification
            if (_isAsset(acc)) {
              if (type == "Debit") {
                assetByAccount[acc] =
                    (assetByAccount[acc] ?? 0) + amount;
                totalAssets += amount;
              } else if (type == "Credit") {
                assetByAccount[acc] =
                    (assetByAccount[acc] ?? 0) - amount;
                totalAssets -= amount;
              }
            } else if (_isLiability(acc)) {
              if (type == "Credit") {
                liabilityByAccount[acc] =
                    (liabilityByAccount[acc] ?? 0) + amount;
                totalLiabilities += amount;
              } else if (type == "Debit") {
                liabilityByAccount[acc] =
                    (liabilityByAccount[acc] ?? 0) - amount;
                totalLiabilities -= amount;
              }
            }
          }

          final double profitOrLoss = totalIncome - totalExpense;
          final double netWorth = totalAssets - totalLiabilities;

          // Insights
          String insight;
          if (totalIncome <= 0 && totalExpense <= 0) {
            insight =
            "Not enough income/expense data in this period to generate detailed insights. Try changing the date range.";
          } else if (profitOrLoss > 0) {
            final expenseRatio =
            totalIncome == 0 ? 0 : (totalExpense / totalIncome) * 100;
            if (expenseRatio < 60) {
              insight =
              "Business is profitable and expenses seem under control (~${expenseRatio.toStringAsFixed(1)}% of income) in this period.";
            } else {
              insight =
              "Business is profitable, but expenses are on the higher side (~${expenseRatio.toStringAsFixed(1)}% of income). Try to optimize major expense heads.";
            }
          } else if (profitOrLoss < 0) {
            insight =
            "Business is in loss for this period. Review high expense accounts and try to boost sales/income.";
          } else {
            insight =
            "Business is at breakeven level in this period. Small changes in income or expense can tilt profit/loss.";
          }

          // Build trial balance rows
          final tbAccounts = <String>{
            ...debitByAccount.keys,
            ...creditByAccount.keys,
          }.toList()
            ..sort();
          final tbRows = tbAccounts
              .map(
                (acc) => _TBRow(
              account: acc,
              debit: (debitByAccount[acc] ?? 0),
              credit: (creditByAccount[acc] ?? 0),
            ),
          )
              .toList();

          // Clean P&L lists (only positive values)
          final incomeRows = incomeByAccount.entries
              .where((e) => e.value > 0)
              .toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final expenseRows = expenseByAccount.entries
              .where((e) => e.value > 0)
              .toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          // Clean balance sheet lists
          final assetRows = assetByAccount.entries
              .where((e) => e.value > 0)
              .toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final liabilityRows = liabilityByAccount.entries
              .where((e) => e.value > 0)
              .toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 Date range filters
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
                      _DateFilterChip(
                        label: "This month",
                        isSelected: _dateFilter == "This month",
                        onTap: () {
                          setState(() => _dateFilter = "This month");
                        },
                      ),
                      const SizedBox(width: 8),
                      _DateFilterChip(
                        label: "Last month",
                        isSelected: _dateFilter == "Last month",
                        onTap: () {
                          setState(() => _dateFilter = "Last month");
                        },
                      ),
                      const SizedBox(width: 8),
                      _DateFilterChip(
                        label: "Custom",
                        isSelected: _dateFilter == "Custom",
                        onTap: () {
                          _pickCustomDateRange();
                        },
                      ),
                      const SizedBox(width: 8),
                      _DateFilterChip(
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

                const SizedBox(height: 12),

                // ---- Trial Balance ----
                _sectionTitle("Trial Balance"),
                const SizedBox(height: 8),
                _buildTrialBalanceCard(tbRows, totalDebit, totalCredit),

                const SizedBox(height: 20),

                // ---- Profit & Loss ----
                _sectionTitle("Profit & Loss"),
                const SizedBox(height: 8),
                _buildPnLCard(
                  totalIncome: totalIncome,
                  totalExpense: totalExpense,
                  profitOrLoss: profitOrLoss,
                  incomeRows: incomeRows,
                  expenseRows: expenseRows,
                ),

                const SizedBox(height: 20),

                // ---- Balance Sheet ----
                _sectionTitle("Balance Sheet Snapshot"),
                const SizedBox(height: 8),
                _buildBalanceSheetCard(
                  totalAssets: totalAssets,
                  totalLiabilities: totalLiabilities,
                  netWorth: netWorth,
                  assetRows: assetRows,
                  liabilityRows: liabilityRows,
                ),

                const SizedBox(height: 24),

                // ---- Insights ----
                const Text(
                  "Insights",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1120),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    insight,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------- UI HELPERS ----------

  static Widget _sectionTitle(String title) => Align(
    alignment: Alignment.centerLeft,
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),
  );

  Widget _buildTrialBalanceCard(
      List<_TBRow> rows,
      double totalDebit,
      double totalCredit,
      ) {
    return Card(
      color: cardColor,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: const [
                Expanded(
                  flex: 2,
                  child: Text(
                    "Account",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    "Debit",
                    textAlign: TextAlign.right,
                    style:
                    TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Credit",
                    textAlign: TextAlign.right,
                    style:
                    TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white12),
            ...rows.map((r) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        r.account,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        r.debit == 0
                            ? "-"
                            : "₹${r.debit.toStringAsFixed(2)}",
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        r.credit == 0
                            ? "-"
                            : "₹${r.credit.toStringAsFixed(2)}",
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(color: Colors.white12),
            Row(
              children: [
                const Expanded(
                  flex: 2,
                  child: Text(
                    "Total",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    "₹${totalDebit.toStringAsFixed(2)}",
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22C55E),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "₹${totalCredit.toStringAsFixed(2)}",
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPnLCard({
    required double totalIncome,
    required double totalExpense,
    required double profitOrLoss,
    required List<MapEntry<String, double>> incomeRows,
    required List<MapEntry<String, double>> expenseRows,
  }) {
    final bool isProfit = profitOrLoss >= 0;

    return Card(
      color: cardColor,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Summary line
            Row(
              children: [
                Expanded(
                  child: _summaryNumber(
                    "Total Income",
                    totalIncome,
                    const Color(0xFF22C55E),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _summaryNumber(
                    "Total Expense",
                    totalExpense,
                    const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isProfit
                    ? const Color(0xFF22C55E).withOpacity(0.12)
                    : const Color(0xFFEF4444).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "${isProfit ? "Net Profit" : "Net Loss"}: "
                    "₹${profitOrLoss.abs().toStringAsFixed(2)}",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isProfit
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFEF4444),
                ),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Income column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Income",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (incomeRows.isEmpty)
                        const Text(
                          "No income accounts in this period.",
                          style: TextStyle(color: mutedColor),
                        )
                      else
                        ...incomeRows.map((e) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.key,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                Text(
                                  "₹${e.value.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    color: Color(0xFF22C55E),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Expense column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Expenses",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (expenseRows.isEmpty)
                        const Text(
                          "No expense accounts in this period.",
                          style: TextStyle(color: mutedColor),
                        )
                      else
                        ...expenseRows.map((e) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.key,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                Text(
                                  "₹${e.value.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    color: Color(0xFFEF4444),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceSheetCard({
    required double totalAssets,
    required double totalLiabilities,
    required double netWorth,
    required List<MapEntry<String, double>> assetRows,
    required List<MapEntry<String, double>> liabilityRows,
  }) {
    return Card(
      color: cardColor,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _summaryNumber(
                    "Total Assets",
                    totalAssets,
                    accentColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _summaryNumber(
                    "Total Liabilities",
                    totalLiabilities,
                    const Color(0xFFF97316),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1120),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "Net Worth: ₹${netWorth.toStringAsFixed(2)}",
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Assets
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Assets",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (assetRows.isEmpty)
                        const Text(
                          "No asset accounts in this period.",
                          style: TextStyle(color: mutedColor),
                        )
                      else
                        ...assetRows.map((e) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.key,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                Text(
                                  "₹${e.value.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    color: accentColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Liabilities
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Liabilities",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (liabilityRows.isEmpty)
                        const Text(
                          "No liability accounts in this period.",
                          style: TextStyle(color: mutedColor),
                        )
                      else
                        ...liabilityRows.map((e) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.key,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                Text(
                                  "₹${e.value.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    color: Color(0xFFF97316),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryNumber(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: mutedColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "₹${value.toStringAsFixed(2)}",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

// Simple model class for trial balance row
class _TBRow {
  final String account;
  final double debit;
  final double credit;

  _TBRow({
    required this.account,
    required this.debit,
    required this.credit,
  });
}

class _DateFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DateFilterChip({
    super.key,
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
