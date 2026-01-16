import 'package:flutter/material.dart';
import 'package:smart_kebele/models/user.dart'; // Add this import

class HelpSupportScreen extends StatelessWidget {
  final User user; // Add user parameter

  const HelpSupportScreen(
      {super.key, required this.user}); // Update constructor

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF033D8F),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Help & Support',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Get help with your request',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Refresh action
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildSupportOption(
              icon: Icons.help_outline,
              label: 'FAQS',
              onTap: () {
                // Navigate to FAQs
              },
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.chat_bubble_outline,
              label: 'Contact Support',
              onTap: () {
                // Navigate to Constant Support
              },
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.chat,
              label: 'Live Chat',
              onTap: () {
                // Navigate to Live Chat
              },
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.report_problem, // Changed icon
              label: 'Report an issue',
              onTap: () {
                _showReportIssueDialog(context);
              },
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.description,
              label: 'User Guides',
              onTap: () {
                // Navigate to User Guides
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white, // Changed to white
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color:
                    const Color(0xFF033D8F).withOpacity(0.1), // Changed color
                borderRadius: BorderRadius.circular(10), // Slightly rounded
              ),
              child: Icon(
                icon,
                color: const Color(0xFF033D8F), // Changed to match theme
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600, // Made bolder
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right,
              color: Colors.grey[400],
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _showReportIssueDialog(BuildContext context) {
    final issueController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.report_problem,
              color: Color(0xFFF44336),
            ),
            SizedBox(width: 12),
            Text(
              'Report an Issue',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please describe the issue you\'re experiencing:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: issueController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Type your issue here...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'User: ${user.fullName} (${user.kebeleId})',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (issueController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please describe the issue'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              // Here you would typically send the issue to your backend
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Issue reported successfully!'),
                  backgroundColor: Colors.green[700],
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF033D8F),
              foregroundColor: Colors.white,
            ),
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }
}
