import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../routing/app_router.dart';
import '../../widgets/top_nav_icon_buttons.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Status Bar Emulator
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "17:42",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.signal_cellular_4_bar, size: 14),
                      const SizedBox(width: 4),
                      const Icon(Icons.wifi, size: 14),
                      const SizedBox(width: 4),
                      Container(
                        width: 22,
                        height: 12,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white38),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        padding: const EdgeInsets.all(1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Header / Navigation Bar
            Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                      color: AppColors.border.withOpacity(0.2), width: 0.5),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: 12,
              ),
              child: Row(
                children: [
                  TopNavBackIconButton(
                    onPressed: () => context.go(AppRoutes.settings),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'គោលការណ៍ភាពឯកជន',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // Main Content Area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    const Text(
                      "Privacy Policy",
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Last Updated
                    const Text(
                      "Last updated: January 22, 2025",
                      style: TextStyle(
                        color: Color(0xFFA1A1A1),
                        fontSize: 17,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Intro
                    _buildBodyText(
                      "This Privacy Policy describes Our policies and procedures on the collection, use and disclosure of Your information when You use the Service and tells You about Your privacy rights and how the law protects You.",
                    ),
                    const SizedBox(height: 24),
                    _buildBodyText(
                      "We use Your Personal data to provide and improve the Service. By using the Service, You agree to the collection and use of information in accordance with this Privacy Policy.",
                    ),

                    // Interpretation and Definitions
                    const SizedBox(height: 48),
                    _buildSectionHeader("Interpretation and Definitions"),

                    _buildSubHeader("Interpretation"),
                    _buildBodyText(
                      "The words of which the initial letter is capitalized have meanings defined under the following conditions. The following definitions shall have the same meaning regardless of whether they appear in singular or in plural.",
                    ),

                    _buildSubHeader("Definitions"),
                    const Text(
                      "For the purposes of this Privacy Policy:",
                      style: TextStyle(color: Colors.white54, fontSize: 17),
                    ),
                    const SizedBox(height: 16),
                    _buildDefinitionItem("Account",
                        "means a unique account created for You to access our Service or parts of our Service."),
                    _buildDefinitionItem("Company", "refers to Anajak."),
                    _buildDefinitionItem("Country", "refers to: Cambodia"),
                    _buildDefinitionItem("Website",
                        "refers to Anajak, accessible from https://www.anajak.com/"),

                    // Data Collection Section
                    const SizedBox(height: 48),
                    _buildSectionHeader(
                        "Collecting and Using Your Personal Data"),
                    _buildSubHeader("Types of Data Collected"),
                    const Text(
                      "Personal Data",
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _buildBodyText(
                      "While using Our Service, We may ask You to provide Us with certain personally identifiable information that can be used to contact or identify You.",
                    ),
                    const SizedBox(height: 16),
                    _buildBulletItem("Email address"),
                    _buildBulletItem("First name and last name"),
                    _buildBulletItem("Phone number"),

                    // Contact Section
                    const SizedBox(height: 60),
                    _buildSectionHeader("Contact Us"),
                    _buildBodyText(
                        "If you have any questions about this Privacy Policy, You can contact us:"),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.navGold.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.navGold.withOpacity(0.2)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            "By email",
                            style: TextStyle(
                                color: AppColors.navGold,
                                fontWeight: FontWeight.w500),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "info@anajakhd.com",
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // Android Navigation Bar (Simulated)
      bottomNavigationBar: Container(
        height: 56,
        color: const Color(0xFF0D1117),
        padding: const EdgeInsets.symmetric(horizontal: 60),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Transform.rotate(
              angle: 0.78, // 45 degrees
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white38, width: 2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white38, width: 2),
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white38, width: 2),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper Widgets
  Widget _buildBodyText(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        height: 1.7,
        color: Color(0xFFE0E0E0),
        fontWeight: FontWeight.w300,
        fontFamily: 'sans-serif',
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(height: 1, width: double.infinity, color: Colors.white12),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSubHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppColors.navGold,
        ),
      ),
    );
  }

  Widget _buildDefinitionItem(String term, String definition) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
              fontSize: 17, height: 1.7, color: Color(0xFFE0E0E0)),
          children: [
            TextSpan(
                text: "$term: ",
                style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(
                text: definition,
                style: const TextStyle(fontWeight: FontWeight.w300)),
          ],
        ),
      ),
    );
  }

  Widget _buildBulletItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(" • ", style: TextStyle(fontSize: 17, color: AppColors.navGold)),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 17, color: Colors.white70))),
        ],
      ),
    );
  }
}
