import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../routing/app_router.dart';
import '../../widgets/top_nav_icon_buttons.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
          child: TopNavBackIconButton(
            onPressed: () => context.go(AppRoutes.settings),
          ),
        ),
        title: Text(
          'លក្ខខណ្ឌនៃការប្រើប្រាស់',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child:
              Container(color: AppColors.border.withOpacity(0.2), height: 1.0),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: 30.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildIntroText(),
            const SizedBox(height: 40),
            _buildSectionTitle('1. General Information'),
            _buildInfoItem('Website Name', 'Anajak'),
            _buildLinkItem('URL', 'https://www.anajakhd.com/'),
            _buildInfoItem('Location', 'Cambodia'),
            _buildLinkItem('Contact Email', 'info@anajakhd.com'),
            _buildLinkItem('Telegram Support', 'https://t.me/anajak_cs'),
            const SizedBox(height: 40),
            _buildSectionTitle('2. Eligibility'),
            _buildParagraph(
                'Our services are available to individuals residing in Cambodia who register an account with valid credentials (phone number or email) and complete OTP verification. By using the Platform, you confirm that you meet these requirements.'),
            const SizedBox(height: 40),
            _buildSectionTitle('3. Account Registration'),
            _buildParagraph(
                'To access free films, you must create an account by providing:'),
            _buildBulletPoint('A valid phone number or email address.'),
            _buildBulletPoint('A secure password.'),
            _buildParagraph(
                'Additional profile details, such as your full name, can be updated after registration. You are responsible for safeguarding your account credentials and for all activities under your account.'),
            const SizedBox(height: 40),
            _buildSectionTitle('4. Content Ownership'),
            _buildParagraph(
                'All films and related content available on the Platform are the exclusive property of Anajak. Users are prohibited from:'),
            _buildBulletPoint(
                'Downloading, screen-recording, or sharing films outside the Platform.'),
            _buildBulletPoint(
                'Using content for commercial purposes without explicit permission.'),
            const SizedBox(height: 8),
            const Text(
              'Violation of these restrictions may result in account suspension or legal action.',
              style: TextStyle(
                  color: Colors.white54,
                  fontStyle: FontStyle.italic,
                  fontSize: 16),
            ),
            const SizedBox(height: 40),
            _buildSectionTitle('5. Payment and Transactions'),
            _buildSubHeader('Payment Methods'),
            _buildParagraph(
                'We accept payments via Cambodia Bakong KHQR. Users can pay securely using any mobile banking application in Cambodia. Payment details such as name and account number are stored as part of our payment integration system.'),
            const SizedBox(height: 16),
            _buildSubHeader('Delivery and Fulfillment'),
            _buildParagraph(
                'Upon successful payment, users can instantly access their selected films with no waiting time. Please ensure the accuracy of your payment information to avoid disruptions.'),
            const SizedBox(height: 40),
            _buildSectionTitle('6. User Conduct'),
            _buildParagraph(
                'Users agree to use the Platform responsibly and refrain from:'),
            _buildBulletPoint('Engaging in illegal activities.'),
            _buildBulletPoint(
                'Attempting to hack, disrupt, or misuse the Platform.'),
            _buildBulletPoint(
                'Sharing content that is abusive, offensive, or inappropriate.'),
            const SizedBox(height: 40),
            _buildSectionTitle('7. Third-party Links'),
            _buildParagraph(
                'Our Platform may contain links to third-party websites or services. We are not responsible for the content, policies, or practices of these third parties.'),
            const SizedBox(height: 40),
            _buildSectionTitle('8. Limitation of Liability'),
            _buildParagraph(
                'Anajak will not be held liable for any indirect, incidental, or consequential damages arising from your use of the Platform. We provide content "as is" and do not guarantee uninterrupted service.'),
            const SizedBox(height: 40),
            _buildSectionTitle('9. Changes to Terms'),
            _buildParagraph(
                'We reserve the right to update these Terms at any time. Significant changes will be communicated to users via email or Platform notifications. Continued use of the Platform constitutes acceptance of the updated Terms.'),
            const SizedBox(height: 40),
            _buildSectionTitle('10. Governing Law'),
            _buildParagraph(
                'These Terms are governed by the laws of Cambodia. Any disputes arising from or relating to these Terms will be subject to the exclusive jurisdiction of Cambodian courts.'),
            const SizedBox(height: 60),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroText() {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            height: 1.6,
            fontFamily: 'serif'),
        children: [
          const TextSpan(text: 'Welcome to Anajak ("we," "our," "us"). These '),
          const TextSpan(
              text: 'Terms of Service',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const TextSpan(
              text:
                  ' ("Terms") govern your use of our website and services, accessible at '),
          TextSpan(
            text: 'https://www.anajak.com/',
            style: const TextStyle(
                color: AppColors.navGold, decoration: TextDecoration.underline),
          ),
          const TextSpan(
              text:
                  ' (the "Platform"). By accessing or using our Platform, you agree to comply with these Terms. If you do not agree, please refrain from using our Platform.'),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.bold,
          fontFamily: 'serif',
        ),
      ),
    );
  }

  Widget _buildSubHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          decoration: TextDecoration.underline,
          decorationColor: Colors.white24,
          fontFamily: 'serif',
        ),
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        text,
        style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            height: 1.6,
            fontFamily: 'serif'),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBulletDot(),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontFamily: 'serif'),
                children: [
                  TextSpan(
                      text: '$label: ',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white)),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkItem(String label, String link) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBulletDot(),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontFamily: 'serif'),
                children: [
                  TextSpan(
                      text: '$label: ',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white)),
                  TextSpan(
                    text: link,
                    style: const TextStyle(
                        color: AppColors.navGold,
                        decoration: TextDecoration.underline),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBulletDot(),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      height: 1.5,
                      fontFamily: 'serif'))),
        ],
      ),
    );
  }

  Widget _buildBulletDot() {
    return Container(
      margin: const EdgeInsets.only(right: 12.0, top: 10.0),
      width: 6,
      height: 6,
      decoration:
          const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        Container(height: 1, color: Colors.white12, width: double.infinity),
        const SizedBox(height: 30),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
                color: Colors.white54,
                fontSize: 15,
                height: 1.5,
                fontFamily: 'serif'),
            children: [
              TextSpan(
                  text:
                      'For further assistance or inquiries, please contact us at '),
              TextSpan(
                  text: 'info@anajakhd.com',
                  style: TextStyle(color: AppColors.navGold)),
              TextSpan(text: ' or through our '),
              TextSpan(
                  text: 'Telegram support',
                  style: TextStyle(color: AppColors.navGold)),
              TextSpan(text: '.'),
            ],
          ),
        ),
      ],
    );
  }
}
