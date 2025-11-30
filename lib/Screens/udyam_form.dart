// lib/Screens/udyam_form.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'home_screen.dart';

class UdyamForm extends StatefulWidget {
  /// If provided, form will be opened in "edit" mode with prefilled data.
  final Map<String, dynamic>? initialData;

  /// If true, we came from ProfileScreen (so on save we just pop instead of
  /// navigating to HomeScreen).
  final bool fromProfile;

  const UdyamForm({
    super.key,
    this.initialData,
    this.fromProfile = false,
  });

  @override
  State<UdyamForm> createState() => _UdyamFormState();
}

class _UdyamFormState extends State<UdyamForm> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;

  final TextEditingController _udyamCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _stateCtrl = TextEditingController();

  String _orgType = "Proprietorship";
  String _activityType = "Manufacturing";
  String _category = "Micro";

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;
    if (data != null) {
      // Prefill from existing enterprise doc (supporting both old/new keys)
      _udyamCtrl.text = (data['udyamNumber'] ?? '').toString();
      _nameCtrl.text = (data['enterpriseName'] ?? '').toString();
      _stateCtrl.text = (data['state'] ?? '').toString();

      _orgType = (data['orgType'] ??
          data['type_of_organisation'] ??
          _orgType)
          .toString();

      _activityType = (data['activityType'] ??
          data['major_activity'] ??
          _activityType)
          .toString();

      _category = (data['category'] ??
          data['enterprise_category'] ??
          _category)
          .toString();
    }
  }

  @override
  void dispose() {
    _udyamCtrl.dispose();
    _nameCtrl.dispose();
    _stateCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveData() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("User not logged in. Please login again."),
          ),
        );
      }
      return;
    }

    try {
      final data = {
        'udyamNumber': _udyamCtrl.text.trim(),
        'enterpriseName': _nameCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'orgType': _orgType,
        'activityType': _activityType,
        'category': _category,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('enterprises')
          .doc(user.uid)
          .set(
        data,
        SetOptions(merge: true),
      );

      if (!mounted) return;

      // If opened from profile, just pop with "true" so caller can refresh.
      if (widget.fromProfile) {
        Navigator.pop(context, true);
      } else {
        // First-time onboarding flow
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit
            ? "Edit Udyam / Business Details"
            : "Udyam Registration Form"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _udyamCtrl,
                decoration: const InputDecoration(
                  labelText: "Udyam Registration Number",
                  hintText: "e.g. UDYAM-XX-00-0000000",
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "Required field";
                  }
                  final value = v.trim().toUpperCase();
                  // Light validation, not too strict (so dummy numbers also work)
                  if (!value.contains("UDYAM")) {
                    return "Please enter a valid Udyam number (must contain 'UDYAM')";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: "Enterprise Name",
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                v == null || v.trim().isEmpty ? "Required field" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stateCtrl,
                decoration: const InputDecoration(
                  labelText: "State",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                value: _orgType,
                decoration: const InputDecoration(
                  labelText: "Type of Organisation",
                  border: OutlineInputBorder(),
                ),
                items: [
                  "Proprietorship",
                  "Partnership",
                  "Private Ltd",
                  "LLP",
                ]
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e)),
                )
                    .toList(),
                onChanged: (v) => setState(() => _orgType = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                value: _activityType,
                decoration: const InputDecoration(
                  labelText: "Activity Type",
                  border: OutlineInputBorder(),
                ),
                items: ["Manufacturing", "Services"]
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e)),
                )
                    .toList(),
                onChanged: (v) => setState(() => _activityType = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                value: _category,
                decoration: const InputDecoration(
                  labelText: "Enterprise Category",
                  border: OutlineInputBorder(),
                ),
                items: ["Micro", "Small", "Medium"]
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e)),
                )
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _saveData,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : Text(isEdit ? "Save changes" : "Save & Continue"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
