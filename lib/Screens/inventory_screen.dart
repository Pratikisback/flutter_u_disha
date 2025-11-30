// lib/Screens/inventory_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Services/inventory_service.dart';
import 'inventory_item_form_screen.dart';

/// 🎨 Shared palette (same vibe as accounting dashboard)
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

/// Sorting options for inventory list
enum InventorySortOption {
  name,
  stockDesc,
  category,
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = "";
  String _categoryFilter = "All";
  InventorySortOption _sortOption = InventorySortOption.name;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invService = Provider.of<InventoryService>(context, listen: false);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          "Inventory",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          // Search + filters + sort
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Search items (name, SKU, category...)",
                    hintStyle:
                    const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                    prefixIcon: const Icon(Icons.search, color: mutedColor),
                    filled: true,
                    fillColor: cardColor,
                    isDense: true,
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: accentColor),
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip("All", "All"),
                      const SizedBox(width: 6),
                      _filterChip("Raw Material", "Raw Material"),
                      const SizedBox(width: 6),
                      _filterChip("Finished Goods", "Finished Goods"),
                      const SizedBox(width: 6),
                      _filterChip("Consumables", "Consumables"),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Sort dropdown
                Align(
                  alignment: Alignment.centerRight,
                  child: DropdownButtonHideUnderline(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: DropdownButton<InventorySortOption>(
                        value: _sortOption,
                        dropdownColor: cardColor,
                        isDense: true,
                        icon: const Icon(Icons.arrow_drop_down,
                            color: Colors.white70),
                        items: const [
                          DropdownMenuItem(
                            value: InventorySortOption.name,
                            child: Text(
                              "Sort: Name (A–Z)",
                              style: TextStyle(fontSize: 12, color: mutedColor),
                            ),
                          ),
                          DropdownMenuItem(
                            value: InventorySortOption.stockDesc,
                            child: Text(
                              "Sort: Stock (High → Low)",
                              style: TextStyle(fontSize: 12, color: mutedColor),
                            ),
                          ),
                          DropdownMenuItem(
                            value: InventorySortOption.category,
                            child: Text(
                              "Sort: Category",
                              style: TextStyle(fontSize: 12, color: mutedColor),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _sortOption = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: invService.getItemsStream(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation(accentColor),
                    ),
                  );
                }

                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        "No items in inventory yet.\nTap + to add your first item.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: mutedColor),
                      ),
                    ),
                  );
                }

                final all = snap.data!.docs;

                // Filter
                final filtered = all.where((doc) {
                  final data = doc.data();
                  final name = (data['name'] ?? "").toString();
                  final sku = (data['sku'] ?? "").toString();
                  final category = (data['category'] ?? "").toString();

                  final blob =
                  (name + " " + sku + " " + category).toLowerCase();
                  if (_search.trim().isNotEmpty &&
                      !blob.contains(_search.trim().toLowerCase())) {
                    return false;
                  }

                  if (_categoryFilter != "All" &&
                      category.toLowerCase() !=
                          _categoryFilter.toLowerCase()) {
                    return false;
                  }

                  return true;
                }).toList();

                // Sort (client-side) based on selected option
                filtered.sort((a, b) {
                  final da = a.data();
                  final db = b.data();

                  switch (_sortOption) {
                    case InventorySortOption.name:
                      final na = (da['name'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();
                      final nb = (db['name'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();
                      return na.compareTo(nb);

                    case InventorySortOption.stockDesc:
                      final sa = (da['currentStock'] ?? 0).toDouble();
                      final sb = (db['currentStock'] ?? 0).toDouble();
                      // High → Low
                      return sb.compareTo(sa);

                    case InventorySortOption.category:
                      final ca = (da['category'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();
                      final cb = (db['category'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();
                      final primary = ca.compareTo(cb);
                      if (primary != 0) return primary;

                      // If same category, fallback to name
                      final na = (da['name'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();
                      final nb = (db['name'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();
                      return na.compareTo(nb);
                  }
                });

                if (filtered.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        "No items match your search/filter.\nTry changing filters.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: mutedColor),
                      ),
                    ),
                  );
                }

                // total stock items count
                final totalSkus = filtered.length;
                final lowStockCount = filtered.where((doc) {
                  final d = doc.data();
                  final current = (d['currentStock'] ?? 0).toDouble();
                  final min = (d['minStock'] ?? 0).toDouble();
                  return min > 0 && current <= min;
                }).length;

                return Column(
                  children: [
                    // Summary chip row
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: _summaryChip(
                              icon: Icons.inventory_2_outlined,
                              label: "Total items",
                              value: "$totalSkus",
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryChip(
                              icon: Icons.warning_amber_rounded,
                              label: "Low stock",
                              value: "$lowStockCount",
                              highlight: lowStockCount > 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(
                            left: 16, right: 16, bottom: 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final doc = filtered[index];
                          final data = doc.data();

                          final name =
                          (data['name'] ?? "Unnamed item").toString();
                          final sku = (data['sku'] ?? "").toString();
                          final category =
                          (data['category'] ?? "").toString();
                          final unit = (data['unit'] ?? "").toString();
                          final currentStock =
                          (data['currentStock'] ?? 0).toDouble();
                          final minStock =
                          (data['minStock'] ?? 0).toDouble();

                          final isLow =
                              minStock > 0 && currentStock <= minStock;

                          return _InventoryCard(
                            name: name,
                            sku: sku,
                            category: category,
                            unit: unit,
                            currentStock: currentStock,
                            minStock: minStock,
                            isLow: isLow,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => InventoryItemFormScreen(
                                    existingId: doc.id,
                                    existingData: data,
                                  ),
                                ),
                              );
                            },
                            onDelete: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) {
                                  return AlertDialog(
                                    backgroundColor: const Color(0xFF020617),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    title: const Text(
                                      "Delete this item?",
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    content: Text(
                                      "Are you sure you want to delete '$name' from inventory?",
                                      style:
                                      const TextStyle(color: mutedColor),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text("Cancel"),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text(
                                          "Delete",
                                          style:
                                          TextStyle(color: Colors.redAccent),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                              if (confirm == true) {
                                await invService.deleteItem(doc.id);
                              }
                            },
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("Add item"),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const InventoryItemFormScreen(),
            ),
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _categoryFilter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: selected ? Colors.white : mutedColor,
        ),
      ),
      selected: selected,
      onSelected: (_) => setState(() => _categoryFilter = value),
      selectedColor: accentColor,
      backgroundColor: cardColor,
      side: BorderSide(
        color: selected ? accentColor : Colors.white12,
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _summaryChip({
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    final Color chipColor = cardColor;
    final Color borderColor =
    highlight ? Colors.redAccent.withOpacity(0.7) : Colors.white12;
    final Color iconColor = highlight ? Colors.redAccent : accentColor;
    final Color valueColor = highlight ? Colors.redAccent : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: iconColor,
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: mutedColor,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  final String name;
  final String sku;
  final String category;
  final String unit;
  final double currentStock;
  final double minStock;
  final bool isLow;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _InventoryCard({
    required this.name,
    required this.sku,
    required this.category,
    required this.unit,
    required this.currentStock,
    required this.minStock,
    required this.isLow,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    const muted = mutedColor;

    final Color stockColor =
    isLow ? Colors.redAccent : const Color(0xFF22C55E);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.26),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                isLow ? Colors.red.withOpacity(0.12) : accentColor,
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 20,
                  color: isLow ? Colors.redAccent : Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (sku.isNotEmpty)
                          Text(
                            "SKU: $sku",
                            style: const TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                        if (sku.isNotEmpty && category.isNotEmpty)
                          const Text(
                            "  •  ",
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                        if (category.isNotEmpty)
                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Stock: ${currentStock.toStringAsFixed(2)} $unit",
                      style: TextStyle(
                        fontSize: 12,
                        color: stockColor,
                        fontWeight:
                        isLow ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    if (isLow && minStock > 0)
                      Text(
                        "Low stock (min: ${minStock.toStringAsFixed(2)} $unit)",
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.redAccent.shade100,
                        ),
                      ),
                  ],
                ),
              ),
              // Trailing: low badge + delete
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (isLow)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      margin: const EdgeInsets.only(bottom: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                        border:
                        Border.all(color: Colors.redAccent.withOpacity(0.7)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 14,
                            color: Colors.redAccent,
                          ),
                          SizedBox(width: 2),
                          Text(
                            "LOW",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: mutedColor,
                    ),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
