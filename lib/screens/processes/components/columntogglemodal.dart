import 'package:flutter/material.dart';

class ColumnToggleModal extends StatefulWidget {
  final Map<String, bool> visibleColumns;
  final Function(Map<String, bool>) onColumnsChanged;

  const ColumnToggleModal({
    Key? key,
    required this.visibleColumns,
    required this.onColumnsChanged,
  }) : super(key: key);

  @override
  State<ColumnToggleModal> createState() => _ColumnToggleModalState();
}

class _ColumnToggleModalState extends State<ColumnToggleModal> {
  late Map<String, bool> localColumns;

  @override
  void initState() {
    super.initState();
    localColumns = Map.from(widget.visibleColumns);
  }

  String _formatColumnName(String key) {
    // Use the label mapping for user-friendly names
    final labels = {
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
    return labels[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: isMobile ? 320 : 450,
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.view_column, color: Colors.blue.shade700, size: isMobile ? 20 : 24),
                      const SizedBox(width: 8),
                      Text(
                        'Toggle Columns',
                        style: TextStyle(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.blue.shade700),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Column List - Scrollable
            Flexible(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: localColumns.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _formatColumnName(entry.key),
                                style: TextStyle(
                                  fontSize: isMobile ? 12 : 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Switch(
                              value: entry.value,
                              onChanged: (value) {
                                setState(() {
                                  localColumns[entry.key] = value;
                                });
                                // Instantly update the table
                                widget.onColumnsChanged(localColumns);
                              },
                              activeColor: Colors.blue.shade700,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
