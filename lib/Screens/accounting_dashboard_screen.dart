// lib/Screens/accounting_dashboard_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Services/accounting_service.dart';
import 'journal_screen.dart';
import 'ledger_screen.dart';
import 'reports_screen.dart';

class AccountingDashboardScreen extends StatelessWidget {
  const AccountingDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accService = Provider.of<AccountingService>(context, listen: false);

    const bgColor = Color(0xFF050816);
    const cardColor = Color(0xFF111827);
    const accentColor = Color(0xFF6366F1);
    const mutedColor = Color(0xFF9CA3AF);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Accounting Dashboard",
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            tooltip: "Export Journal as PDF",
            onPressed: () async {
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
                const SnackBar(content: Text("PDF exported successfully.")),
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
              child: CircularProgressIndicator(),
            );
          }

          // No data case
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _quickNavRow(context, accService),
                  const SizedBox(height: 16),
                  Text(
                    "Overview",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "No transactions yet.\nAdd opening balance or a few entries to see insights here.",
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: mutedColor,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 🔹 Opening balance CTA card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: accentColor.withOpacity(0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Set Opening Balance",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Ye aapke business ka starting point hai.\n"
                              "Ek baar capital introduce kar doge to baaki entries easy ho jayengi.",
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            onPressed: () {
                              _showOpeningBalanceSheet(context, accService);
                            },
                            icon: const Icon(Icons.account_balance),
                            label: const Text(
                              "Add Opening Balance",
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;

          double totalDebit = 0;
          double totalCredit = 0;
          int txnCount = docs.length;

          // monthKey -> {income, expense}
          final Map<String, _MonthStats> monthStats = {};
          // paymentMode -> amount
          final Map<String, double> paymentModeMap = {};
          // account (category) -> expense amount (only debits)
          final Map<String, double> expenseCategoryMap = {};

          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>;

            final type = (data['type'] ?? '').toString(); // Debit / Credit
            final bool isDebit = type == 'Debit';
            final double amount = (data['amount'] ?? 0).toDouble();

            // Date handling
            final rawDate = data['date'];
            DateTime date;
            if (rawDate is Timestamp) {
              date = rawDate.toDate();
            } else if (rawDate is String) {
              final parts = rawDate.split("-");
              if (parts.length == 3) {
                final y = int.tryParse(parts[0]) ?? 2000;
                final m = int.tryParse(parts[1]) ?? 1;
                final d = int.tryParse(parts[2]) ?? 1;
                date = DateTime(y, m, d);
              } else {
                date = DateTime.now();
              }
            } else {
              date = DateTime.now();
            }

            final monthKey =
                "${date.year}-${date.month.toString().padLeft(2, '0')}";

            monthStats.putIfAbsent(monthKey, () => _MonthStats());

            if (isDebit) {
              monthStats[monthKey]!.expense += amount;
              totalDebit += amount;
            } else {
              monthStats[monthKey]!.income += amount;
              totalCredit += amount;
            }

            // payment mode
            final String paymentMode =
            (data['paymentMode'] ?? 'Cash').toString();
            paymentModeMap[paymentMode] =
                (paymentModeMap[paymentMode] ?? 0) + amount;

            // expense by account/category (only debits)
            if (isDebit) {
              final account = (data['account'] ?? '').toString();
              if (account.isNotEmpty) {
                expenseCategoryMap[account] =
                    (expenseCategoryMap[account] ?? 0) + amount;
              }
            }
          }

          final net = totalCredit - totalDebit; // Income - Expense
          final bool profit = net >= 0;

          // Last up to 6 months sorted ascending
          final sortedMonthKeys = monthStats.keys.toList()
            ..sort((a, b) => a.compareTo(b));
          final lastSixKeys = sortedMonthKeys.length <= 6
              ? sortedMonthKeys
              : sortedMonthKeys.sublist(sortedMonthKeys.length - 6);

          // Top 4 expense categories
          final topExpenseCategories = expenseCategoryMap.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final top4 = topExpenseCategories.length <= 4
              ? topExpenseCategories
              : topExpenseCategories.sublist(0, 4);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 Quick navigation buttons row
                _quickNavRow(context, accService),
                const SizedBox(height: 16),

                // Heading
                Text(
                  "Overview",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "A quick snapshot of your business health.",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: mutedColor,
                  ),
                ),
                const SizedBox(height: 16),

                // KPI cards row (clickable)
                Row(
                  children: [
                    Expanded(
                      child: _KpiCard(
                        title: profit ? "Net Profit" : "Net Loss",
                        value: "₹ ${net.abs().toStringAsFixed(0)}",
                        subtitle:
                        profit ? "Income - Expense" : "Shortfall",
                        color: profit
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFEF4444),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReportsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: "Total Income",
                        value: "₹ ${totalCredit.toStringAsFixed(0)}",
                        subtitle: "All time credit",
                        color: const Color(0xFF38BDF8),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReportsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: "Total Expense",
                        value: "₹ ${totalDebit.toStringAsFixed(0)}",
                        subtitle: "All time debit",
                        color: const Color(0xFFF97316),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReportsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Transactions count & average size (clickable -> Journal)
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const JournalScreen(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Total Transactions",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                txnCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const JournalScreen(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Avg. Txn Size",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "₹ ${((totalDebit + totalCredit) / txnCount).toStringAsFixed(0)}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Income vs Expense chart
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader(
                        "Income vs Expense (last months)",
                        "Monthly comparison",
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 220,
                        child: lastSixKeys.isEmpty
                            ? Center(
                          child: Text(
                            "Not enough data",
                            style: TextStyle(color: mutedColor),
                          ),
                        )
                            : BarChart(
                          BarChartData(
                            backgroundColor: Colors.transparent,
                            barTouchData:
                            BarTouchData(enabled: true),
                            gridData: FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              leftTitles: const AxisTitles(
                                sideTitles: SideTitles(
                                    showTitles: false),
                              ),
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(
                                    showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(
                                    showTitles: false),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final idx = value.toInt();
                                    if (idx < 0 ||
                                        idx >= lastSixKeys.length) {
                                      return const SizedBox.shrink();
                                    }
                                    final key = lastSixKeys[idx];
                                    final parts = key.split("-");
                                    final month =
                                    int.parse(parts[1]);
                                    const labels = [
                                      "Jan",
                                      "Feb",
                                      "Mar",
                                      "Apr",
                                      "May",
                                      "Jun",
                                      "Jul",
                                      "Aug",
                                      "Sep",
                                      "Oct",
                                      "Nov",
                                      "Dec",
                                    ];
                                    return Padding(
                                      padding:
                                      const EdgeInsets.only(top: 4),
                                      child: Text(
                                        labels[month - 1],
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 10,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(
                                lastSixKeys.length, (index) {
                              final key = lastSixKeys[index];
                              final stat = monthStats[key]!;
                              return BarChartGroupData(
                                x: index,
                                barRods: [
                                  BarChartRodData(
                                    toY: stat.income,
                                    width: 6,
                                    color:
                                    const Color(0xFF22C55E),
                                  ),
                                  BarChartRodData(
                                    toY: stat.expense,
                                    width: 6,
                                    color:
                                    const Color(0xFFEF4444),
                                  ),
                                ],
                                barsSpace: 4,
                              );
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: const [
                          _LegendDot(
                              color: Color(0xFF22C55E),
                              label: "Income"),
                          SizedBox(width: 12),
                          _LegendDot(
                              color: Color(0xFFEF4444),
                              label: "Expense"),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Payment mode pie + Top categories
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pie chart
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeader(
                              "By Payment Mode",
                              "Cash vs UPI vs Bank",
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 180,
                              child: paymentModeMap.isEmpty
                                  ? Center(
                                child: Text(
                                  "No data",
                                  style: TextStyle(
                                      color: mutedColor),
                                ),
                              )
                                  : PieChart(
                                PieChartData(
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 30,
                                  sections:
                                  _buildPaymentModeSections(
                                      paymentModeMap),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children:
                              paymentModeMap.keys.map((mode) {
                                return Chip(
                                  label: Text(
                                    mode,
                                    style:
                                    const TextStyle(fontSize: 11),
                                  ),
                                  backgroundColor:
                                  Colors.white.withOpacity(0.06),
                                  side: BorderSide(
                                    color: Colors.white
                                        .withOpacity(0.12),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Top expense categories
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeader(
                              "Top Expenses",
                              "Where money is going",
                            ),
                            const SizedBox(height: 8),
                            if (top4.isEmpty)
                              Center(
                                child: Text(
                                  "No expense data",
                                  style: TextStyle(color: mutedColor),
                                ),
                              )
                            else
                              Column(
                                children: top4.map((e) {
                                  final percent = (e.value /
                                      (totalDebit == 0
                                          ? 1
                                          : totalDebit)) *
                                      100;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 6),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            e.key,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                            ),
                                            overflow:
                                            TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          "₹ ${e.value.toStringAsFixed(0)}",
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          "${percent.toStringAsFixed(0)}%",
                                          style: TextStyle(
                                            color: accentColor,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 🔹 Opening balance guided entry – bottom sheet
  void _showOpeningBalanceSheet(
      BuildContext outerContext, AccountingService accService) {
    final amountController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    bool isSaving = false;

    showModalBottomSheet(
      context: outerContext,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF020617),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            String _formatDate(DateTime d) {
              final day = d.day.toString().padLeft(2, '0');
              final month = d.month.toString().padLeft(2, '0');
              final year = d.year.toString();
              return "$day-$month-$year";
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 10,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const Text(
                    "Set Opening Balance",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Yeh entry owner ki capital introduce karegi.\n"
                        "System automatically 2 entries create karega:\n"
                        "• Debit: Cash\n"
                        "• Credit: Owner’s Capital",
                    style: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      "Date",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    subtitle: Text(
                      _formatDate(selectedDate),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.calendar_today_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setState(() {
                          selectedDate = picked;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: amountController,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: "Amount (₹)",
                      labelStyle: TextStyle(color: Colors.white70),
                      hintText: "e.g. 50000",
                      hintStyle: TextStyle(color: Colors.white38),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white70),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                        final raw = amountController.text.trim();
                        final amount = double.tryParse(raw);
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(outerContext)
                              .showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Please enter a valid amount.",
                              ),
                            ),
                          );
                          return;
                        }

                        setState(() {
                          isSaving = true;
                        });

                        try {
                          await accService.setOpeningBalance(
                            date: selectedDate,
                            amount: amount,
                          );
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(outerContext)
                              .showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Opening balance saved successfully.",
                              ),
                            ),
                          );
                        } catch (e) {
                          setState(() {
                            isSaving = false;
                          });
                          ScaffoldMessenger.of(outerContext)
                              .showSnackBar(
                            SnackBar(
                              content: Text(
                                "Failed to save opening balance: $e",
                              ),
                            ),
                          );
                        }
                      },
                      child: isSaving
                          ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        "Save Opening Balance",
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // 🔹 Quick navigation row (Journal / Ledger / Reports / Export)
  Widget _quickNavRow(BuildContext context, AccountingService accService) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _NavButton(
            icon: Icons.account_balance,
            label: "Opening Bal",
            onTap: () {
              _showOpeningBalanceSheet(context, accService);
            },
          ),
          const SizedBox(width: 8),
          _NavButton(
            icon: Icons.receipt_long,
            label: "Journal",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const JournalScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _NavButton(
            icon: Icons.account_balance_wallet_outlined,
            label: "Ledger",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LedgerScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _NavButton(
            icon: Icons.assessment_outlined,
            label: "Reports",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ReportsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _NavButton(
            icon: Icons.download_for_offline_rounded,
            label: "Export",
            onTap: () {
              showModalBottomSheet(
                context: context,
                builder: (ctx) {
                  return SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.grid_on),
                          title: const Text("Export Journal as Excel"),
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
                                content:
                                Text("Excel exported successfully."),
                              ),
                            );
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.picture_as_pdf),
                          title: const Text("Export Journal as PDF"),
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
                                content:
                                Text("PDF exported successfully."),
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
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  List<PieChartSectionData> _buildPaymentModeSections(
      Map<String, double> paymentModeMap,
      ) {
    final total = paymentModeMap.values.fold<double>(0, (a, b) => a + b);
    if (total == 0) {
      return [];
    }

    const colors = [
      Color(0xFF6366F1),
      Color(0xFF22C55E),
      Color(0xFFF97316),
      Color(0xFFEC4899),
      Color(0xFF06B6D4),
      Color(0xFFEAB308),
    ];

    int i = 0;
    return paymentModeMap.entries.map((e) {
      final color = colors[i % colors.length];
      i++;
      final percent = (e.value / total) * 100;
      return PieChartSectionData(
        color: color,
        value: e.value,
        title: "${percent.toStringAsFixed(0)}%",
        radius: 55,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      );
    }).toList();
  }
}

class _MonthStats {
  double income = 0;
  double expense = 0;
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  const _KpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF111827),
            color.withOpacity(0.24),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: card,
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({
    super.key,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _NavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: Colors.white.withOpacity(0.14)),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}
