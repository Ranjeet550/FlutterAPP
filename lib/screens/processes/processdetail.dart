import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../../providers/auth.dart';
import '../../services/api.dart';
import 'components/processselector.dart';
import 'components/processtrain.dart';
import 'components/catchtable.dart';

class ProcessDetail extends StatefulWidget {
  final int projectId;
  final String projectName;

  const ProcessDetail({
    Key? key,
    required this.projectId,
    required this.projectName,
  }) : super(key: key);

  @override
  State<ProcessDetail> createState() => _ProcessDetailState();
}

class _ProcessDetailState extends State<ProcessDetail> {
  List<dynamic> processes = [];
  List<String> lots = [];
  List<dynamic> catchData = [];
  List<dynamic> processTrainData = [];
  List<dynamic> allProjects = [];
  List<dynamic> filteredCatchData = [];
  
  int? selectedProcessId;
  String? selectedProcessName;
  String? selectedLot;
  
  bool isLoading = false;
  bool hideCompleted = false;
  bool showOnlyAlerts = false;
  bool previousCompleted = false;
  bool catchesWithAlerts = false;
  bool catchesWithRemarks = false;
  bool showCatchData = false;
  bool showCompletionPercentage = false;
  String searchText = '';
  int currentPage = 1;
  int pageSize = 10;

  @override
  void initState() {
    super.initState();
    _fetchProcesses();
    _fetchAllProjects();
  }

  Future<void> _fetchAllProjects() async {
    try {
      final auth = context.read<Auth>();
      final userId = auth.userId;

      final response = await Api.get(
        '/Transactions/all-project-completion-percentages?userId=$userId&page=1&pageSize=100',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final projectList = data is List ? data : [];

        setState(() {
          allProjects = projectList;
          print('All projects loaded: ${allProjects.length}');
        });
      }
    } catch (e) {
      print('Error fetching all projects: $e');
    }
  }

  Future<void> _fetchProcesses() async {
    try {
      setState(() => isLoading = true);

      print('Fetching processes for projectId: ${widget.projectId}');

      final response = await Api.get(
        '/ProjectProcess/GetProjectProcesses/${widget.projectId}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final processList = data is List ? data : data['data'] ?? [];

        setState(() {
          processes = processList;
          if (processList.isNotEmpty) {
            final firstProcess = processList[0];
            selectedProcessId = firstProcess['id'] is int 
              ? firstProcess['id'] 
              : int.tryParse(firstProcess['id'].toString());
            selectedProcessName = firstProcess['name'];
            _fetchLots();
          }
        });
      }
    } catch (e) {
      print('Error fetching processes: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchLots() async {
    try {
      setState(() => isLoading = true);

      print('Fetching lots for projectId: ${widget.projectId}');

      final response = await Api.get(
        '/QuantitySheet/Lots?ProjectId=${widget.projectId}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final lotsList = data is List ? data : [];

        setState(() {
          lots = List<String>.from(lotsList);
          print('Lots: $lots');
          
          if (lots.isNotEmpty && selectedLot == null) {
            selectedLot = lots[0];
            _fetchCatchData();
            _fetchProcessTrain();
          }
        });
      }
    } catch (e) {
      print('Error fetching lots: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchCatchData() async {
    if (selectedLot == null) return;

    try {
      setState(() => isLoading = true);

      print('Fetching catch data for projectId: ${widget.projectId}, lot: $selectedLot');

      final response = await Api.get(
        '/QuantitySheet/Catch?ProjectId=${widget.projectId}&lotNo=$selectedLot',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final dataList = data is List ? data : [];

        setState(() {
          catchData = dataList;
          _applyFilters();
          print('Catch data count: ${catchData.length}');
        });
      }
    } catch (e) {
      print('Error fetching catch data: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _applyFilters() {
    List<dynamic> filtered = List.from(catchData);

    // Filter by search text
    if (searchText.isNotEmpty) {
      filtered = filtered.where((item) {
        final catchNo = item['catchNo']?.toString().toLowerCase() ?? '';
        final paperTitle = item['paperTitle']?.toString().toLowerCase() ?? '';
        final quantity = item['quantity']?.toString().toLowerCase() ?? '';
        final search = searchText.toLowerCase();
        return catchNo.contains(search) || paperTitle.contains(search) || quantity.contains(search);
      }).toList();
    }

    // Filter by status (hide completed)
    // Only apply if hideCompleted is true
    if (hideCompleted) {
      filtered = filtered.where((item) {
        // Check if item has status field and if it's not completed (2)
        final status = item['status'];
        // If status is null or 0 or 1, keep it. Only hide if status is 2 (completed)
        if (status == null) return true;
        return status != 2;
      }).toList();
    }

    // Filter by alerts - only show items that have alerts
    if (showOnlyAlerts) {
      filtered = filtered.where((item) {
        // Check multiple possible field names for alerts
        final alarmId = item['alarmId'] ?? item['alerts'] ?? item['alarm'];
        final hasAlert = alarmId != null && 
                        alarmId.toString().isNotEmpty && 
                        alarmId.toString() != '0' &&
                        alarmId.toString() != 'null';
        print('Alert check - alarmId: $alarmId, hasAlert: $hasAlert');
        return hasAlert;
      }).toList();
    }

    print('Filtered data count: ${filtered.length}, showOnlyAlerts: $showOnlyAlerts');
    setState(() {
      filteredCatchData = filtered;
      currentPage = 1; // Reset to first page when filters change
    });
  }

  Future<void> _fetchProcessTrain() async {
    if (selectedLot == null) return;

    try {
      print('Fetching process train for projectId: ${widget.projectId}, lot: $selectedLot');

      final response = await Api.get(
        '/Transactions/Process-Train?projectId=${widget.projectId}&LotNo=$selectedLot',
      );

      print('Process train response status: ${response.statusCode}');
      print('Process train response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Decoded process train data: $data');
        setState(() {
          processTrainData = data is List ? data : [];
          print('Process train data count: ${processTrainData.length}');
        });
      }
    } catch (e) {
      print('Error fetching process train: $e');
    }
  }

  IconData _getProcessIcon(String processName) {
    final name = processName.toLowerCase();
    if (name.contains('ctp')) return Icons.print;
    if (name.contains('offset')) return Icons.format_paint;
    if (name.contains('digital')) return Icons.computer;
    if (name.contains('cutting')) return Icons.cut;
    if (name.contains('filling')) return Icons.inventory_2;
    if (name.contains('envelope')) return Icons.mail;
    if (name.contains('printing')) return Icons.print;
    return Icons.settings_suggest;
  }

  Color _getProcessTrainColor(dynamic process) {
    final wipCount = process['wipCount'] ?? 0;
    final wipTotalQuantity = process['wipTotalQuantity'] ?? 0;
    final remainingCatchNo = process['remainingCatchNo'] ?? 0;
    final remainingQuantity = process['remainingQuantity'] ?? 0;
    final completedCount = process['completedCount'] ?? 0;
    final completedTotalQuantity = process['completedTotalQuantity'] ?? 0;

    // Light red - no data
    if (wipCount == 0 && wipTotalQuantity == 0 && remainingCatchNo == 0 && 
        remainingQuantity == 0 && completedCount == 0 && completedTotalQuantity == 0) {
      return Colors.red.shade200;
    }
    // Light blue - WIP
    else if (wipCount != 0 && wipTotalQuantity != 0) {
      return Colors.blue.shade200;
    }
    // Light green - completed
    else if (remainingCatchNo == 0 && remainingQuantity == 0 && 
             wipCount == 0 && wipTotalQuantity == 0) {
      return Colors.green.shade200;
    }
    // Light red - pending only
    else if (wipCount == 0 && wipTotalQuantity == 0 && 
             (remainingCatchNo != 0 || remainingQuantity != 0)) {
      return Colors.red.shade200;
    }
    return Colors.grey.shade200;
  }

  List<dynamic> _getPaginatedData() {
    final startIndex = (currentPage - 1) * pageSize;
    final endIndex = startIndex + pageSize;
    return filteredCatchData.sublist(
      startIndex,
      endIndex > filteredCatchData.length ? filteredCatchData.length : endIndex,
    );
  }

  Color _getProcessColor(String processName) {
    final name = processName.toLowerCase();
    if (name.contains('ctp')) return Colors.purple.shade400;
    if (name.contains('offset')) return Colors.orange.shade400;
    if (name.contains('digital')) return Colors.blue.shade400;
    if (name.contains('cutting')) return Colors.red.shade400;
    if (name.contains('filling')) return Colors.green.shade400;
    if (name.contains('envelope')) return Colors.pink.shade400;
    if (name.contains('printing')) return Colors.indigo.shade400;
    return Colors.teal.shade400;
  }

  void _showProcessModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Process',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: processes.length,
                  itemBuilder: (context, index) {
                    final process = processes[index];
                    final processId = process['id'] is int 
                      ? process['id'] 
                      : int.tryParse(process['id'].toString()) ?? 0;
                    final isSelected = selectedProcessId == processId;
                    final processName = process['name'] ?? 'Unknown';
                    final processColor = _getProcessColor(processName);
                    
                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: processColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _getProcessIcon(processName),
                          color: processColor,
                          size: 24,
                        ),
                      ),
                      title: Text(
                        processName,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected 
                        ? Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: processColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 16,
                            ),
                          )
                        : null,
                      selected: isSelected,
                      onTap: () {
                        setState(() {
                          selectedProcessId = processId;
                          selectedProcessName = processName;
                        });
                        Navigator.pop(context);
                        _fetchLots();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getLotColor(int index) {
    final colors = [
      Colors.red.shade400,
      Colors.blue.shade400,
      Colors.green.shade400,
      Colors.orange.shade400,
      Colors.purple.shade400,
      Colors.pink.shade400,
      Colors.teal.shade400,
      Colors.indigo.shade400,
      Colors.amber.shade400,
      Colors.cyan.shade400,
    ];
    return colors[index % colors.length];
  }

  void _showProjectSwitcher() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Switch Project',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allProjects.length,
                  itemBuilder: (context, index) {
                    final project = allProjects[index];
                    final projectId = project['projectId'] as int;
                    final projectName = project['projectName'] ?? 'Unknown';
                    final isSelected = widget.projectId == projectId;
                    
                    return ListTile(
                      leading: Icon(
                        Icons.folder,
                        color: isSelected ? Colors.blue : Colors.grey,
                      ),
                      title: Text(projectName),
                      subtitle: Text('ID: $projectId'),
                      trailing: isSelected 
                        ? const Icon(Icons.check_circle, color: Colors.blue)
                        : null,
                      selected: isSelected,
                      onTap: () {
                        Navigator.pop(context);
                        if (!isSelected) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProcessDetail(
                                projectId: projectId,
                                projectName: projectName,
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final isTablet = MediaQuery.of(context).size.width >= 600 && MediaQuery.of(context).size.width < 1200;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.projectName),
            Text(
              'Project ID: ${widget.projectId}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'Switch Project',
            onPressed: _showProjectSwitcher,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Project Info
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Project: ${widget.projectName}',
                            style: TextStyle(
                              fontSize: isMobile ? 16 : 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Project ID: ${widget.projectId}',
                            style: TextStyle(
                              fontSize: isMobile ? 12 : 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 16 : 24),

                  // Processes and Lots Section
                  if (processes.isNotEmpty) ...[
                    Text(
                      'Current Process',
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isMobile ? 8 : 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: ProcessSelector(
                            selectedProcessName: selectedProcessName,
                            onTap: _showProcessModal,
                            isMobile: isMobile,
                          ),
                        ),
                        SizedBox(width: isMobile ? 8 : 12),
                        if (lots.isNotEmpty)
                          Expanded(
                            flex: 1,
                            child: Container(
                              height: isMobile ? 40 : 44,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.green, width: 2),
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.green.shade50,
                              ),
                              child: DropdownButton<String>(
                                value: selectedLot,
                                isExpanded: true,
                                underline: const SizedBox(),
                                focusColor: Colors.transparent,
                                icon: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Icon(
                                    Icons.arrow_drop_down,
                                    size: isMobile ? 20 : 24,
                                    color: Colors.green,
                                  ),
                                ),
                                items: lots.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final lot = entry.value;
                                  final lotColor = _getLotColor(index);
                                  return DropdownMenuItem<String>(
                                    value: lot,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: lotColor,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          'Lot $lot',
                                          style: TextStyle(
                                            fontSize: isMobile ? 13 : 14,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (lot) async {
                                  if (lot != null) {
                                    setState(() => selectedLot = lot);
                                    await _fetchCatchData();
                                    await _fetchProcessTrain();
                                  }
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: isMobile ? 12 : 24),
                  ],

                  // Process Train Section
                  if (selectedLot != null)
                    ProcessTrain(
                      processTrainData: processTrainData,
                      selectedLot: selectedLot,
                      isMobile: isMobile,
                      getProcessIcon: _getProcessIcon,
                      getProcessTrainColor: _getProcessTrainColor,
                    ),
                  SizedBox(height: isMobile ? 12 : 24),

                  // Catch Data Table
                  if (catchData.isNotEmpty) ...[
                    Text(
                      'Catch Details for Lot $selectedLot',
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isMobile ? 8 : 12),
                    CatchTable(
                      paginatedData: _getPaginatedData(),
                      filteredCatchData: filteredCatchData,
                      currentPage: currentPage,
                      pageSize: pageSize,
                      hideCompleted: hideCompleted,
                      showOnlyAlerts: showOnlyAlerts,
                      previousCompleted: previousCompleted,
                      catchesWithAlerts: catchesWithAlerts,
                      catchesWithRemarks: catchesWithRemarks,
                      showCatchData: showCatchData,
                      showCompletionPercentage: showCompletionPercentage,
                      searchText: searchText,
                      selectedLot: selectedLot,
                      isMobile: isMobile,
                      projectId: widget.projectId,
                      processId: selectedProcessId ?? 0,
                      onSearchChanged: (value) {
                        setState(() => searchText = value);
                        _applyFilters();
                      },
                      onHideCompletedChanged: (value) {
                        setState(() => hideCompleted = value);
                        _applyFilters();
                      },
                      onShowOnlyAlertsChanged: (value) {
                        setState(() => showOnlyAlerts = value);
                        _applyFilters();
                      },
                      onPreviousCompletedChanged: (value) {
                        setState(() => previousCompleted = value);
                        _applyFilters();
                      },
                      onCatchesWithAlertsChanged: (value) {
                        setState(() => catchesWithAlerts = value);
                        _applyFilters();
                      },
                      onCatchesWithRemarksChanged: (value) {
                        setState(() => catchesWithRemarks = value);
                        _applyFilters();
                      },
                      onShowCatchDataChanged: (value) {
                        setState(() => showCatchData = value);
                        _applyFilters();
                      },
                      onShowCompletionPercentageChanged: (value) {
                        setState(() => showCompletionPercentage = value);
                        _applyFilters();
                      },
                      onPageSizeChanged: (value) {
                        setState(() {
                          pageSize = value;
                          currentPage = 1;
                        });
                      },
                      onPreviousPage: () => setState(() => currentPage--),
                      onNextPage: () => setState(() => currentPage++),
                      onRefreshData: _fetchCatchData,
                    ),
                    SizedBox(height: isMobile ? 12 : 24),
                  ] else if (selectedLot != null)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(
                              Icons.inbox,
                              size: isMobile ? 48 : 64,
                              color: Colors.grey.shade300,
                            ),
                            SizedBox(height: isMobile ? 12 : 16),
                            Text(
                              'No catch data available',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: isMobile ? 12 : 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
