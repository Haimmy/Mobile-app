import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_kebele/models/user.dart';
import 'package:smart_kebele/models/family.dart';
import 'package:smart_kebele/models/citizen.dart';

class FamilyInfoScreen extends StatefulWidget {
  final User user;
  final Family? family;

  const FamilyInfoScreen({
    super.key,
    required this.user,
    this.family,
  });

  @override
  State<FamilyInfoScreen> createState() => _FamilyInfoScreenState();
}

class _FamilyInfoScreenState extends State<FamilyInfoScreen> {
  Family? _family;
  Citizen? _father;
  Citizen? _mother;
  List<Citizen> _children = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _family = widget.family;
    _loadFamilyDetails();
  }

  Future<void> _loadFamilyDetails() async {
    setState(() => _isLoading = true);

    try {
      // Load family if not provided
      if (_family == null) {
        final familyQuery = await FirebaseFirestore.instance
            .collection('families')
            .where('childrenIds', arrayContains: widget.user.id)
            .limit(1)
            .get();

        if (familyQuery.docs.isNotEmpty) {
          _family = Family.fromFirestore(familyQuery.docs.first);
        }
      }

      if (_family != null) {
        // Load father
        if (_family!.fatherId != null) {
          final fatherDoc = await FirebaseFirestore.instance
              .collection('citizens')
              .doc(_family!.fatherId)
              .get();

          if (fatherDoc.exists) {
            _father = Citizen.fromMap({
              'id': fatherDoc.id,
              ...fatherDoc.data()!,
            });
          }
        }

        // Load mother
        if (_family!.motherId != null) {
          final motherDoc = await FirebaseFirestore.instance
              .collection('citizens')
              .doc(_family!.motherId)
              .get();

          if (motherDoc.exists) {
            _mother = Citizen.fromMap({
              'id': motherDoc.id,
              ...motherDoc.data()!,
            });
          }
        }

        // Load children
        if (_family!.childrenIds.isNotEmpty) {
          final childrenDocs = await FirebaseFirestore.instance
              .collection('citizens')
              .where(FieldPath.documentId, whereIn: _family!.childrenIds)
              .get();

          _children = childrenDocs.docs
              .map((doc) => Citizen.fromMap({
                    'id': doc.id,
                    ...doc.data(),
                  }))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('Error loading family: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Family Information'),
        backgroundColor:
            const Color(0xFF033D8F), // Updated to match your app's nav bar
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _family == null
              ? _buildNoFamilyView()
              : RefreshIndicator(
                  onRefresh: _loadFamilyDetails,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Family Tree Illustration
                        _buildFamilyTree(),
                        const SizedBox(height: 24),

                        // Parents Section
                        const Text(
                          'Parents',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (_father != null)
                          _buildMemberCard(
                            citizen: _father!,
                            relation: 'Father',
                            icon: Icons.man,
                            color: const Color(0xFF3B82F6),
                          ),
                        const SizedBox(height: 12),

                        if (_mother != null)
                          _buildMemberCard(
                            citizen: _mother!,
                            relation: 'Mother',
                            icon: Icons.woman,
                            color: const Color(0xFFEC4899),
                          ),
                        const SizedBox(height: 24),

                        // Children Section
                        if (_children.isNotEmpty) ...[
                          Text(
                            'Children (${_children.length})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._children.map((child) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildMemberCard(
                                  citizen: child,
                                  relation: 'Child',
                                  icon: Icons.child_care,
                                  color: const Color(0xFF10B981),
                                ),
                              )),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildFamilyTree() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Family Tree',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // Parents Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildTreeNode(
                name: _father?.fullName ?? 'Father',
                icon: Icons.man,
                color: const Color(0xFF3B82F6),
              ),
              _buildTreeNode(
                name: _mother?.fullName ?? 'Mother',
                icon: Icons.woman,
                color: const Color(0xFFEC4899),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Connection Lines
          CustomPaint(
            size: const Size(200, 40),
            painter: FamilyTreePainter(),
          ),

          // Children Row
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: _children
                .map(
                  (child) => _buildTreeNode(
                    name: child.fullName.split(' ').first,
                    icon: Icons.child_care,
                    color: const Color(0xFF10B981),
                    isSmall: true,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTreeNode({
    required String name,
    required IconData icon,
    required Color color,
    bool isSmall = false,
  }) {
    return Column(
      children: [
        Container(
          width: isSmall ? 50 : 60,
          height: isSmall ? 50 : 60,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(icon, color: color, size: isSmall ? 24 : 30),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: isSmall ? 60 : 80,
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isSmall ? 11 : 13,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildMemberCard({
    required Citizen citizen,
    required String relation,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: citizen.photoPath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      citizen.photoPath!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Icon(icon, color: color, size: 30),
                    ),
                  )
                : Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  citizen.fullName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  relation,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      citizen.isVerified ? Icons.verified : Icons.pending,
                      size: 14,
                      color: citizen.isVerified ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      citizen.isVerified ? 'Verified' : 'Pending',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            citizen.isVerified ? Colors.green : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: color),
        ],
      ),
    );
  }

  Widget _buildNoFamilyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.family_restroom,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          const Text(
            'No family information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No family information details are not registered yet',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Painter for Family Tree Lines
class FamilyTreePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey[400]!
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Horizontal line
    canvas.drawLine(
      Offset(size.width * 0.2, size.height * 0.5),
      Offset(size.width * 0.8, size.height * 0.5),
      paint,
    );

    // Vertical line
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.5),
      Offset(size.width * 0.5, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
