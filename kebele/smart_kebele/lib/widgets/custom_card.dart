import 'package:flutter/material.dart';

class CustomCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status;

  const CustomCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor =
        status == "Approved" || status == "Verified" ? Colors.green : Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.description),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Chip(
          label: Text(status),
          backgroundColor: statusColor,
        ),
      ),
    );
  }
}
