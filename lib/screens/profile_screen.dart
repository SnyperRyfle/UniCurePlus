import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../services/company_profile_api.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/supplier_drawer.dart';

/// V15 - Profil syarikat (Company profile)
class ProfileScreen extends StatefulWidget {
  final CompanyProfileApi? companyProfileApi;
  
  const ProfileScreen({super.key, this.companyProfileApi});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final CompanyProfileApi _profileApi; //holding client and session for API calls
  late Future<CompanyProfile> _profileFuture; // this code will hold the future for the profile data

  @override
  void initState() {
    super.initState();
    _profileApi = widget.companyProfileApi ?? CompanyProfileApi();
    _profileFuture = _profileApi.fetchProfile();
  }

  //adding re-triggering fetch when pressed on cuba lagi
  void _retry(){
    setState(() {
      _profileFuture = _profileApi.fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
      appBar: const BrandAppBar(),
      drawer: const SupplierDrawer(currentRoute: '/profil'),
      body: FutureBuilder<CompanyProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Failed to load company profile.'),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(
                      onPressed: _retry,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final c = snapshot.data!;
          return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Text('Company profile',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.brandGold,
                      width: 2,
                    ),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: const CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.brandPurple,
                    child: Icon(
                      Icons.business,
                      size: 36,
                      color: AppColors.brandGold,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(c.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpacing.xs),
                const StatusPill(label: 'Registered supplier'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  DetailRow(label: 'Registration No.', value: c.registrationNo),
                  const Divider(),
                  DetailRow(label: 'Category', value: c.category),
                  const Divider(),
                  DetailRow(label: 'Email', value: c.email),
                  const Divider(),
                  DetailRow(label: 'Phone', value: c.phone),
                  const Divider(),
                  DetailRow(label: 'Address', value: c.address),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
