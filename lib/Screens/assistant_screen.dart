// lib/Screens/assistant_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'schemes_screen.dart';
import 'loans_screen.dart';
import 'inventory_screen.dart';
import 'accounting_dashboard_screen.dart';
import 'profile_screen.dart';

class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({
    required this.text,
    required this.isUser,
  });
}

class AssistantScreen extends StatefulWidget {
  /// HomeScreen se enterprise details aa sakti hain
  final Map<String, dynamic>? enterprise;

  const AssistantScreen({super.key, this.enterprise});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int? _savedSchemesCount;
  int? _savedLoansCount;

  @override
  void initState() {
    super.initState();
    _addBotMessage(_buildWelcomeMessage());
    _loadUserContext();
  }

  String _buildWelcomeMessage() {
    final ent = widget.enterprise;
    final name = ent?['enterpriseName'];
    final udyam = ent?['udyamNumber'];

    final category =
    (ent?['enterprise_category'] ?? ent?['category'] ?? "").toString();
    final activity =
    (ent?['major_activity'] ?? ent?['activityType'] ?? "").toString();
    final orgType =
    (ent?['type_of_organisation'] ?? ent?['orgType'] ?? "").toString();

    String msg = "Namaste! 👋\n\n"
        "Main aapko sarkari schemes, loans, accounting aur inventory ke baare me madad kar sakta hoon.\n";

    if (name != null && name.toString().trim().isNotEmpty) {
      msg += "\nAapka business: $name";
      if (udyam != null && udyam.toString().trim().isNotEmpty) {
        msg += " (Udyam: $udyam)";
      }
      msg += "\n";
    }

    final chips = <String>[];
    if (category.isNotEmpty) chips.add(category);
    if (activity.isNotEmpty) chips.add(activity);
    if (orgType.isNotEmpty) chips.add(orgType);
    if (chips.isNotEmpty) {
      msg += "\nProfile ke hisaab se aapka business approx:\n"
          "• ${chips.join(" • ")}\n";
    }

    msg +=
    "\nNiche diye gaye quick actions se start kijiye ya apna sawal likhiye.";
    return msg;
  }

  Future<void> _loadUserContext() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userRef =
      FirebaseFirestore.instance.collection('users').doc(user.uid);

      final savedSchemesSnap =
      await userRef.collection('savedSchemes').get();
      final savedLoansSnap = await userRef.collection('savedLoans').get();

      if (!mounted) return;
      setState(() {
        _savedSchemesCount = savedSchemesSnap.size;
        _savedLoansCount = savedLoansSnap.size;
      });

      final total = savedSchemesSnap.size + savedLoansSnap.size;
      if (total > 0) {
        final schemesPart =
        savedSchemesSnap.size > 0 ? "${savedSchemesSnap.size} schemes" : "";
        final loansPart =
        savedLoansSnap.size > 0 ? "${savedLoansSnap.size} loans" : "";
        final both =
        [schemesPart, loansPart].where((e) => e.isNotEmpty).join(" & ");

        _addBotMessage(
          "Note: Aapne ab tak $both save kiye hain.\n"
              "Profile screen me recent saved items ka quick view mil jayega, "
              "ya niche ke quick actions se \"Saved\" view open kar sakte hain. 🙂",
        );
      }
    } catch (_) {
      // ignore errors
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: false));
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text) {
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 250), () {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _handleSend() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) return;

    _controller.clear();
    _addUserMessage(raw);
    _respondToUser(raw);
  }

  // ---------------- NAV HELPERS ----------------

  void _openSchemesPage({bool savedOnly = false}) {
    _addBotMessage(
      savedOnly
          ? "Aapke saved schemes ko filter karke Schemes screen open kar raha hoon 👇"
          : "Government Schemes screen open kar raha hoon 👇",
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SchemesScreen(showSavedOnly: savedOnly),
      ),
    );
  }

  void _openLoansPage({bool savedOnly = false}) {
    _addBotMessage(
      savedOnly
          ? "Aapke saved loans ke view ke sath Loans screen open kar raha hoon 👇"
          : "Loans & Credit screen open kar raha hoon 👇",
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoansScreen(showSavedOnly: savedOnly),
      ),
    );
  }

  void _openInventoryPage() {
    _addBotMessage("Inventory screen open kar raha hoon 👇");
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InventoryScreen()),
    );
  }

  void _openAccountingDashboard() {
    _addBotMessage("Accounting Dashboard open kar raha hoon 👇");
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AccountingDashboardScreen(),
      ),
    );
  }

  void _openProfileScreen() {
    _addBotMessage("Profile / Business details screen open kar raha hoon 👇");
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  // ---------------- INTENT HANDLER ----------------

  void _respondToUser(String text) {
    final lower = text.toLowerCase();

    // Navigation intents

    // Open Schemes page
    if (lower.contains('open scheme') ||
        lower.contains('schemes page') ||
        (lower.contains('government') && lower.contains('scheme'))) {
      _openSchemesPage();
      return;
    }

    // Show my saved schemes
    if (lower.contains('saved scheme') ||
        lower.contains('my saved schemes') ||
        (lower.contains('saved') && lower.contains('scheme'))) {
      _openSchemesPage(savedOnly: true);
      return;
    }

    // Show my saved loans
    if (lower.contains('saved loan') ||
        lower.contains('my saved loans') ||
        (lower.contains('saved') && lower.contains('loan'))) {
      _openLoansPage(savedOnly: true);
      return;
    }

    // Open loans page
    if (lower.contains('open loan') ||
        lower.contains('loans page') ||
        (lower.contains('show') && lower.contains('loan'))) {
      _openLoansPage();
      return;
    }

    // Inventory navigation
    if (lower.contains('inventory') ||
        lower.contains('stock') ||
        lower.contains('godown')) {
      _openInventoryPage();
      return;
    }

    // Accounting / reports
    if (lower.contains('accounting') ||
        lower.contains('report') ||
        lower.contains('dashboard') ||
        lower.contains('ledger') ||
        lower.contains('journal')) {
      _openAccountingDashboard();
      return;
    }

    // Profile / Udyam
    if (lower.contains('profile') ||
        lower.contains('udyam') ||
        lower.contains('business details')) {
      _openProfileScreen();
      return;
    }

    // Schemes intent (informational)
    if (lower.contains('scheme') ||
        lower.contains('schemes') ||
        lower.contains('yojana') ||
        lower.contains('subsidy')) {
      _showSchemeSuggestions();
      return;
    }

    // Loans intent (informational)
    if (lower.contains('loan') ||
        lower.contains('mudra') ||
        lower.contains('credit')) {
      _showLoanSuggestions();
      return;
    }

    // Fallback
    _addBotMessage(
      "Main abhi quick buttons aur basic text samajh kar help karta hoon 😊\n"
          "👉 Aap \"Open schemes\", \"Show my saved loans\" ya \"Inventory\" jaise commands bhi likh sakte hain.\n"
          "Niche quick actions bhi try kar sakte hain.",
    );
  }

  void _showSchemeSuggestions() {
    final ent = widget.enterprise;
    final activity =
    (ent?['major_activity'] ?? ent?['activityType'] ?? "").toString();

    String extra = "";
    if (activity.toLowerCase().contains("manufacturing")) {
      extra =
      "\nAapka major activity manufacturing hai, isliye manufacturing focused schemes aapke liye zyada relevant hongi.";
    } else if (activity.toLowerCase().contains("service")) {
      extra =
      "\nAapka major activity services hai, isliye services-focused schemes pe dhyaan de sakte hain.";
    }

    String savedNote = "";
    if (_savedSchemesCount != null && _savedSchemesCount! > 0) {
      savedNote =
      "\n\nAapne pehle se hi ${_savedSchemesCount} schemes save kar rakhi hain. "
          "Agar sirf unhe dekhna ho to \"Show my saved schemes\" likh sakte hain.";
    }

    _addBotMessage(
      "Aapke jaise MSME ya chhote business ke liye kuch popular sarkari schemes:\n\n"
          "1️⃣ PMEGP (Prime Minister's Employment Generation Programme)\n"
          "   • Manufacturing / Service business ke liye\n"
          "   • Subsidy: 15%–35% tak (area & category par depend karta hai)\n\n"
          "2️⃣ Stand-Up India Scheme\n"
          "   • Women / SC / ST entrepreneurs ke liye\n"
          "   • ₹10 lakh se ₹1 crore tak loan for Greenfield projects\n\n"
          "3️⃣ CGTMSE (Credit Guarantee Scheme)\n"
          "   • Collateral-free loan upto ₹2 crore for MSMEs\n\n"
          "4️⃣ MSME Sustainable (ZED) Certification\n"
          "   • Quality + eco-friendly manufacturing ke liye support & incentives\n"
          "$extra"
          "\n\nAap Schemes page par jaa kar aur detailed conditions dekh sakte hain."
          "$savedNote",
    );
  }

  void _showLoanSuggestions() {
    String savedNote = "";
    if (_savedLoansCount != null && _savedLoansCount! > 0) {
      savedNote =
      "\n\nAapne ${_savedLoansCount} loan products save kiye hue hain. "
          "Unhe directly dekhne ke liye \"Show my saved loans\" likh sakte hain.";
    }

    _addBotMessage(
      "Aapke business ke liye kuch common loan options:\n\n"
          "🏦 Working Capital Loan\n"
          "   • Rozana kharch, raw material, salary jaise expenses ke liye\n\n"
          "🏭 Term Loan\n"
          "   • Machine, equipment, renovation, nayi unit setup ke liye\n\n"
          "💳 Mudra Loan (Shishu / Kishor / Tarun)\n"
          "   • ₹50,000 se ₹10 lakh tak, chhote vyapari / MSME ke liye\n\n"
          "🧾 Invoice / Bill Discounting\n"
          "   • Agar aap B2B me kaam karte ho aur bills due hote hain, to unke against loan mil sakta hai.\n\n"
          "Agar aap mujhe batao ki:\n"
          "• Aapko kitne amount ka loan chahiye\n"
          "• Kis purpose ke liye (machine, stock, daily use etc.)\n"
          "To main aur accurate suggestion de sakta hoon. 🙂"
          "$savedNote",
    );
  }

  // ---------------- QUICK ACTION HANDLERS ----------------

  void _onQuickSchemes() {
    _addUserMessage("Suggest schemes");
    _showSchemeSuggestions();
  }

  void _onQuickLoans() {
    _addUserMessage("Suggest loans");
    _showLoanSuggestions();
  }

  void _onQuickOpenSchemes() {
    _addUserMessage("Open Schemes page");
    _openSchemesPage();
  }

  void _onQuickShowSavedSchemes() {
    _addUserMessage("Show my saved schemes");
    _openSchemesPage(savedOnly: true);
  }

  void _onQuickShowSavedLoans() {
    _addUserMessage("Show my saved loans");
    _openLoansPage(savedOnly: true);
  }

  void _onQuickInventory() {
    _addUserMessage("Open Inventory");
    _openInventoryPage();
  }

  void _onQuickAccounting() {
    _addUserMessage("Open Accounting Dashboard");
    _openAccountingDashboard();
  }

  void _onQuickProfile() {
    _addUserMessage("Open Profile");
    _openProfileScreen();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("U-DISHA Assistant"),
      ),
      body: Column(
        children: [
          // Quick action chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Info suggestions
                  ActionChip(
                    avatar: const Icon(Icons.lightbulb_outline, size: 18),
                    label: const Text("Suggest schemes"),
                    onPressed: _onQuickSchemes,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.account_balance, size: 18),
                    label: const Text("Suggest loans"),
                    onPressed: _onQuickLoans,
                  ),
                  const SizedBox(width: 16),

                  // Navigation quick actions
                  ActionChip(
                    avatar: const Icon(Icons.account_balance_outlined, size: 18),
                    label: const Text("Open schemes"),
                    onPressed: _onQuickOpenSchemes,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.bookmark_border, size: 18),
                    label: const Text("Saved schemes"),
                    onPressed: _onQuickShowSavedSchemes,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar:
                    const Icon(Icons.bookmark_added_outlined, size: 18),
                    label: const Text("Saved loans"),
                    onPressed: _onQuickShowSavedLoans,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar:
                    const Icon(Icons.inventory_2_rounded, size: 18),
                    label: const Text("Inventory"),
                    onPressed: _onQuickInventory,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar:
                    const Icon(Icons.analytics_rounded, size: 18),
                    label: const Text("Accounting"),
                    onPressed: _onQuickAccounting,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: const Text("Profile"),
                    onPressed: _onQuickProfile,
                  ),
                ],
              ),
            ),
          ),

          // Chat area + context card
          Expanded(
            child: Container(
              color: Colors.grey.shade100,
              child: Column(
                children: [
                  // Business + saved summary card
                  Padding(
                    padding:
                    const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: _ContextSummaryCard(
                      enterprise: widget.enterprise,
                      savedSchemesCount: _savedSchemesCount,
                      savedLoansCount: _savedLoansCount,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        final isUser = msg.isUser;

                        if (isUser) {
                          // User message – right aligned
                          return Padding(
                            padding:
                            const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Container(
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.indigo,
                                      borderRadius:
                                      BorderRadius.circular(18),
                                    ),
                                    child: Text(
                                      msg.text,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        } else {
                          // Bot message – left aligned with avatar
                          return Padding(
                            padding:
                            const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor:
                                  Colors.indigo.shade50,
                                  child: const Icon(
                                    Icons.smart_toy_outlined,
                                    color: Colors.indigo,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Container(
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                      BorderRadius.circular(18),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withOpacity(0.03),
                                          blurRadius: 3,
                                          offset:
                                          const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      msg.text,
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Input bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _handleSend(),
                      decoration: InputDecoration(
                        hintText: "Apna sawal likhiye...",
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(20),
                          borderSide: BorderSide(
                            color: Colors.grey.shade300,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(20),
                          borderSide: BorderSide(
                            color: Colors.grey.shade300,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: Colors.indigo,
                    child: IconButton(
                      icon: const Icon(
                        Icons.send,
                        color: Colors.white,
                      ),
                      onPressed: _handleSend,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- SMALL UI WIDGETS ----------------

class _ContextSummaryCard extends StatelessWidget {
  final Map<String, dynamic>? enterprise;
  final int? savedSchemesCount;
  final int? savedLoansCount;

  const _ContextSummaryCard({
    required this.enterprise,
    required this.savedSchemesCount,
    required this.savedLoansCount,
  });

  @override
  Widget build(BuildContext context) {
    final name =
    (enterprise?['enterpriseName'] ?? "").toString().trim();
    final udyam =
    (enterprise?['udyamNumber'] ?? "").toString().trim();
    final category =
    (enterprise?['enterprise_category'] ?? enterprise?['category'] ?? "")
        .toString()
        .trim();
    final activity =
    (enterprise?['major_activity'] ?? enterprise?['activityType'] ?? "")
        .toString()
        .trim();
    final orgType =
    (enterprise?['type_of_organisation'] ?? enterprise?['orgType'] ?? "")
        .toString()
        .trim();

    final int schemes = savedSchemesCount ?? 0;
    final int loans = savedLoansCount ?? 0;

    final showCounts = schemes > 0 || loans > 0;
    final showProfile =
        name.isNotEmpty || category.isNotEmpty || activity.isNotEmpty;

    // Agar kuch bhi info nahi hai toh card hide
    if (!showCounts && !showProfile) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showProfile) ...[
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.indigo.shade50,
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Colors.indigo,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? "Aapka business" : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        if (udyam.isNotEmpty)
                          Text(
                            "Udyam: $udyam",
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (category.isNotEmpty)
                    _smallChip(
                        Icons.category_outlined, category),
                  if (activity.isNotEmpty)
                    _smallChip(
                        Icons.build_circle_outlined, activity),
                  if (orgType.isNotEmpty)
                    _smallChip(
                        Icons.apartment_rounded, orgType),
                ],
              ),
            ],
            if (showProfile && showCounts) const SizedBox(height: 8),
            if (showCounts)
              Row(
                children: [
                  if (schemes > 0)
                    _countBadge(
                      label: "Saved schemes",
                      count: schemes,
                      color: Colors.indigo,
                    ),
                  if (schemes > 0 && loans > 0)
                    const SizedBox(width: 8),
                  if (loans > 0)
                    _countBadge(
                      label: "Saved loans",
                      count: loans,
                      color: Colors.teal,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _smallChip(IconData icon, String label) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _countBadge({
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmark_rounded,
              size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            "$label: $count",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
