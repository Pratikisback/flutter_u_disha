// lib/Screens/home_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'accounting_dashboard_screen.dart';
import 'profile_screen.dart';
import 'udyam_form.dart';
import 'schemes_screen.dart';
import 'loans_screen.dart';
import 'inventory_screen.dart';
import 'assistant_screen.dart';

// Same palette as AccountingDashboard
const Color bgColor = Color(0xFF050816);
const Color cardColor = Color(0xFF111827);
const Color accentColor = Color(0xFF6366F1);
const Color mutedColor = Color(0xFF9CA3AF);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? ent;
  bool loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadEnterprise();
  }

  Future<void> _loadEnterprise() async {
    setState(() {
      loading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        ent = null;
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('enterprises')
            .doc(user.uid)
            .get();
        ent = doc.exists ? doc.data() : null;
      }
    } catch (e) {
      _error = e.toString();
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            const SizedBox(width: 8),
            // 🦁 U-DISHA Logo
            SizedBox(
              height: 32,
              child: Image.asset(
                'assets/images/u_disha_logo.png', // <-- apne exact file naam ke hisaab se
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              "U-DISHA",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            tooltip: "Profile",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: "Logout",
            onPressed: () {
              FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),

      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UdyamForm()),
          );
          _loadEnterprise();
        },
        icon: const Icon(Icons.edit),
        label: const Text("Update Udyam"),
      ),
    );
  }

  Widget _buildBody() {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 40),
              const SizedBox(height: 12),
              const Text(
                "Something went wrong",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadEnterprise,
                icon: const Icon(Icons.refresh),
                label: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (ent == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.business_outlined,
                  size: 56, color: Colors.white70),
              SizedBox(height: 16),
              Text(
                "No Udyam details found",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "Tap the “Update Udyam” button below to register your enterprise details.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: mutedColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWelcomeHeader(),
          const SizedBox(height: 16),
          _buildEnterpriseCard(),
          const SizedBox(height: 24),
          const Text(
            "Manage your business",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          _buildDashboardGrid(),
        ],
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? ent?['ownerName'] ?? "Entrepreneur";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Welcome back,",
          style: TextStyle(
            color: mutedColor,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          displayName,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildEnterpriseCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.business,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ent!['enterpriseName'] ?? "Business Name",
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "Udyam No: ${ent!['udyamNumber'] ?? 'Not set'}",
                  style: const TextStyle(
                    fontSize: 12,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardGrid() {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildDashboardTile(
          label: "Govt. Schemes",
          icon: Icons.account_balance,
          gradientColor: const Color(0xFF6366F1),
          screen: const SchemesScreen(),
        ),
        _buildDashboardTile(
          label: "Loans",
          icon: Icons.monetization_on,
          gradientColor: const Color(0xFF22C55E),
          screen: const LoansScreen(),
        ),
        _buildDashboardTile(
          label: "Accounting",
          icon: Icons.analytics_rounded,
          gradientColor: const Color(0xFF38BDF8),
          screen: const AccountingDashboardScreen(),
        ),
        _buildDashboardTile(
          label: "Inventory",
          icon: Icons.inventory_2_rounded,
          gradientColor: const Color(0xFFF97316),
          screen: const InventoryScreen(),
        ),
        _buildDashboardTile(
          label: "U-DISHA Assistant",
          icon: Icons.support_agent_rounded,
          gradientColor: const Color(0xFF14B8A6),
          screen: AssistantScreen(
            enterprise: ent,
          ),
        ),
      ],
    );
  }

  Widget _buildDashboardTile({
    required String label,
    required IconData icon,
    required Color gradientColor,
    required Widget screen,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => screen),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              cardColor,
              gradientColor.withOpacity(0.20),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: Colors.white.withOpacity(0.04),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.20),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                size: 22,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Open",
              style: TextStyle(
                fontSize: 11,
                color: mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
