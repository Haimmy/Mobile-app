import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:smart_kebele/models/user.dart';
import 'package:smart_kebele/models/citizen.dart';
import 'package:smart_kebele/models/family.dart';
import 'package:smart_kebele/models/house.dart';
import 'package:smart_kebele/screens/new_id_request_form.dart';
import 'package:smart_kebele/screens/family_info_screen.dart';
import 'package:smart_kebele/screens/my_applications_screen.dart';
import 'package:smart_kebele/screens/help_support_screen.dart';
import 'package:smart_kebele/screens/login_screen.dart';

class CitizenDashboard extends StatefulWidget {
  final User user;

  const CitizenDashboard({super.key, required this.user});

  @override
  State<CitizenDashboard> createState() => _CitizenDashboardState();
}

class _CitizenDashboardState extends State<CitizenDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Citizen? _citizen;
  Family? _family;
  House? _house;
  int _totalRequests = 0;
  int _pendingRequests = 0;
  int _approvedRequests = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      // Load citizen data
      final citizenDoc =
          await _firestore.collection('citizens').doc(widget.user.id).get();

      if (citizenDoc.exists) {
        _citizen = Citizen.fromMap({
          'id': citizenDoc.id,
          ...citizenDoc.data()!,
        });
      }

      // Load family data
      final familyQuery = await _firestore
          .collection('families')
          .where('childrenIds', arrayContains: widget.user.id)
          .limit(1)
          .get();

      if (familyQuery.docs.isNotEmpty) {
        _family = Family.fromFirestore(familyQuery.docs.first);
      }

      // Load house data
      final houseQuery = await _firestore
          .collection('houses')
          .where('ownerId', isEqualTo: widget.user.id)
          .limit(1)
          .get();

      if (houseQuery.docs.isNotEmpty) {
        _house = House.fromFirestore(houseQuery.docs.first);
      }

      // Load requests statistics
      final requestsQuery = await _firestore
          .collection('kebeleRequests')
          .where('citizenId', isEqualTo: widget.user.id)
          .get();

      _totalRequests = requestsQuery.docs.length;
      _pendingRequests = requestsQuery.docs
          .where((doc) => doc.data()['status'] == 'pending')
          .length;
      _approvedRequests = requestsQuery.docs
          .where((doc) => doc.data()['status'] == 'approved')
          .length;
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: Color(0xFF033D8F),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Loading your dashboard...',
                    style: theme.textTheme.bodyLarge!.copyWith(
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              color: const Color(0xFF033D8F),
              backgroundColor: Colors.white,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  // Blue Header with dynamic height
                  SliverAppBar(
                    expandedHeight: (_citizen?.isVerified ?? false) ? 240 : 220,
                    pinned: true,
                    floating: false,
                    backgroundColor: const Color(0xFF033D8F),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF1E88E5),
                              Color(0xFF033D8F),
                            ],
                          ),
                        ),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: 20,
                              right: 20,
                              top: 50,
                              bottom: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Row(
                                  children: [
                                    // Profile Circle
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                      child: _citizen?.photoPath != null
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(28),
                                              child: Image.network(
                                                _citizen!.photoPath!,
                                                width: 56,
                                                height: 56,
                                                fit: BoxFit.cover,
                                                loadingBuilder: (context, child,
                                                    loadingProgress) {
                                                  if (loadingProgress == null) {
                                                    return child;
                                                  }
                                                  return const Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                                  );
                                                },
                                              ),
                                            )
                                          : const Icon(
                                              Icons.person,
                                              size: 32,
                                              color: Color(0xFF033D8F),
                                            ),
                                    ),
                                    const Spacer(),
                                    // Icons in header
                                    IconButton(
                                      icon: const Icon(Icons.notifications_none,
                                          color: Colors.white, size: 24),
                                      onPressed: () {
                                        // Navigate to notifications
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.settings_outlined,
                                          color: Colors.white, size: 24),
                                      onPressed: () {
                                        // Navigate to settings
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  widget.user.fullName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'KebeleID: ${widget.user.kebeleId}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (_citizen?.isVerified ?? false)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4CAF50)
                                          .withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFF4CAF50),
                                        width: 1,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          color: Color(0xFF4CAF50),
                                          size: 14,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Verified citizen',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Dashboard Content
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Overview Section Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Overview',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Overview your current status & statistics',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: _loadDashboardData,
                                icon: const Icon(
                                  Icons.refresh,
                                  size: 16,
                                  color: Color(0xFF033D8F),
                                ),
                                label: const Text(
                                  'Refresh',
                                  style: TextStyle(
                                    color: Color(0xFF033D8F),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Statistics Grid
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.3,
                            children: [
                              _buildStatCard(
                                icon: Icons.description_outlined,
                                title: 'Total request',
                                value: '$_totalRequests',
                                color: const Color(0xFF033D8F),
                                trend: null,
                                isPositive: null,
                              ),
                              _buildStatCard(
                                icon: Icons.pending_outlined,
                                title: 'pending',
                                value: '$_pendingRequests',
                                color: const Color(0xFFFFA726),
                                trend: null,
                                isPositive: null,
                              ),
                              _buildStatCard(
                                icon: Icons.check_circle_outline,
                                title: 'Approved',
                                value: '$_approvedRequests',
                                color: const Color(0xFF66BB6A),
                                trend: null,
                                isPositive: null,
                              ),
                              _buildStatCard(
                                icon: Icons.people_outline,
                                title: 'Family',
                                value: _family != null ? 'None' : 'None',
                                color: const Color(0xFF42A5F5),
                                trend: null,
                                isPositive: null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Quick Actions Header
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Quick Actions',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.refresh,
                                    size: 16,
                                    color: Color(0xFF033D8F),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Refresh',
                                    style: TextStyle(
                                      color: Color(0xFF033D8F),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Action Cards
                          _buildActionCard(
                            context,
                            icon: Icons.credit_card_outlined,
                            title: 'Request Kebele ID',
                            subtitle: 'Apply for a new Kebele ID card',
                            color: const Color(0xFF033D8F),
                            onTap: () {
                              if (_citizen == null || !_citizen!.isVerified) {
                                _showVerificationRequiredDialog(context);
                                return;
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => NewIdRequestForm(
                                    citizen: _citizen!,
                                    user: widget.user,
                                  ),
                                ),
                              ).then((_) => _loadDashboardData());
                            },
                          ),
                          const SizedBox(height: 10),

                          _buildActionCard(
                            context,
                            icon: Icons.people_outline,
                            title: 'Family Information',
                            subtitle: 'View parents, children & relatives',
                            color: const Color(0xFF033D8F),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FamilyInfoScreen(
                                    user: widget.user,
                                    family: _family,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),

                          if (_house != null)
                            _buildActionCard(
                              context,
                              icon: Icons.home_outlined,
                              title: 'House Information',
                              subtitle: 'View house plan & details',
                              color: const Color(0xFF033D8F),
                              onTap: () {
                                _showHouseDetails(context);
                              },
                            ),
                          if (_house != null) const SizedBox(height: 10),

                          _buildActionCard(
                            context,
                            icon: Icons.description_outlined,
                            title: 'My Application',
                            subtitle: 'Track your ID request',
                            color: const Color(0xFF033D8F),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MyApplicationsScreen(
                                    user: widget.user,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),

                          _buildActionCard(
                            context,
                            icon: Icons.help_outline,
                            title: 'Help & Support',
                            subtitle: 'Get help with your request',
                            color: const Color(0xFF033D8F),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => HelpSupportScreen(
                                    user: widget.user,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 24),

                          // Logout Button
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final bool? shouldLogout =
                                    await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Logout'),
                                    content: const Text(
                                        'Are you sure you want to logout?'),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFFFF5252),
                                        ),
                                        child: const Text('Logout'),
                                      ),
                                    ],
                                  ),
                                );

                                if (shouldLogout == true) {
                                  await firebase_auth.FirebaseAuth.instance
                                      .signOut();

                                  try {
                                    await GoogleSignIn().signOut();
                                  } catch (e) {
                                    debugPrint('Google sign out error: $e');
                                  }

                                  if (mounted) {
                                    Navigator.of(context).pushAndRemoveUntil(
                                      MaterialPageRoute(
                                        builder: (_) => const LoginScreen(),
                                      ),
                                      (route) => false,
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF5252),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              icon: const Icon(Icons.logout, size: 20),
                              label: const Text(
                                "Logout",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_citizen == null || !_citizen!.isVerified) {
            _showVerificationRequiredDialog(context);
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => NewIdRequestForm(
                citizen: _citizen!,
                user: widget.user,
              ),
            ),
          ).then((_) => _loadDashboardData());
        },
        backgroundColor: const Color(0xFFA0C8F9),
        foregroundColor: const Color(0xFF033D8F),
        icon: const Icon(Icons.add, size: 20),
        label: const Text(
          "New Request",
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        elevation: 4,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  // Stat Card Widget
  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required String? trend,
    required bool? isPositive,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
              fontWeight: FontWeight.w400,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Action Card Widget
  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHouseDetails(BuildContext context) {
    if (_house == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'House Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.close,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Property details and information',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    if (_house!.housePlanUrl != null) ...[
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey[200]!,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _house!.housePlanUrl!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                height: 200,
                                color: Colors.grey[100],
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) => Container(
                              height: 200,
                              color: Colors.grey[100],
                              child: Icon(
                                Icons.home_outlined,
                                size: 60,
                                color: Colors.grey[400],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    _buildInfoRow(
                      context,
                      label: 'Owner',
                      value: _house!.ownerName,
                    ),
                    Divider(height: 24, color: Colors.grey[200]),
                    _buildInfoRow(
                      context,
                      label: 'Address',
                      value: _house!.address,
                    ),
                    Divider(height: 24, color: Colors.grey[200]),
                    _buildInfoRow(
                      context,
                      label: 'City',
                      value: _house!.city,
                    ),
                    Divider(height: 24, color: Colors.grey[200]),
                    _buildInfoRow(
                      context,
                      label: 'Kebele',
                      value: _house!.kebeleId,
                    ),
                    if (_house!.area != null) ...[
                      Divider(height: 24, color: Colors.grey[200]),
                      _buildInfoRow(
                        context,
                        label: 'Area',
                        value: '${_house!.area} m²',
                      ),
                    ],
                    if (_house!.rooms != null) ...[
                      Divider(height: 24, color: Colors.grey[200]),
                      _buildInfoRow(
                        context,
                        label: 'Rooms',
                        value: '${_house!.rooms}',
                      ),
                    ],
                    Divider(height: 24, color: Colors.grey[200]),
                    _buildInfoRow(
                      context,
                      label: 'Registration Date',
                      value:
                          '${_house!.registrationDate.day}/${_house!.registrationDate.month}/${_house!.registrationDate.year}',
                    ),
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

  Widget _buildInfoRow(BuildContext context,
      {required String label, required String value}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  void _showVerificationRequiredDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.verified_user_outlined,
              color: Color(0xFF033D8F),
            ),
            SizedBox(width: 12),
            Text(
              'Verification Required',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: const Text(
          'You need to be a verified citizen to request a Kebele ID. Please complete your citizen verification process first.',
          style: TextStyle(fontSize: 14),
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
              Navigator.pop(context);
              // Navigate to verification screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF033D8F),
              foregroundColor: Colors.white,
            ),
            child: const Text('Start Verification'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
