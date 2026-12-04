import 'package:flutter/material.dart';
import 'package:maintera/core/constants/app_colors.dart';
import '../models/permission.dart';
import '../models/request_model.dart';
import '../services/auth_manager.dart';
import '../services/request_service.dart';
import '../widgets/new_request_sheet.dart';

class MyRequestsScreen extends StatefulWidget {
  final bool autoOpenCreate;

  const MyRequestsScreen({super.key, this.autoOpenCreate = false});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  final RequestService _requestService = RequestServiceImpl();
  final TextEditingController _searchController = TextEditingController();

  List<RequestModel> _allRequests = [];
  bool _isLoading = true;
  int _selectedTab = 0; // 0: Active, 1: All, 2: Completed
  String _searchQuery = '';
  String? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _loadRequests();

    if (widget.autoOpenCreate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showNewRequestModal();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRequests() async {
    final requests = await _requestService.getAllRequests();
    if (mounted) {
      setState(() {
        _allRequests = List.from(requests);
        _isLoading = false;
      });
    }
  }

  List<RequestModel> get _filteredRequests {
    return _allRequests.where((request) {
      // Tab filter
      if (_selectedTab == 0 &&
          (request.status == RequestStatus.resolved ||
              request.status == RequestStatus.rejected)) {
        return false;
      }
      if (_selectedTab == 2 && request.status != RequestStatus.resolved) {
        return false;
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchTitle = request.title.toLowerCase().contains(query);
        final matchLocation = request.location.toLowerCase().contains(query);
        final matchCode = request.code.toLowerCase().contains(query);
        if (!matchTitle && !matchLocation && !matchCode) {
          return false;
        }
      }

      // Category filter
      if (_categoryFilter != null && _categoryFilter!.isNotEmpty) {
        if (!request.title.toLowerCase().contains(
          _categoryFilter!.toLowerCase(),
        )) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  int get _activeCount {
    return _allRequests
        .where(
          (r) =>
              r.status != RequestStatus.resolved &&
              r.status != RequestStatus.rejected,
        )
        .length;
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final categories = [
              'All',
              'Air conditioner',
              'Elevator',
              'Lights',
              'Water',
            ];
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter Requests',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A2E26),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close,
                            color: Color(0xFF7D8E87),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Category',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF7D8E87),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final isSelected =
                            (_categoryFilter == null && cat == 'All') ||
                            _categoryFilter == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          selectedColor: const Color(0xFF2E7D5B),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF1A2E26),
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                          backgroundColor: const Color(0xFFF0F4F2),
                          onSelected: (val) {
                            setModalState(() {
                              setState(() {
                                _categoryFilter = (cat == 'All') ? null : cat;
                              });
                            });
                            Navigator.pop(context);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showNewRequestModal() {
    NewMaintenanceRequestSheet.show(context).then((newReq) {
      if (newReq != null) {
        _loadRequests();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 6.0),
        child: InkWell(
          onTap: _showNewRequestModal,
          borderRadius: BorderRadius.circular(25),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              color: const Color(0xFF1D3F33),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1D3F33).withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'New request',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF234B3C)),
              )
            : Column(
                children: [
                  // Top section (Header, Search, Tabs)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 12.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Title + Notification Bell
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'My requests',
                                  style: TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: Color(0xFF1A2E26),
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Track every issue you report',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xFF7D8E87),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // Search Bar + Filter Button
                        Row(
                          children: [
                            // Search field
                            Expanded(
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE8ECE9),
                                    width: 1.0,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.search_rounded,
                                      size: 20,
                                      color: Color(0xFF98A7A0),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: _searchController,
                                        onChanged: (val) {
                                          setState(() => _searchQuery = val);
                                        },
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: AppColors.surface,
                                        ),
                                        decoration: const InputDecoration(
                                          hintText: 'Search',
                                          hintStyle: TextStyle(
                                            fontSize: 13.5,
                                            color: Color(0xFF98A7A0),
                                          ),
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Filter Button
                            InkWell(
                              onTap: _showFilterSheet,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE8ECE9),
                                    width: 1.0,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.tune_rounded,
                                  size: 20,
                                  color: Color(0xFF4A6157),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Segmented Tab Filter (Active, All, Completed)
                        Container(
                          height: 44,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECEFEF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              // Active tab
                              Expanded(
                                child: _buildTabButton(
                                  title: 'Active',
                                  count: _activeCount,
                                  isSelected: _selectedTab == 0,
                                  onTap: () => setState(() => _selectedTab = 0),
                                ),
                              ),
                              // All tab
                              Expanded(
                                child: _buildTabButton(
                                  title: 'All',
                                  count: null,
                                  isSelected: _selectedTab == 1,
                                  onTap: () => setState(() => _selectedTab = 1),
                                ),
                              ),
                              // Completed tab
                              Expanded(
                                child: _buildTabButton(
                                  title: 'Completed',
                                  count: null,
                                  isSelected: _selectedTab == 2,
                                  onTap: () => setState(() => _selectedTab = 2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Requests List
                  Expanded(
                    child: _filteredRequests.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.assignment_outlined,
                                    size: 48,
                                    color: const Color(
                                      0xFF98A7A0,
                                    ).withValues(alpha: 0.6),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No requests found',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1A2E26),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'No maintenance issues match your search or filter.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF7D8E87),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(
                              left: 20,
                              right: 20,
                              top: 4,
                              bottom: 80, // room for floating action button
                            ),
                            itemCount: _filteredRequests.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final request = _filteredRequests[index];
                              return _buildRequestCard(request);
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required int? count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFF1A2E26)
                    : const Color(0xFF7D8E87),
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFE2E8E4)
                      : const Color(0xFFDCE2DE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3B594C),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool get _canUpdateStatus => AuthManager.instance.hasAnyPermission([
    AppPermission.assignWorkOrders,
    AppPermission.completeWorkOrders,
  ]);

  Future<void> _showStatusSheet(RequestModel request) async {
    final status = await showModalBottomSheet<RequestStatus>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                'Update ${request.code}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final s in RequestStatus.values)
              ListTile(
                leading: Icon(
                  s == request.status
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(
                  RequestModel(
                    id: '',
                    code: '',
                    title: '',
                    location: '',
                    timeAgo: '',
                    status: s,
                    icon: Icons.circle,
                  ).statusLabel,
                ),
                onTap: () => Navigator.of(context).pop(s),
              ),
          ],
        ),
      ),
    );
    if (status == null || status == request.status) return;
    try {
      await _requestService.updateStatus(request.id, status);
      await _loadRequests();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update status: $e')));
    }
  }

  Widget _buildRequestCard(RequestModel request) {
    return GestureDetector(
      onTap: _canUpdateStatus ? () => _showStatusSheet(request) : null,
      child: Container(
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8ECE9), width: 1.0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon box
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                request.icon,
                size: 20,
                color: const Color(0xFF4A6157),
              ),
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2E26),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: Color(0xFF7D8E87),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          request.location,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF7D8E87),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    request.timeAgoText,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF99A8A1),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: request.statusBackgroundColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                request.statusLabel,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: request.statusTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
