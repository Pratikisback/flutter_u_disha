// lib/Screens/accounting_add_transaction.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Services/accounting_service.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  DateTime selectedDate = DateTime.now();
  String selectedAccount = "Cash";
  String txnType = "Debit";
  String paymentMode = "Cash"; // 🆕 NEW FIELD

  final List<String> accounts = [
    "Cash",
    "Bank",
    "Sales",
    "Purchase",
    "Rent",
    "Salary",
    "Inventory",
    "Creditors",
    "Loans",
  ];

  final List<String> paymentModes = [
    "Cash",
    "Bank Transfer",
    "UPI",
    "Credit Card",
    "Debit Card",
    "Wallet",
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );

    if (date != null) {
      setState(() => selectedDate = date);
    }
  }

  Future<void> _saveTransaction(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    final accService = Provider.of<AccountingService>(context, listen: false);

    double? amount;
    try {
      amount = double.parse(_amountController.text.trim());
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid amount.")),
      );
      return;
    }

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Amount must be greater than 0.")),
      );
      return;
    }

    await accService.addTransaction(
      date: selectedDate,
      account: selectedAccount,
      type: txnType,
      amount: amount,
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      paymentMode: paymentMode, // 🆕 SAVE IN FIRESTORE
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Transaction Saved!"),
      ),
    );

    Navigator.pop(context);
  }

  String _formattedDate() {
    return "${selectedDate.day.toString().padLeft(2, '0')}-"
        "${selectedDate.month.toString().padLeft(2, '0')}-"
        "${selectedDate.year}";
  }

  @override
  Widget build(BuildContext context) {
    const mutedColor = Color(0xFF6B7280);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Transaction"),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Enter transaction details",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),

                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_month),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Date: ${_formattedDate()}",
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                            IconButton(
                              onPressed: pickDate,
                              icon: const Icon(Icons.edit_calendar),
                            ),
                          ],
                        ),

                        const Divider(),
                        _buildLabel("Account"),
                        DropdownButtonFormField<String>(
                          value: selectedAccount,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: accounts.map((acc) {
                            return DropdownMenuItem(
                              value: acc,
                              child: Text(acc),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => selectedAccount = v);
                            }
                          },
                        ),

                        const SizedBox(height: 14),
                        _buildLabel("Transaction Type"),
                        Row(
                          children: [
                            Expanded(
                              child: RadioListTile<String>(
                                value: "Debit",
                                groupValue: txnType,
                                onChanged: (v) =>
                                    setState(() => txnType = v!),
                                title: const Text("Debit"),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            Expanded(
                              child: RadioListTile<String>(
                                value: "Credit",
                                groupValue: txnType,
                                onChanged: (v) =>
                                    setState(() => txnType = v!),
                                title: const Text("Credit"),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // 🆕 Payment mode
                        _buildLabel("Payment Mode"),
                        DropdownButtonFormField<String>(
                          value: paymentMode,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: paymentModes.map((mode) {
                            return DropdownMenuItem(
                              value: mode,
                              child: Text(mode),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => paymentMode = v);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _buildLabel("Amount"),
                        TextFormField(
                          controller: _amountController,
                          keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            prefixText: "₹ ",
                            border: OutlineInputBorder(),
                            hintText: "Enter amount",
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return "Enter amount";
                            }
                            if (double.tryParse(v.trim()) == null) {
                              return "Invalid number";
                            }
                            if (double.parse(v.trim()) <= 0) {
                              return "Amount must be greater than 0";
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 14),
                        _buildLabel("Description (optional)"),
                        TextFormField(
                          controller: _descController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: "Eg. GPay, Rent Paid...",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _saveTransaction(context),
                    icon: const Icon(Icons.check),
                    label: const Text("Save Transaction"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        color: Colors.black54,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
