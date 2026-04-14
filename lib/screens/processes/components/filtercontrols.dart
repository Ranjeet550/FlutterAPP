import 'package:flutter/material.dart';
import 'columntogglemodal.dart';

class FilterControls extends StatefulWidget {
  final String searchText;
  final bool hideCompleted;
  final bool showOnlyAlerts;
  final bool previousCompleted;
  final bool catchesWithAlerts;
  final bool catchesWithRemarks;
  final bool showCatchData;
  final bool showCompletionPercentage;
  final int pageSize;
  final int filteredDataCount;
  final bool isMobile;
  final Function(String) onSearchChanged;
  final Function(bool) onHideCompletedChanged;
  final Function(bool) onShowOnlyAlertsChanged;
  final Function(bool) onPreviousCompletedChanged;
  final Function(bool) onCatchesWithAlertsChanged;
  final Function(bool) onCatchesWithRemarksChanged;
  final Function(bool) onShowCatchDataChanged;
  final Function(bool) onShowCompletionPercentageChanged;
  final Function(int) onPageSizeChanged;
  final Map<String, bool>? visibleColumns;
  final Function(Map<String, bool>)? onColumnsChanged;

  const FilterControls({
    Key? key,
    required this.searchText,
    required this.hideCompleted,
    required this.showOnlyAlerts,
    required this.previousCompleted,
    required this.catchesWithAlerts,
    required this.catchesWithRemarks,
    required this.showCatchData,
    required this.showCompletionPercentage,
    required this.pageSize,
    required this.filteredDataCount,
    required this.isMobile,
    required this.onSearchChanged,
    required this.onHideCompletedChanged,
    required this.onShowOnlyAlertsChanged,
    required this.onPreviousCompletedChanged,
    required this.onCatchesWithAlertsChanged,
    required this.onCatchesWithRemarksChanged,
    required this.onShowCatchDataChanged,
    required this.onShowCompletionPercentageChanged,
    required this.onPageSizeChanged,
    this.visibleColumns,
    this.onColumnsChanged,
  }) : super(key: key);

  @override
  State<FilterControls> createState() => _FilterControlsState();
}

class _FilterControlsState extends State<FilterControls> {
  late TextEditingController _searchController;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchText);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildFilterToggle(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: widget.isMobile ? 12 : 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: widget.isMobile ? 10 : 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.blue.shade700,
        ),
      ],
    );
  }

  void _showColumnToggle() {
    if (widget.visibleColumns != null && widget.onColumnsChanged != null) {
      showDialog(
        context: context,
        builder: (context) => ColumnToggleModal(
          visibleColumns: widget.visibleColumns!,
          onColumnsChanged: widget.onColumnsChanged!,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Row: Search and Action Buttons
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: widget.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search catch number, paper title...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            widget.onSearchChanged('');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            SizedBox(width: widget.isMobile ? 8 : 12),
            // Filter Toggle Button
            Tooltip(
              message: 'Toggle Filters',
              child: IconButton(
                icon: Icon(
                  _showFilters ? Icons.filter_alt : Icons.filter_alt_off,
                  color: _showFilters ? Colors.blue : Colors.grey,
                ),
                onPressed: () {
                  setState(() => _showFilters = !_showFilters);
                },
              ),
            ),
            // Column Toggle Button
            if (widget.visibleColumns != null)
              Tooltip(
                message: 'Toggle Columns',
                child: IconButton(
                  icon: const Icon(Icons.view_column),
                  onPressed: _showColumnToggle,
                ),
              ),
          ],
        ),
        // Expandable Filters Section
        if (_showFilters) ...[
          SizedBox(height: widget.isMobile ? 12 : 16),
          Container(
            padding: EdgeInsets.all(widget.isMobile ? 12 : 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hide Completed Toggle
                _buildFilterToggle(
                  'Hide Completed',
                  'Hide completed items from the table',
                  widget.hideCompleted,
                  widget.onHideCompletedChanged,
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                // Previous Completed Toggle
                _buildFilterToggle(
                  'Previous Completed',
                  'Show previously completed items',
                  widget.previousCompleted,
                  widget.onPreviousCompletedChanged,
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                // Catches With Alerts Toggle
                _buildFilterToggle(
                  'Catches With Alerts',
                  'Show only items with alerts',
                  widget.catchesWithAlerts,
                  widget.onCatchesWithAlertsChanged,
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                // Catches With Remarks Toggle
                _buildFilterToggle(
                  'Catches With Remarks',
                  'Show only items with remarks',
                  widget.catchesWithRemarks,
                  widget.onCatchesWithRemarksChanged,
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                // Show Catch Data Toggle
                _buildFilterToggle(
                  'Show Catch Data',
                  'Display catch data in the table',
                  widget.showCatchData,
                  widget.onShowCatchDataChanged,
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                // Show Completion Percentage Toggle
                _buildFilterToggle(
                  'Show Completion Percentage',
                  'Display completion percentage',
                  widget.showCompletionPercentage,
                  widget.onShowCompletionPercentageChanged,
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                // Page Size Dropdown
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rows per page:',
                      style: TextStyle(
                        fontSize: widget.isMobile ? 12 : 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    DropdownButton<int>(
                      value: widget.pageSize,
                      items: [10, 25, 50, 100].map((size) {
                        return DropdownMenuItem(
                          value: size,
                          child: Text(size.toString()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          widget.onPageSizeChanged(value);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        // Info Row
        SizedBox(height: widget.isMobile ? 8 : 12),
        Text(
          'Showing ${widget.filteredDataCount} items',
          style: TextStyle(
            fontSize: widget.isMobile ? 11 : 12,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
