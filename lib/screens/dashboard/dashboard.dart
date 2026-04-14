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
      body: _screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_suggest), label: 'Process'),
          BottomNavigationBarItem(icon: Icon(Icons.folder), label: 'Project'),
          BottomNavigationBarItem(icon: Icon(Icons.task), label: 'Task'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Report'),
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
    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.2,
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

            return GestureDetector(
              onTap: () {
                setState(() => selectedProject = project);
                _navigateToProcessDetail(project);
              },
              child: Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: selectedProject?['projectId'] == project['projectId'] ? 8 : 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: selectedProject?['projectId'] == project['projectId']
                        ? Colors.blue
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              projectName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getStatusColor(completion).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              completion >= 100 ? 'Done' : 'Active',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _getStatusColor(completion),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Progress', style: TextStyle(fontSize: 12)),
                          Text('${completion.toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: completion / 100,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade300,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getStatusColor(completion),
                          ),
                        ),
                      ),
                    ],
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

class _ProjectCard extends StatelessWidget {
  final dynamic project;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProjectCard({
    required this.project,
    required this.isSelected,
    required this.onTap,
  });

  double _getCompletion() {
    final value = project['completionPercentage'] ?? 0;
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

  @override
  Widget build(BuildContext context) {
    final completion = _getCompletion();
    final projectName = project['projectName'] ?? 'Unknown';

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: isSelected ? 8 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? Colors.blue : Colors.transparent,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      projectName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(completion).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      completion >= 100 ? 'Done' : 'Active',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(completion),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Progress', style: TextStyle(fontSize: 12)),
                  Text('${completion.toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: completion / 100,
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getStatusColor(completion),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
