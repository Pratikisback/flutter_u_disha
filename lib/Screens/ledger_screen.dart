// lib/Screens/ledger_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Services/accounting_service.dart';

/// 🎨 Shared palette (same vibe as Accounting Dashboard & Journal)
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  String? selectedAccount;

  // "All", "Debit", "Credit"
  String _txnFilter = "All";

  // Predefined Chart of Accounts
  static const List<String> predefinedAccounts = [
    // Assets
    "Cash",
    "Bank",
    "Petty Cash",
    "Accounts Receivable",
    "Inventory",
    "Prepaid Expenses",
    "Fixed Assets",
    "Furniture & Fixtures",
    "Equipment",
    "Vehicles",
    "Land",
    "Building",
    "Accumulated Depreciation",

    // Liabilities
    "Accounts Payable",
    "Notes Payable",
    "Accrued Expenses",
    "Unearned Revenue",
    "Loans Payable",
    "Mortgage Payable",
    "Tax Payable",
    "Salaries Payable",

    // Equity
    "Capital",
    "Owner's Equity",
    "Retained Earnings",
    "Drawings",
    "Share Capital",

    // Revenue / Income
    "Sales Revenue",
    "Service Revenue",
    "Interest Income",
    "Rent Income",
    "Commission Income",
    "Discount Received",
    "Other Income",

    // Expenses
    "Cost of Goods Sold",
    "Purchases",
    "Purchase Returns",
    "Wages Expense",
    "Salary Expense",
    "Rent Expense",
    "Utilities Expense",
    "Electricity Expense",
    "Telephone Expense",
    "Internet Expense",
    "Insurance Expense",
    "Depreciation Expense",
    "Advertising Expense",
    "Marketing Expense",
    "Office Supplies",
    "Stationery Expense",
    "Travel Expense",
    "Fuel Expense",
    "Repairs & Maintenance",
    "Bank Charges",
    "Interest Expense",
    "Bad Debts",
    "Discount Allowed",
    "Miscellaneous Expense",
  ];

  // Helper function to normalize account name (Title Case)
  String normalizeAccountName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return trimmed;

    // Convert to Title Case
    return trimmed
        .split(' ')
        .map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    })
        .join(' ');
  }

  String formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    final accService = Provider.of<AccountingService>(context, listen: false);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Ledger",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          // Account selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StreamBuilder<QuerySnapshot>(
              stream: accService.getJournalEntries(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(accentColor),
                    backgroundColor: Color(0xFF020617),
                  );
                }

                // Get accounts from existing transactions
                Set<String> normalizedAccountsSet = {};

                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  final docs = snapshot.data!.docs;
                  for (var doc in docs) {
                    final rawAccount =
                    (doc['account'] ?? "").toString().trim();
                    if (rawAccount.isNotEmpty) {
                      normalizedAccountsSet
                          .add(normalizeAccountName(rawAccount));
                    }
                  }
                }

                // Add predefined accounts
                for (var acc in predefinedAccounts) {
                  normalizedAccountsSet.add(acc);
                }

                // Convert to sorted list
                final accounts = normalizedAccountsSet.toList()..sort();

                if (accounts.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      "No accounts available.",
                      style: TextStyle(color: mutedColor),
                    ),
                  );
                }

                if (selectedAccount == null) {
                  selectedAccount = accounts.first;
                }

                // Make sure selectedAccount is in the list
                if (!accounts.contains(selectedAccount)) {
                  selectedAccount = accounts.first;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedAccount,
                      decoration: InputDecoration(
                        labelText: "Select account",
                        labelStyle: const TextStyle(color: mutedColor),
                        filled: true,
                        fillColor: cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                          const BorderSide(color: Colors.white24),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: accentColor),
                        ),
                      ),
                      dropdownColor: const Color(0xFF020617),
                      style: const TextStyle(color: Colors.white),
                      isExpanded: true,
                      menuMaxHeight: 400,
                      items: accounts
                          .map(
                            (acc) => DropdownMenuItem(
                          value: acc,
                          child: Text(
                            acc,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      )
                          .toList(),
                      onChanged: (value) {
                        setState(() => selectedAccount = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    // Filter row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: "All",
                            isSelected: _txnFilter == "All",
                            onTap: () {
                              setState(() => _txnFilter = "All");
                            },
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: "Debit only",
                            isSelected: _txnFilter == "Debit",
                            onTap: () {
                              setState(() => _txnFilter = "Debit");
                            },
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: "Credit only",
                            isSelected: _txnFilter == "Credit",
                            onTap: () {
                              setState(() => _txnFilter = "Credit");
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          if (selectedAccount == null)
            const Expanded(
              child: Center(
                child: Text(
                  "Select an account to view its ledger.",
                  style: TextStyle(color: mutedColor),
                ),
              ),
            )
          else
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream:
                accService.getLedgerEntriesNormalized(selectedAccount!),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(accentColor),
                      ),
                    );
                  }

                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return Center(
                      child: Text(
                        "No transactions found for $selectedAccount.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: mutedColor),
                      ),
                    );
                  }

                  final docs = snap.data!.docs;

                  // Filter docs to match normalized account name
                  final filteredDocs = docs.where((doc) {
                    final rawAccount =
                    (doc['account'] ?? "").toString().trim();
                    return normalizeAccountName(rawAccount) ==
                        selectedAccount;
                  }).toList();

                  if (filteredDocs.isEmpty) {
                    return Center(
                      child: Text(
                        "No transactions found for $selectedAccount.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: mutedColor),
                      ),
                    );
                  }

                  // Convert docs → typed list with DateTime
                  final List<_LedgerItem> items = [];
                  for (final doc in filteredDocs) {
                    final data = doc.data() as Map<String, dynamic>;

                    final rawDate = data['date'];
                    DateTime? txDate;

                    if (rawDate is Timestamp) {
                      txDate = rawDate.toDate();
                    } else if (rawDate is String) {
                      final parts = rawDate.split("-");
                      if (parts.length == 3) {
                        final y = int.tryParse(parts[0]) ?? 2000;
                        final m = int.tryParse(parts[1]) ?? 1;
                        final d = int.tryParse(parts[2]) ?? 1;
                        txDate = DateTime(y, m, d);
                      }
                    }

                    txDate ??= DateTime.now();

                    final String type = (data['type'] ?? "").toString();
                    final bool isDebit = type == "Debit";
                    final String desc =
                    (data['description'] ?? "").toString();
                    final double amount =
                    (data['amount'] ?? 0).toDouble();

                    items.add(
                      _LedgerItem(
                        date: txDate,
                        type: type,
                        isDebit: isDebit,
                        description: desc,
                        amount: amount,
                      ),
                    );
                  }

                  // Sort by date ascending (old → new)
                  items.sort((a, b) => a.date.compareTo(b.date));

                  // Filter by type (All / Debit / Credit)
                  final List<_LedgerItem> visibleItems;
                  if (_txnFilter == "Debit") {
                    visibleItems =
                        items.where((e) => e.isDebit).toList();
                  } else if (_txnFilter == "Credit") {
                    visibleItems =
                        items.where((e) => !e.isDebit).toList();
                  } else {
                    visibleItems = items;
                  }

                  if (visibleItems.isEmpty) {
                    return Center(
                      child: Text(
                        "No ${_txnFilter == "All" ? "" : _txnFilter.toLowerCase()} "
                            "transactions for $selectedAccount.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: mutedColor),
                      ),
                    );
                  }

                  double totalDebit = 0;
                  double totalCredit = 0;
                  double runningBalance = 0;

                  // Compute totals + running balance (based on visibleItems)
                  for (final item in visibleItems) {
                    if (item.isDebit) {
                      totalDebit += item.amount;
                      runningBalance += item.amount;
                    } else {
                      totalCredit += item.amount;
                      runningBalance -= item.amount;
                    }
                    item.runningBalance = runningBalance;
                  }

                  final netBalance = totalDebit - totalCredit;
                  final isNetDebit = netBalance >= 0;

                  return Column(
                    children: [
                      // Summary card
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: _LedgerSummaryCard(
                          accountName: selectedAccount!,
                          totalDebit: totalDebit,
                          totalCredit: totalCredit,
                          netBalance: netBalance,
                          isNetDebit: isNetDebit,
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Ledger timeline list
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.only(
                              left: 16, right: 16, bottom: 16),
                          itemCount: visibleItems.length,
                          itemBuilder: (context, index) {
                            final item = visibleItems[index];
                            final String dateLabel =
                            formatDate(item.date);

                            final bool showDateHeader = index == 0 ||
                                formatDate(
                                    visibleItems[index - 1].date) !=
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
                                _LedgerRow(
                                  item: item,
                                  mutedColor: mutedColor,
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
            ),
        ],
      ),
    );
  }
}

class _LedgerItem {
  final DateTime date;
  final String type;
  final bool isDebit;
  final String description;
  final double amount;
  double runningBalance;

  _LedgerItem({
    required this.date,
    required this.type,
    required this.isDebit,
    required this.description,
    required this.amount,
    this.runningBalance = 0,
  });
}

class _LedgerSummaryCard extends StatelessWidget {
  final String accountName;
  final double totalDebit;
  final double totalCredit;
  final double netBalance;
  final bool isNetDebit;

  const _LedgerSummaryCard({
    super.key,
    required this.accountName,
    required this.totalDebit,
    required this.totalCredit,
    required this.netBalance,
    required this.isNetDebit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white24),
        gradient: LinearGradient(
          colors: [
            cardColor,
            (isNetDebit ? const Color(0xFF22C55E) : const Color(0xFFEF4444))
                .withOpacity(0.16),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // account + badge
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.indigo.shade500.withOpacity(0.18),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  accountName,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  label: "Total Debit",
                  value: "₹ ${totalDebit.toStringAsFixed(2)}",
                  color: const Color(0xFF22C55E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryTile(
                  label: "Total Credit",
                  value: "₹ ${totalCredit.toStringAsFixed(2)}",
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: (isNetDebit
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFEF4444))
                  .withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Text(
                  "Balance:",
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(width: 8),
                Text(
                  "₹ ${netBalance.abs().toStringAsFixed(2)} "
                      "${isNetDebit ? 'Dr' : 'Cr'}",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isNetDebit
                        ? const Color(0xFF22C55E)
                        : const Color(0xFFEF4444),
                  ),
                ),
                const Spacer(),
                Text(
                  "Running balance per row",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: mutedColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryTile({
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

class _LedgerRow extends StatelessWidget {
  final _LedgerItem item;
  final Color mutedColor;

  const _LedgerRow({
    required this.item,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDebit = item.isDebit;
    final Color accent =
    isDebit ? const Color(0xFF22C55E) : const Color(0xFFEF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
          // Amount + desc + running balance
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "₹ ${item.amount.toStringAsFixed(2)}",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  "Balance: ₹ ${item.runningBalance.abs().toStringAsFixed(2)} "
                      "${item.runningBalance >= 0 ? 'Dr' : 'Cr'}",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Type chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDebit ? Icons.call_made : Icons.call_received,
                  size: 14,
                  color: accent,
                ),
                const SizedBox(width: 4),
                Text(
                  isDebit ? "DEBIT" : "CREDIT",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ],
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
