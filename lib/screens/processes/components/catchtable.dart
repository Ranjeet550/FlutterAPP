import 'package:flutter/material.dart';
import 'dart:convert';
import '../../../services/api.dart';
import 'filtercontrols.dart';
import 'selectteamandusers.dart';

class CatchTable extends StatefulWidget {
  final List<dynamic> paginatedData;
  final List<dynamic> filteredCatchData;
  final int currentPage;
  final int pageSize;
  final bool hideCompleted;
  final bool showOnlyAlerts;
  final bool previousCompleted;
  final bool catchesWithAlerts;
  final bool catchesWithRemarks;
  final bool showCatchData;
  final bool showCompletionPercentage;
  final String searchText;
  final String? selectedLot;
  final bool isMobile;
  final int projectId;
  final int processId;
  final Function(String) onSearchChanged;
  final Function(bool) onHideCompletedChanged;
  final Function(bool) onShowOnlyAlertsChanged;
  final Function(bool) onPreviousCompletedChanged;
  final Function(bool) onCatchesWithAlertsChanged;
  final Function(bool) onCatchesWithRemarksChanged;
  final Function(bool) onShowCatchDataChanged;
  final Function(bool) onShowCompletionPercentageChanged;
  final Function(int) onPageSizeChanged;
  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final VoidCallback onRefreshData;

  const CatchTable({
    Key? key,
    required this.paginatedData,
    required this.filteredCatchData,
    required this.currentPage,
    required this.pageSize,
    required this.hideCompleted,
    required this.showOnlyAlerts,
    required this.previousCompleted,
    required this.catchesWithAlerts,
    required this.catchesWithRemarks,
    required this.showCatchData,
    required this.showCompletionPercentage,
    required this.searchText,
    required this.selectedLot,
    required this.isMobile,
    required this.projectId,
    required this.processId,
    required this.onSearchChanged,
    required this.onHideCompletedChanged,
    required this.onShowOnlyAlertsChanged,
    required this.onPreviousCompletedChanged,
    required this.onCatchesWithAlertsChanged,
    required this.onCatchesWithRemarksChanged,
    required this.onShowCatchDataChanged,
    required this.onShowCompletionPercentageChanged,
    required this.onPageSizeChanged,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onRefreshData,
  }) : super(key: key);

  @override
  State<CatchTable> createState() => _CatchTableState();
}

class _CatchTableState extends State<CatchTable> {
  late Map<String, bool> visibleColumns;
  Set<int> selectedRowIndices = {};
  bool showTeamSelectionScreen = false;
  String? sortColumnName;
  bool sortAscending = true;

  @override
  void initState() {
    super.initState();
    _initializeColumns();
  }

  void _initializeColumns() {
    // All available columns for toggling - mapped to API field names
    visibleColumns = {
      'srNo': true,
      'catchNo': true,
      'quantity': true,
      'status': true,
      'interimQuantity': false,
      'remarks': false,
      'teamId': false,
      'paperTitle': false,
      'pages': false,
      'envelopes': false,
      'courseId': false,
      'machineId': false,
      'zoneId': false,
      'subjectId': false,
      'examDate': false,
      'examTime': false,
    };
  }

  Map<String, String> _getColumnLabels() {
    return {
      'srNo': 'Sr. No.',
      'catchNo': 'Catch Number',
      'quantity': 'Quantity',
      'status': 'Status',
      'interimQuantity': 'Interim Quantity',
      'remarks': 'Remarks',
      'teamId': 'Team',
      'paperTitle': 'Paper Title',
      'pages': 'Pages',
      'envelopes': 'Envelopes',
      'courseId': 'Course',
      'machineId': 'Machine',
      'zoneId': 'Zone',
      'subjectId': 'Subject',
      'examDate': 'Exam Date',
      'examTime': 'Exam Time',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main Table Content
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter Controls with Column Toggle
              FilterControls(
                searchText: widget.searchText,
                hideCompleted: widget.hideCompleted,
                showOnlyAlerts: widget.showOnlyAlerts,
                previousCompleted: widget.previousCompleted,
                catchesWithAlerts: widget.catchesWithAlerts,
                catchesWithRemarks: widget.catchesWithRemarks,
                showCatchData: widget.showCatchData,
                showCompletionPercentage: widget.showCompletionPercentage,
                pageSize: widget.pageSize,
                filteredDataCount: widget.filteredCatchData.length,
                isMobile: widget.isMobile,
                onSearchChanged: widget.onSearchChanged,
                onHideCompletedChanged: widget.onHideCompletedChanged,
                onShowOnlyAlertsChanged: widget.onShowOnlyAlertsChanged,
                onPreviousCompletedChanged: widget.onPreviousCompletedChanged,
                onCatchesWithAlertsChanged: widget.onCatchesWithAlertsChanged,
                onCatchesWithRemarksChanged: widget.onCatchesWithRemarksChanged,
                onShowCatchDataChanged: widget.onShowCatchDataChanged,
                onShowCompletionPercentageChanged: widget.onShowCompletionPercentageChanged,
                onPageSizeChanged: widget.onPageSizeChanged,
                visibleColumns: visibleColumns,
                onColumnsChanged: (newColumns) {
                  setState(() {
                    visibleColumns = newColumns;
                  });
                },
              ),
              SizedBox(height: widget.isMobile ? 16 : 20),
              // Table or Empty Message
              if (widget.filteredCatchData.isNotEmpty)
                _buildTable()
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox,
                          size: widget.isMobile ? 48 : 64,
                          color: Colors.grey.shade300,
                        ),
                        SizedBox(height: widget.isMobile ? 12 : 16),
                        Text(
                          'No data matches your filters',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: widget.isMobile ? 12 : 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              SizedBox(height: widget.isMobile ? 16 : 20),
              // Pagination Controls (Inline)
              if (widget.filteredCatchData.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    border: Border(top: BorderSide(color: Colors.grey.shade300)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _buildPaginationControls(),
                ),
              SizedBox(height: widget.isMobile ? 16 : 20),
            ],
          ),
        ),

        // Overlay Screen for Team Selection
        if (showTeamSelectionScreen)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: SelectTeamAndUsers(
                selectedCatches: widget.paginatedData
                    .asMap()
                    .entries
                    .where((entry) => selectedRowIndices.contains(entry.key))
                    .map((entry) => entry.value)
                    .toList(),
                projectId: widget.projectId,
                processId: widget.processId,
                onClose: () {
                  setState(() => showTeamSelectionScreen = false);
                },
                onSaveChanges: (success) {
                  if (success) {
                    setState(() {
                      selectedRowIndices.clear();
                      showTeamSelectionScreen = false;
                    });
                    // Refresh table data after successful assignment
                    widget.onRefreshData();
                  }
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTable() {
    final sortedData = _getSortedData(widget.paginatedData);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selection Info Bar
        if (selectedRowIndices.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.blue.shade700, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${selectedRowIndices.length} item(s) selected',
                      style: TextStyle(
                        fontSize: widget.isMobile ? 12 : 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => showTeamSelectionScreen = true);
                  },
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Assign Team & Users'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ],
            ),
          ),

        // Material Design DataTable
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: DataTable(
                  headingRowColor: MaterialStateProperty.all(Colors.blue.shade600),
                  headingRowHeight: 56,
                  dataRowHeight: 56,
                  columnSpacing: 12,
                  horizontalMargin: 12,
                  dividerThickness: 1,
                  showCheckboxColumn: true,
                  columns: _buildColumns(),
                  rows: sortedData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final isSelected = selectedRowIndices.contains(index);
                    final isEvenRow = index % 2 == 0;

                    return DataRow(
                      selected: isSelected,
                      color: MaterialStateProperty.resolveWith<Color?>((Set<MaterialState> states) {
                        if (states.contains(MaterialState.selected)) {
                          return Colors.blue.shade100;
                        }
                        return isEvenRow ? Colors.grey.shade50 : Colors.white;
                      }),
                      onSelectChanged: (value) {
                        setState(() {
                          if (value == true) {
                            selectedRowIndices.add(index);
                          } else {
                            selectedRowIndices.remove(index);
                          }
                        });
                      },
                      cells: _buildCellsWithStatus(item, index),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }



  String _getStatusText(int status) {
    switch (status) {
      case 0:
        return 'Pending';
      case 1:
        return 'Started';
      case 2:
        return 'Completed';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(int status) {
    switch (status) {
      case 0:
        return Colors.orange;
      case 1:
        return Colors.blue;
      case 2:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Future<void> _handleStatusChange(dynamic item, int currentStatus) async {
    try {
      // Prevent cycling back to pending from completed status
      if (currentStatus == 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Completed status is locked and cannot be changed'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final newStatus = (currentStatus + 1) % 3; // Cycle through 0, 1, 2
      
      print('=== STATUS CHANGE DEBUG ===');
      print('All item fields:');
      if (item is Map) {
        item.forEach((key, value) {
          print('  $key: $value');
        });
      }
      print('Current status: $currentStatus, New status: $newStatus');
      
      // Validation checks
      if (newStatus == 2) { // Trying to mark as completed
        // Check if previous process exists and is not completed
        if (item['previousProcessData'] != null) {
          final prevData = item['previousProcessData'];
          final isThresholdMet = prevData['thresholdQty'] != null &&
              prevData['thresholdQty'] > 0 &&
              prevData['interimQuantity'] >= prevData['thresholdQty'];
          
          if (prevData['status'] != 2 && !isThresholdMet) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Previous process must be completed first'),
              ),
            );
            return;
          }
        }

        // Check if independent process exists and is not completed
        if (item['independentProcessData'] != null) {
          final indepData = item['independentProcessData'];
          if (indepData['status'] != 2) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${indepData['processName']} must be completed first'),
              ),
            );
            return;
          }
        }

        // Check interim quantity
        if (item['interimQuantity'] != null && item['interimQuantity'] != 0) {
          if (item['interimQuantity'] != item['quantity']) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Interim Quantity must equal Quantity'),
              ),
            );
            return;
          }
        }
      }

      // Fetch existing transaction data
      dynamic existingTransactionData;
      if (item['transactionId'] != null) {
        try {
          final response = await Api.get('/Transactions/${item['transactionId']}');
          if (response.statusCode == 200) {
            existingTransactionData = jsonDecode(response.body);
          }
        } catch (e) {
          print('Error fetching transaction: $e');
        }
      }

      // Get quantitysheetId - the API returns 'id' field for quantity sheet
      final quantitysheetId = item['id'] ?? item['srNo'] ?? item['quantitysheetId'] ?? 0;
      print('quantitysheetId resolved to: $quantitysheetId');

      // Prepare post data
      final postData = {
        'transactionId': item['transactionId'] ?? 0,
        'interimQuantity': existingTransactionData?['interimQuantity'] ?? item['interimQuantity'] ?? 0,
        'remarks': existingTransactionData?['remarks'] ?? item['remarks'] ?? '',
        'projectId': widget.projectId,
        'quantitysheetId': quantitysheetId,
        'processId': widget.processId,
        'zoneId': existingTransactionData?['zoneId'] ?? item['zoneId'] ?? 0,
        'machineId': existingTransactionData?['machineId'] ?? item['machineId'] ?? 0,
        'status': newStatus,
        'alarmId': existingTransactionData?['alarmId'] ?? item['alerts'] ?? '',
        'teamId': existingTransactionData?['teamId'] ?? item['teamId'] ?? [],
        'lotNo': item['lotNo'] ?? '',
        'voiceRecording': existingTransactionData?['voiceRecording'] ?? '',
      };

      print('Posting status change: $postData');
      final response = await Api.post('/Transactions', postData);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Update local state immediately for UI feedback
        item['status'] = newStatus;
        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to ${_getStatusText(newStatus)} for catch ${item['catchNo']}'),
          ),
        );
      } else {
        print('Response body: ${response.body}');
        throw Exception('Failed to update status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating status: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating status: $e')),
      );
    }
  }

  Map<String, double> _getColumnWidths() {
    return {
      'srNo': 80,
      'catchNo': 120,
      'quantity': 100,
      'status': 100,
      'remarks': 150,
      'interimQuantity': 130,
      'teamId': 100,
      'paperTitle': 150,
      'pages': 80,
      'envelopes': 100,
      'courseId': 100,
      'machineId': 120,
      'zoneId': 100,
      'subjectId': 120,
      'examDate': 120,
      'examTime': 100,
    };
  }

  Widget _buildPaginationControls() {
    final totalPages = (widget.filteredCatchData.length / widget.pageSize).ceil();
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Page ${widget.currentPage} of $totalPages',
          style: TextStyle(
            fontSize: widget.isMobile ? 11 : 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        Row(
          children: [
            IconButton(
              onPressed: widget.currentPage > 1 ? widget.onPreviousPage : null,
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Previous Page',
              style: IconButton.styleFrom(
                backgroundColor: widget.currentPage > 1 ? Colors.blue.shade600 : Colors.grey.shade300,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.grey.shade500,
              ),
            ),
            SizedBox(width: widget.isMobile ? 8 : 12),
            IconButton(
              onPressed: widget.currentPage < totalPages ? widget.onNextPage : null,
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Next Page',
              style: IconButton.styleFrom(
                backgroundColor: widget.currentPage < totalPages ? Colors.blue.shade600 : Colors.grey.shade300,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<DataColumn> _buildColumns() {
    final columns = <DataColumn>[];
    
    for (var entry in visibleColumns.entries) {
      if (entry.value) {
        final columnName = entry.key;
        final isSorted = sortColumnName == columnName;
        
        columns.add(DataColumn(
          label: Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  if (sortColumnName == columnName) {
                    sortAscending = !sortAscending;
                  } else {
                    sortColumnName = columnName;
                    sortAscending = true;
                  }
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: Text(
                      _formatColumnName(columnName),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  if (isSorted)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: Colors.white70,
                      ),
                    ),
                ],
              ),
            ),
          ),
          onSort: (columnIndex, ascending) {
            setState(() {
              sortColumnName = columnName;
              sortAscending = ascending;
            });
          },
        ));
      }
    }
    
    return columns;
  }

  String _formatColumnName(String key) {
    // Use the label mapping for user-friendly names
    final labels = _getColumnLabels();
    return labels[key] ?? key;
  }

  List<DataCell> _buildCellsWithStatus(dynamic item, int rowIndex) {
    final cells = <DataCell>[];
    
    for (var entry in visibleColumns.entries) {
      if (entry.value) {
        final columnName = entry.key;
        
        // Auto-generate Sr. No.
        if (columnName == 'srNo') {
          cells.add(DataCell(
            Text(
              (rowIndex + 1).toString(),
              style: TextStyle(
                fontSize: widget.isMobile ? 11 : 12,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ));
          continue;
        }
        
        final value = item[columnName];
        
        if (columnName == 'status') {
          final status = value ?? 0;
          final statusText = _getStatusText(status);
          final statusColor = _getStatusColor(status);
          final isCompleted = status == 2;
          
          cells.add(DataCell(
            GestureDetector(
              onTap: isCompleted ? null : () => _handleStatusChange(item, status),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          status == 0
                              ? Icons.close
                              : status == 1
                                  ? Icons.schedule
                                  : Icons.check,
                          size: 10,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusText,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ));
        } else {
          final displayValue = _formatCellValue(value);
          cells.add(DataCell(
            Text(
              displayValue,
              style: TextStyle(
                fontSize: widget.isMobile ? 11 : 12,
                color: Colors.grey.shade700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ));
        }
      }
    }
    
    return cells;
  }

  String _formatCellValue(dynamic value) {
    if (value == null) return '-';
    if (value is String) {
      return value.length > 20 ? '${value.substring(0, 20)}...' : value;
    }
    if (value is List) {
      return value.isEmpty ? '-' : value.join(', ');
    }
    return value.toString();
  }

  List<dynamic> _getSortedData(List<dynamic> data) {
    if (sortColumnName == null) return data;
    
    final sorted = List.from(data);
    sorted.sort((a, b) {
      final aValue = a[sortColumnName];
      final bValue = b[sortColumnName];
      
      int comparison = 0;
      if (aValue == null && bValue == null) {
        comparison = 0;
      } else if (aValue == null) {
        comparison = 1;
      } else if (bValue == null) {
        comparison = -1;
      } else if (aValue is num && bValue is num) {
        comparison = aValue.compareTo(bValue);
      } else {
        comparison = aValue.toString().compareTo(bValue.toString());
      }
      
      return sortAscending ? comparison : -comparison;
    });
    
    return sorted;
  }
}
