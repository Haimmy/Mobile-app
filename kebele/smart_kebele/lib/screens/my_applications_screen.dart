import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_kebele/models/user.dart';
import 'package:intl/intl.dart';

class MyApplicationsScreen extends StatefulWidget {
  final User user;

  const MyApplicationsScreen({super.key, required this.user});

  @override
  State<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends State<MyApplicationsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);

    try {
      Query query = _firestore
          .collection('kebeleRequests')
          .where('citizenId', isEqualTo: widget.user.id);

      if (_filterStatus != 'all') {
        query = query.where('status', isEqualTo: _filterStatus);
      }

      final snapshot =
          await query.orderBy('requestDate', descending: true).get();

      setState(() {
        _requests = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            'id': doc.id,
            ...data,
          };
        }).toList();
      });
    } catch (e) {
      debugPrint('Error loading requests: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Custom colors as specified
    const navBarColor = Color(0xFF033D8F); // Navigation bar color
    const submitButtonColor = Color(0xFFA0C8F9); // Submit request button color
    const lightGrayBackground = Color(0xFFF5F5F5);
    const white = Colors.white;
    const darkText = Color(0xFF212121);
    const grayText = Color(0xFF757575);
    const primaryBlue = Color(0xFF1976D2);

    return Scaffold(
      backgroundColor: lightGrayBackground,
      body: CustomScrollView(
        slivers: [
          // App Bar with custom nav bar color
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            backgroundColor: navBarColor,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  color: navBarColor,
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'My Applications',
                          style: theme.textTheme.headlineSmall!.copyWith(
                            color: white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Track all your ID requests',
                          style: theme.textTheme.bodyLarge!.copyWith(
                            color: white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadRequests,
                color: white,
                tooltip: 'Refresh',
              ),
            ],
          ),

          // Filter Chips Section
          SliverPadding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Filter by Status',
                    style: theme.textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                      color: grayText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', 'all', primaryBlue, white,
                            darkText, grayText),
                        const SizedBox(width: 8),
                        _buildFilterChip('Pending', 'pending', primaryBlue,
                            white, darkText, grayText),
                        const SizedBox(width: 8),
                        _buildFilterChip('Approved', 'approved', primaryBlue,
                            white, darkText, grayText),
                        const SizedBox(width: 8),
                        _buildFilterChip('Rejected', 'rejected', primaryBlue,
                            white, darkText, grayText),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Loading State
          if (_isLoading)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: primaryBlue),
                    const SizedBox(height: 20),
                    Text(
                      'Loading your applications...',
                      style: theme.textTheme.bodyLarge!.copyWith(
                        color: grayText,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Empty State
          if (!_isLoading && _requests.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(
                  theme, submitButtonColor, white, darkText, grayText),
            ),

          // Requests List
          if (!_isLoading && _requests.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildRequestCard(_requests[index], theme,
                          primaryBlue, white, darkText, grayText),
                    );
                  },
                  childCount: _requests.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, Color primaryBlue,
      Color white, Color darkText, Color grayText) {
    final isSelected = _filterStatus == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _filterStatus = value);
          _loadRequests();
        }
      },
      selectedColor: primaryBlue,
      backgroundColor: white,
      labelStyle: TextStyle(
        color: isSelected ? white : darkText,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? primaryBlue : Colors.grey.shade300,
        ),
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request, ThemeData theme,
      Color primaryBlue, Color white, Color darkText, Color grayText) {
    final status = request['status'] as String;
    final isPaid = request['isPaid'] as bool? ?? false;
    final requestDate = (request['requestDate'] as Timestamp?)?.toDate();
    final requestId = request['id'] as String;
    final requestType = request['requestType'] as String;

    final statusConfig = _getStatusConfig(status);
    final paymentConfig = _getPaymentConfig(isPaid);

    return Card(
      elevation: 2,
      color: white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showRequestDetails(
            request, theme, primaryBlue, white, darkText, grayText),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: statusConfig['color'].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      statusConfig['icon'] as IconData,
                      color: statusConfig['color'] as Color,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          requestType.toUpperCase(),
                          style: theme.textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID: ${requestId.substring(0, 8).toUpperCase()}',
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: grayText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: statusConfig['color'].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: statusConfig['color'],
                        width: 1,
                      ),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: statusConfig['color'],
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 16),

              // Info Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildInfoItem(
                    Icons.calendar_month_outlined,
                    requestDate != null
                        ? DateFormat('MMM dd, yyyy').format(requestDate)
                        : 'N/A',
                    theme,
                    grayText,
                  ),
                  _buildInfoItem(
                    Icons.payments_outlined,
                    isPaid ? 'Paid' : 'Pending',
                    theme,
                    grayText,
                    color: paymentConfig['color'] as Color,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Fee Info
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Service Fee',
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: grayText,
                    ),
                  ),
                  Text(
                    'ETB ${request['feeAmount']?.toStringAsFixed(2) ?? '0.00'}',
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                ],
              ),

              // Action Button (if applicable)
              if (!isPaid && status == 'pending') ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _processPayment(
                        request, theme, primaryBlue, white, darkText, grayText),
                    icon: const Icon(Icons.payments_outlined, size: 20),
                    label: const Text('Pay Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      foregroundColor: white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _getStatusConfig(String status) {
    switch (status) {
      case 'approved':
        return {
          'color': Colors.green,
          'icon': Icons.check_circle_outline,
        };
      case 'rejected':
        return {
          'color': Colors.red,
          'icon': Icons.cancel_outlined,
        };
      case 'pending':
        return {
          'color': Colors.orange,
          'icon': Icons.pending_outlined,
        };
      default:
        return {
          'color': Colors.grey,
          'icon': Icons.hourglass_empty_outlined,
        };
    }
  }

  Map<String, dynamic> _getPaymentConfig(bool isPaid) {
    return {
      'color': isPaid ? Colors.green : Colors.orange,
      'icon': isPaid ? Icons.check_circle_outline : Icons.pending_outlined,
    };
  }

  Widget _buildInfoItem(
    IconData icon,
    String text,
    ThemeData theme,
    Color grayText, {
    Color? color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color ?? grayText),
        const SizedBox(width: 8),
        Text(
          text,
          style: theme.textTheme.bodyMedium!.copyWith(
            color: color ?? grayText,
            fontWeight: color != null ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme, Color submitButtonColor, Color white,
      Color darkText, Color grayText) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.inbox_outlined,
          size: 80,
          color: grayText.withOpacity(0.5),
        ),
        const SizedBox(height: 24),
        Text(
          'No Applications Found',
          style: theme.textTheme.titleLarge!.copyWith(
            fontWeight: FontWeight.bold,
            color: darkText,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'You haven\'t submitted any ID requests yet',
          style: theme.textTheme.bodyLarge!.copyWith(
            color: grayText,
          ),
        ),
        const SizedBox(height: 32),
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('Submit New Request'),
          style: ElevatedButton.styleFrom(
            backgroundColor: submitButtonColor,
            foregroundColor: darkText,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          ),
        ),
      ],
    );
  }

  void _showRequestDetails(
    Map<String, dynamic> request,
    ThemeData theme,
    Color primaryBlue,
    Color white,
    Color darkText,
    Color grayText,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              // Draggable handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: grayText.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Application Details',
                          style: theme.textTheme.titleLarge!.copyWith(
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.close_rounded,
                            color: grayText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Request #${request['id'].toString().substring(0, 8).toUpperCase()}',
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: grayText,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    if (request['photoUrl'] != null) ...[
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.grey.shade200,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(
                            request['photoUrl'],
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                height: 200,
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                    color: primaryBlue,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) => Container(
                              height: 200,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                Icons.photo_outlined,
                                size: 60,
                                color: grayText,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    _buildDetailRow(
                      context,
                      label: 'Request Type',
                      value: request['requestType']?.toString() ?? 'N/A',
                      darkText: darkText,
                      grayText: grayText,
                    ),
                    const Divider(height: 32),
                    _buildDetailRow(
                      context,
                      label: 'Status',
                      value: (request['status'] as String).toUpperCase(),
                      valueColor:
                          _getStatusConfig(request['status'] as String)['color']
                              as Color,
                      darkText: darkText,
                      grayText: grayText,
                    ),
                    const Divider(height: 32),
                    _buildDetailRow(
                      context,
                      label: 'Citizen Name',
                      value: request['citizenName']?.toString() ?? 'N/A',
                      darkText: darkText,
                      grayText: grayText,
                    ),
                    const Divider(height: 32),
                    _buildDetailRow(
                      context,
                      label: "Mother's Name",
                      value: request['motherName']?.toString() ?? 'N/A',
                      darkText: darkText,
                      grayText: grayText,
                    ),
                    const Divider(height: 32),
                    _buildDetailRow(
                      context,
                      label: 'Fee Amount',
                      value:
                          'ETB ${request['feeAmount']?.toStringAsFixed(2) ?? '0.00'}',
                      valueColor: primaryBlue,
                      darkText: darkText,
                      grayText: grayText,
                    ),
                    const Divider(height: 32),
                    _buildDetailRow(
                      context,
                      label: 'Payment Status',
                      value: (request['isPaid'] ?? false) ? 'Paid' : 'Pending',
                      valueColor: (request['isPaid'] ?? false)
                          ? Colors.green
                          : Colors.orange,
                      darkText: darkText,
                      grayText: grayText,
                    ),
                    if (request['rejectionReason'] != null) ...[
                      const Divider(height: 32),
                      _buildDetailRow(
                        context,
                        label: 'Rejection Reason',
                        value: request['rejectionReason'],
                        valueColor: Colors.red,
                        darkText: darkText,
                        grayText: grayText,
                      ),
                    ],
                    if (request['adminNotes'] != null) ...[
                      const Divider(height: 32),
                      _buildDetailRow(
                        context,
                        label: 'Admin Notes',
                        value: request['adminNotes'],
                        darkText: darkText,
                        grayText: grayText,
                      ),
                    ],
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    required String value,
    Color? valueColor,
    required Color darkText,
    required Color grayText,
  }) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium!.copyWith(
            color: grayText,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: theme.textTheme.bodyLarge!.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? darkText,
            ),
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _processPayment(
    Map<String, dynamic> request,
    ThemeData theme,
    Color primaryBlue,
    Color white,
    Color darkText,
    Color grayText,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: white,
        title: Text(
          'Complete Payment',
          style: theme.textTheme.titleLarge!.copyWith(
            fontWeight: FontWeight.bold,
            color: darkText,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Service Fee',
              style: theme.textTheme.bodyLarge!.copyWith(
                color: grayText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ETB ${request['feeAmount']?.toStringAsFixed(2) ?? '0.00'}',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: primaryBlue,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Click "Pay Now" to proceed with payment. You can pay at the kebele office.',
              style: theme.textTheme.bodyMedium!.copyWith(
                color: grayText,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: grayText),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: white,
            ),
            child: const Text('Mark as Paid'),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );

    if (result == true) {
      await _markAsPaid(request['id'], theme, primaryBlue, white, grayText);
    }
  }

  Future<void> _markAsPaid(
    String requestId,
    ThemeData theme,
    Color primaryBlue,
    Color white,
    Color grayText,
  ) async {
    try {
      await _firestore.collection('kebeleRequests').doc(requestId).update({
        'isPaid': true,
      });

      await _firestore.collection('notifications').add({
        'userId': widget.user.id,
        'title': 'Payment Recorded',
        'message': 'Your payment has been recorded as completed.',
        'type': 'payment',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment recorded successfully!',
            style: TextStyle(color: white),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

      await _loadRequests();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment update failed: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }
}
