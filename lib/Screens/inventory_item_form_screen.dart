// lib/Screens/inventory_item_form_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Services/inventory_service.dart';

class InventoryItemFormScreen extends StatefulWidget {
  final String? existingId;
  final Map<String, dynamic>? existingData;

  const InventoryItemFormScreen({
    super.key,
    this.existingId,
    this.existingData,
  });

  @override
  State<InventoryItemFormScreen> createState() =>
      _InventoryItemFormScreenState();
}

class _InventoryItemFormScreenState extends State<InventoryItemFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _unitCtrl = TextEditingController(text: "pcs");
  final _currentStockCtrl = TextEditingController(text: "0");
  final _minStockCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _saving = false;

  bool get isEdit => widget.existingId != null;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      _nameCtrl.text = (d['name'] ?? "").toString();
      _skuCtrl.text = (d['sku'] ?? "").toString();
      _categoryCtrl.text = (d['category'] ?? "").toString();
      _unitCtrl.text = (d['unit'] ?? "pcs").toString();
      _currentStockCtrl.text =
          ((d['currentStock'] ?? 0).toDouble()).toString();
      _minStockCtrl.text =
          ((d['minStock'] ?? 0).toDouble()).toString();
      _notesCtrl.text = (d['notes'] ?? "").toString();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _categoryCtrl.dispose();
    _unitCtrl.dispose();
    _currentStockCtrl.dispose();
    _minStockCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final invService = Provider.of<InventoryService>(context, listen: false);

    setState(() {
      _saving = true;
    });

    try {
      final currentStock =
          double.tryParse(_currentStockCtrl.text.trim()) ?? 0;
      final minStock =
          double.tryParse(_minStockCtrl.text.trim()) ?? 0;

      await invService.upsertItem(
        id: widget.existingId,
        name: _nameCtrl.text.trim(),
        sku: _skuCtrl.text.trim(),
        category: _categoryCtrl.text.trim().isEmpty
            ? "General"
            : _categoryCtrl.text.trim(),
        unit: _unitCtrl.text.trim().isEmpty
            ? "pcs"
            : _unitCtrl.text.trim(),
        currentStock: currentStock,
        minStock: minStock,
        notes: _notesCtrl.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit
              ? "Item updated successfully."
              : "Item added successfully."),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving item: $e")),
      );
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = isEdit ? "Edit item" : "Add item";

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Card(
                  elevation: 3,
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
                            labelText: "Item name",
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return "Enter item name";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _skuCtrl,
                          decoration: const InputDecoration(
                            labelText: "SKU / Code (optional)",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _categoryCtrl,
                          decoration: const InputDecoration(
                            labelText: "Category (eg. Raw Material)",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _unitCtrl,
                          decoration: const InputDecoration(
                            labelText: "Unit (pcs, kg, box...)",
                            border: OutlineInputBorder(),
                          ),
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
                        TextFormField(
                          controller: _currentStockCtrl,
                          decoration: const InputDecoration(
                            labelText: "Current stock",
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return "Enter current stock";
                            }
                            if (double.tryParse(v.trim()) == null) {
                              return "Invalid number";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _minStockCtrl,
                          decoration: const InputDecoration(
                            labelText: "Minimum stock (for alert)",
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _notesCtrl,
                          decoration: const InputDecoration(
                            labelText: "Notes (optional)",
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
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
                    label: Text(_saving ? "Saving..." : "Save item"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
