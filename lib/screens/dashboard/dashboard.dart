import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth.dart';
import '../../routes/routes.dart';
import '../../services/api.dart';
import '../processes/processes.dart';
import '../processes/processdetail.dart';
import '../projects/projects.dart';
import '../tasks/tasks.dart';
import '../reports/reports.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({Key? key}) : super(key: key);

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int _index = 0;
  String? _profileImageUrl;
  bool _imageLoading = true;

  final List<Widget> _screens = [
    const DashboardHome(),
    const Processes(),
    const Projects(),
    const Tasks(),
    const Reports(),
    const SizedBox(), // Placeholder for Settings (handled separately)
  ];

  @override
  void initState() {
    super.initState();
    _loadProfileImage();
  }

  Future<void> _loadProfileImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('userId') ?? 0;
      
      if (userId == 0) {
        setState(() => _imageLoading = false);
        return;
      }

      final response = await Api.get('/User/$userId');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        String? imageUrl;
        if (data['profilePicturePath'] != null && 
            data['profilePicturePath'].toString().isNotEmpty) {
          final imagePath = data['profilePicturePath'].toString();
          
          if (imagePath.startsWith('http')) {
            imageUrl = imagePath;
          } else {
            final apiUrl = dotenv.env['VITE_API_BASE_URL'] ?? 'http://10.220.218.173:5282';
            final cleanPath = imagePath.replaceFirst('image/', '');
            imageUrl = '$apiUrl/image/$cleanPath';
          }
        }
        
        setState(() {
          _profileImageUrl = imageUrl;
          _imageLoading = false;
        });
      } else {
        setState(() => _imageLoading = false);
      }
    } catch (e) {
      print('Error loading profile image: $e');
      setState(() => _imageLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ERP Tracker'),
        elevation: 0,
        actions: [
          Consumer<Auth>(
            builder: (context, auth, _) {
              return PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'profile') {
                    Navigator.of(context).pushNamed(Routes.profile);
                  } else if (value == 'logout') {
                    auth.logout();
                    Navigator.of(context).pushReplacementNamed(Routes.login);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                    value: 'profile',
                    child: Row(
                      children: [
                        Icon(Icons.person, size: 20),
                        SizedBox(width: 12),
                        Text('Profile'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, size: 20, color: Colors.red),
                        SizedBox(width: 12),
                        Text('Logout', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _imageLoading
                      ? CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          child: Icon(
                            Icons.person,
                            color: Colors.blue.shade700,
                          ),
                        )
                      : CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          backgroundImage: _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                              ? NetworkImage(_profileImageUrl!)
                              : null,
                          child: _profileImageUrl == null || _profileImageUrl!.isEmpty
                              ? Icon(
                                  Icons.person,
                                  color: Colors.blue.shade700,
                                )
                              : null,
                        ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _index == 5 
          ? const SizedBox() // Settings will be navigated to separately
          : _screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index == 5 ? 0 : _index, // Don't highlight settings in nav
        onTap: (i) {
          if (i == 5) {
            // Navigate to settings
            Navigator.pushNamed(context, Routes.settings);
          } else {
            setState(() => _index = i);
          }
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_suggest), label: 'Process'),
          BottomNavigationBarItem(icon: Icon(Icons.folder), label: 'Project'),
          BottomNavigationBarItem(icon: Icon(Icons.task), label: 'Task'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Report'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

class DashboardHome extends StatefulWidget {
  const DashboardHome({Key? key}) : super(key: key);

  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  List<dynamic> projects = [];
  bool isLoading = true;
  int page = 1;
  int pageSize = 5;
  bool hasMore = true;
  dynamic selectedProject;
  List<dynamic> stats = [];
  bool isGridView = true; // Toggle between grid and list view
  bool isSearching = false;
  String searchQuery = '';
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchProjects(1);
    _fetchStats();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchStats() async {
    try {
      final auth = context.read<Auth>();
      final userId = auth.userId;

      final response = await Api.get(
        '/Transactions/all-project-completion-percentages?userId=$userId&page=1&pageSize=1',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          stats = data is List ? data : data['data'] ?? [];
        });
      }
    } catch (e) {
      print('Error fetching stats: $e');
    }
  }

  Future<void> _fetchProjects(int pageNum) async {
    try {
      setState(() => isLoading = true);

      final auth = context.read<Auth>();
      final userId = auth.userId;

      print('Fetching projects for userId: $userId, page: $pageNum, pageSize: $pageSize');

      final response = await Api.get(
        '/Transactions/all-project-completion-percentages?userId=$userId&page=$pageNum&pageSize=$pageSize',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('API Response: $data');
        
        final List<dynamic> projectList = data is List ? data : data['data'] ?? [];

        setState(() {
          if (pageNum == 1) {
            projects = projectList;
            if (projectList.isNotEmpty) {
              selectedProject = projectList[0];
            }
          } else {
            projects.addAll(projectList);
          }
          page = pageNum;
          hasMore = projectList.length == pageSize;
          isLoading = false;
        });
      } else {
        print('Error: HTTP ${response.statusCode}');
        setState(() => isLoading = false);
      }
    } catch (e) {
      print('Error fetching projects: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Auth>().user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section
          Text(
            'Welcome, $user!',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Here\'s your project overview',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),

          // Stats Cards
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _StatCard(
                title: 'Total',
                value: '${projects.length}',
                icon: Icons.folder,
              ),
              _StatCard(
                title: 'Active',
                value: '${projects.where((p) => _getCompletion(p) < 100).length}',
                icon: Icons.settings_suggest,
              ),
              _StatCard(
                title: 'Done',
                value: '${projects.where((p) => _getCompletion(p) >= 100).length}',
                icon: Icons.check_circle,
              ),
              _StatCard(
                title: 'Avg',
                value: projects.isEmpty
                    ? '0%'
                    : '${(projects.fold<double>(0, (sum, p) => sum + _getCompletion(p)) / projects.length).toInt()}%',
                icon: Icons.trending_up,
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Projects Section
          if (!isSearching)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Projects',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        isGridView ? Icons.grid_view : Icons.list,
                        color: isGridView ? Colors.blue : Colors.grey,
                      ),
                      onPressed: () => setState(() => isGridView = !isGridView),
                    ),
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () => setState(() => isSearching = true),
                    ),
                    if (hasMore)
                      IconButton(
                        onPressed: () => _fetchProjects(page + 1),
                        icon: const Icon(Icons.expand_more),
                      ),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'Search projects...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (value) => setState(() => searchQuery = value),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() {
                      isSearching = false;
                      searchQuery = '';
                      searchController.clear();
                    });
                  },
                ),
              ],
            ),
          const SizedBox(height: 12),

          if (isLoading)
            const Center(child: CircularProgressIndicator())
          else if (projects.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.folder_open, size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      'No projects found',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          else if (_getFilteredProjects().isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      'No projects match your search',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          else if (isGridView)
            _buildGridView()
          else
            _buildListView(),


        ],
      ),
    );
  }

  Color _getProgressColor(double progress) {
    if (progress >= 100) return Colors.green;
    if (progress >= 75) return Colors.lightGreen;
    if (progress >= 50) return Colors.orange;
    return Colors.red;
  }

  double _getCompletion(dynamic project) {
    final value = project['completionPercentage'] ?? 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return 0.0;
  }

  List<dynamic> _getFilteredProjects() {
    if (searchQuery.isEmpty) return projects;
    return projects
        .where((p) => (p['projectName'] ?? '')
            .toString()
            .toLowerCase()
            .contains(searchQuery.toLowerCase()))
        .toList();
  }

  Widget _buildGridView() {
    final filteredProjects = _getFilteredProjects();
    final screenWidth = MediaQuery.of(context).size.width;
    
    // Responsive grid columns based on screen width
    int crossAxisCount = 2;
    double childAspectRatio = 1.2;
    
    if (screenWidth > 1200) {
      crossAxisCount = 4;
      childAspectRatio = 1.3;
    } else if (screenWidth > 900) {
      crossAxisCount = 3;
      childAspectRatio = 1.25;
    } else if (screenWidth > 600) {
      crossAxisCount = 2;
      childAspectRatio = 1.2;
    } else {
      crossAxisCount = 1;
      childAspectRatio = 1.5;
    }
    
    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: childAspectRatio,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemCount: filteredProjects.length,
          itemBuilder: (context, index) {
            final project = filteredProjects[index];
            return _ProjectCard(
              project: project,
              isSelected: selectedProject?['projectId'] == project['projectId'],
              onTap: () {
                setState(() => selectedProject = project);
                _navigateToProcessDetail(project);
              },
            );
          },
        ),
        if (hasMore && searchQuery.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: IconButton(
              onPressed: () => _fetchProjects(page + 1),
              icon: const Icon(Icons.expand_more),
            ),
          ),
      ],
    );
  }

  void _navigateToProcessDetail(dynamic project) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProcessDetail(
          projectId: project['projectId'] as int,
          projectName: project['projectName'] ?? 'Unknown',
        ),
      ),
    );
  }

  Widget _buildListView() {
    final filteredProjects = _getFilteredProjects();
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    
    return Column(
      children: [
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredProjects.length,
          itemBuilder: (context, index) {
            final project = filteredProjects[index];
            final completion = _getCompletion(project);
            final projectName = project['projectName'] ?? 'Unknown';
            final isSelected = selectedProject?['projectId'] == project['projectId'];
            final statusColor = _getStatusColor(completion);
            final statusBgColor = _getStatusBackgroundColor(completion);
            
            final padding = isMobile ? 8.0 : 10.0;
            final iconSize = isMobile ? 16.0 : 18.0;
            final titleFontSize = isMobile ? 12.0 : 13.0;

            return GestureDetector(
              onTap: () {
                setState(() => selectedProject = project);
                _navigateToProcessDetail(project);
              },
              child: Container(
                margin: EdgeInsets.only(bottom: isMobile ? 8 : 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? Colors.blue.withOpacity(0.2)
                          : Colors.black.withOpacity(0.06),
                      blurRadius: isSelected ? 10 : 6,
                      offset: Offset(0, isSelected ? 3 : 1),
                    ),
                  ],
                ),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected
                          ? Colors.blue.shade300
                          : Colors.grey.shade200,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white,
                          isSelected ? Colors.blue.shade50 : Colors.grey.shade50,
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(padding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(isMobile ? 5 : 6),
                                      decoration: BoxDecoration(
                                        color: statusBgColor,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.folder_outlined,
                                        size: iconSize,
                                        color: statusColor,
                                      ),
                                    ),
                                    SizedBox(width: isMobile ? 6 : 8),
                                    Expanded(
                                      child: Text(
                                        projectName,
                                        style: TextStyle(
                                          fontSize: titleFontSize,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: isMobile ? 3 : 4),
                              // Status Badge
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 6 : 8,
                                  vertical: isMobile ? 3 : 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusBgColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: statusColor.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    SizedBox(width: isMobile ? 3 : 4),
                                    Text(
                                      completion >= 100 ? 'Done' : 'Active',
                                      style: TextStyle(
                                        fontSize: isMobile ? 8 : 9,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isMobile ? 6 : 8),

                          // Progress Section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progress',
                                style: TextStyle(
                                  fontSize: isMobile ? 9 : 10,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade600,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              Text(
                                '${completion.toInt()}%',
                                style: TextStyle(
                                  fontSize: isMobile ? 11 : 12,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isMobile ? 5 : 6),

                          // Modern Progress Bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Stack(
                              children: [
                                Container(
                                  height: isMobile ? 6 : 8,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: completion / 100,
                                  child: Container(
                                    height: isMobile ? 6 : 8,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          statusColor,
                                          statusColor.withOpacity(0.7),
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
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
            );
          },
        ),
        if (hasMore && searchQuery.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: IconButton(
              onPressed: () => _fetchProjects(page + 1),
              icon: const Icon(Icons.expand_more),
            ),
          ),
      ],
    );
  }

  Color _getStatusColor(double progress) {
    if (progress >= 100) return Colors.green;
    if (progress >= 75) return Colors.lightGreen;
    if (progress >= 50) return Colors.orange;
    return Colors.red;
  }

  Color _getStatusBackgroundColor(double progress) {
    if (progress >= 100) return Colors.green.shade50;
    if (progress >= 75) return Colors.lightGreen.shade50;
    if (progress >= 50) return Colors.orange.shade50;
    return Colors.red.shade50;
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, size: 28, color: Colors.grey.shade600),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatefulWidget {
  final dynamic project;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProjectCard({
    required this.project,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<_ProjectCard> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  double _getCompletion() {
    final value = widget.project['completionPercentage'] ?? 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return 0.0;
  }

  Color _getStatusColor(double progress) {
    if (progress >= 100) return Colors.green;
    if (progress >= 75) return Colors.lightGreen;
    if (progress >= 50) return Colors.orange;
    return Colors.red;
  }

  Color _getStatusBackgroundColor(double progress) {
    if (progress >= 100) return Colors.green.shade50;
    if (progress >= 75) return Colors.lightGreen.shade50;
    if (progress >= 50) return Colors.orange.shade50;
    return Colors.red.shade50;
  }

  @override
  Widget build(BuildContext context) {
    final completion = _getCompletion();
    final projectName = widget.project['projectName'] ?? 'Unknown';
    final statusColor = _getStatusColor(completion);
    final statusBgColor = _getStatusBackgroundColor(completion);
    
    // Responsive sizing - compact
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;
    
    final padding = isMobile ? 8.0 : isTablet ? 10.0 : 12.0;
    final iconSize = isMobile ? 16.0 : isTablet ? 18.0 : 18.0;
    final titleFontSize = isMobile ? 12.0 : isTablet ? 13.0 : 14.0;
    final labelFontSize = isMobile ? 8.0 : isTablet ? 9.0 : 9.0;
    final valueFontSize = isMobile ? 9.0 : isTablet ? 10.0 : 10.0;

    return MouseRegion(
      onEnter: (_) => _animationController.forward(),
      onExit: (_) => _animationController.reverse(),
      child: GestureDetector(
        onTap: widget.onTap,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: widget.isSelected
                      ? Colors.blue.withOpacity(0.3)
                      : Colors.black.withOpacity(0.08),
                  blurRadius: widget.isSelected ? 12 : 8,
                  offset: Offset(0, widget.isSelected ? 4 : 2),
                ),
              ],
            ),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: widget.isSelected
                      ? Colors.blue.shade300
                      : Colors.grey.shade200,
                  width: widget.isSelected ? 2 : 1,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white,
                      widget.isSelected
                          ? Colors.blue.shade50
                          : Colors.grey.shade50,
                    ],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header with Icon and Status Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(isMobile ? 5 : 6),
                                  decoration: BoxDecoration(
                                    color: statusBgColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.folder_outlined,
                                    size: iconSize,
                                    color: statusColor,
                                  ),
                                ),
                                SizedBox(width: isMobile ? 6 : 8),
                                Expanded(
                                  child: Text(
                                    projectName,
                                    style: TextStyle(
                                      fontSize: titleFontSize,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: isMobile ? 3 : 4),
                          // Status Badge
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 6 : 8,
                              vertical: isMobile ? 3 : 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: statusColor.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: isMobile ? 3 : 4),
                                Text(
                                  completion >= 100 ? 'Done' : 'Active',
                                  style: TextStyle(
                                    fontSize: labelFontSize,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isMobile ? 6 : 8),

                      // Progress Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progress',
                            style: TextStyle(
                              fontSize: labelFontSize - 1,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600,
                              letterSpacing: 0.1,
                            ),
                          ),
                          Text(
                            '${completion.toInt()}%',
                            style: TextStyle(
                              fontSize: valueFontSize + 1,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isMobile ? 5 : 6),

                      // Modern Progress Bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Stack(
                          children: [
                            // Background
                            Container(
                              height: isMobile ? 6 : 8,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            // Progress Fill with Gradient
                            FractionallySizedBox(
                              widthFactor: completion / 100,
                              child: Container(
                                height: isMobile ? 6 : 8,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      statusColor,
                                      statusColor.withOpacity(0.7),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: isMobile ? 6 : 8),

                      // Footer Stats
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: _buildStatItem(
                              icon: Icons.check_circle_outline,
                              label: 'Status',
                              value: completion >= 100 ? 'Completed' : 'In Progress',
                              color: statusColor,
                              isMobile: isMobile,
                              fontSize: valueFontSize,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 16,
                            color: Colors.grey.shade200,
                          ),
                          Expanded(
                            child: _buildStatItem(
                              icon: Icons.trending_up,
                              label: 'Completion',
                              value: '${completion.toInt()}%',
                              color: statusColor,
                              isMobile: isMobile,
                              fontSize: valueFontSize,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool isMobile,
    required double fontSize,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: isMobile ? 10 : 12, color: color),
            SizedBox(width: isMobile ? 2 : 3),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: isMobile ? 7 : 8,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        SizedBox(height: isMobile ? 2 : 3),
        Text(
          value,
          style: TextStyle(
            fontSize: fontSize - 1,
            fontWeight: FontWeight.w700,
            color: color,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
