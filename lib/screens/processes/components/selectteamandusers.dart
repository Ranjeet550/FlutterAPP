import 'package:flutter/material.dart';
import 'dart:convert';
import '../../../services/api.dart';

class SelectTeamAndUsers extends StatefulWidget {
  final List<dynamic> selectedCatches;
  final int projectId;
  final int processId;
  final VoidCallback onClose;
  final Function(bool) onSaveChanges;

  const SelectTeamAndUsers({
    Key? key,
    required this.selectedCatches,
    required this.projectId,
    required this.processId,
    required this.onClose,
    required this.onSaveChanges,
  }) : super(key: key);

  @override
  State<SelectTeamAndUsers> createState() => _SelectTeamAndUsersState();
}

class _SelectTeamAndUsersState extends State<SelectTeamAndUsers> {
  // Machine, Zone, Team selection
  String? selectedMachineId;
  String? selectedZoneId;
  String? selectedTeamId;
  List<String> selectedUserIds = [];

  // Data lists
  List<dynamic> machines = [];
  List<dynamic> zones = [];
  List<dynamic> teams = [];
  List<dynamic> allUsers = [];
  List<dynamic> usersInTeam = [];
  List<dynamic> usersToAdd = [];

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => isLoading = true);
    try {
      await Future.wait([
        _loadMachines(),
        _loadZones(),
        _loadTeams(),
        _loadAllUsers(),
      ]);
    } catch (e) {
      print('Error loading data: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadMachines() async {
    try {
      final response = await Api.get('/Machines');
      print('=== MACHINES API ===');
      print('Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          machines = data is List ? data : [];
          // Filter machines by processId
          machines = machines.where((m) => m['processId'] == widget.processId).toList();
          print('Machines Count: ${machines.length}');
        });
      }
    } catch (e) {
      print('Error loading machines: $e');
      setState(() => machines = []);
    }
  }

  Future<void> _loadZones() async {
    try {
      final response = await Api.get('/Zones');
      print('=== ZONES API ===');
      print('Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          zones = data is List ? data : [];
          print('Zones Count: ${zones.length}');
        });
      }
    } catch (e) {
      print('Error loading zones: $e');
      setState(() => zones = []);
    }
  }

  Future<void> _loadTeams() async {
    try {
      final response = await Api.get('/Teams/process/${widget.processId}');
      print('=== TEAMS API ===');
      print('Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          teams = data is List ? data : [];
          print('Teams Count: ${teams.length}');
        });
      }
    } catch (e) {
      print('Error loading teams: $e');
      setState(() => teams = []);
    }
  }

  Future<void> _loadAllUsers() async {
    try {
      final response = await Api.get('/User/operator');
      print('=== USERS API ===');
      print('Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          allUsers = data is List ? data : [];
          print('Users Count: ${allUsers.length}');
        });
      }
    } catch (e) {
      print('Error loading users: $e');
      setState(() => allUsers = []);
    }
  }

  void _handleMachineChange(String machineId) {
    setState(() {
      selectedMachineId = machineId;
      // Auto-set zone based on machine's associated zone
      final selectedMachine = machines.firstWhere(
        (m) => m['machineId'].toString() == machineId,
        orElse: () => null,
      );
      
      if (selectedMachine != null) {
        final associatedZone = zones.firstWhere(
          (z) {
            final machineIds = z['machineId'] is List ? z['machineId'] : [];
            return machineIds.contains(int.tryParse(machineId));
          },
          orElse: () => null,
        );
        
        if (associatedZone != null) {
          selectedZoneId = associatedZone['zoneId'].toString();
        }
      }
    });
  }

  void _handleZoneChange(String zoneId) {
    setState(() {
      selectedZoneId = zoneId;
    });
  }

  void _handleTeamChange(String teamId) {
    setState(() {
      selectedTeamId = teamId;
      selectedUserIds = [];
      usersToAdd = [];
      
      // Load users in selected team
      final team = teams.firstWhere(
        (t) => t['teamId'].toString() == teamId,
        orElse: () => null,
      );
      
      if (team != null && team['users'] != null) {
        usersInTeam = List.from(team['users']);
      } else {
        usersInTeam = [];
      }
    });
  }

  void _handleRemoveUser(String userId) {
    setState(() {
      usersInTeam.removeWhere((u) => u['userId'].toString() == userId);
    });
  }

  void _handleAddUser(String userId) {
    final user = allUsers.firstWhere(
      (u) => u['userId'].toString() == userId,
      orElse: () => null,
    );
    
    if (user != null) {
      final userExists = usersInTeam.any((u) => u['userId'].toString() == userId);
      if (!userExists) {
        setState(() {
          // Create a copy of the user to avoid reference issues
          final userCopy = Map<String, dynamic>.from(user);
          usersInTeam.add(userCopy);
          usersToAdd.add(userCopy);
          selectedUserIds.add(userId);
        });
      }
    }
  }

  void _handleRemoveAddedUser(String userId) {
    setState(() {
      usersInTeam.removeWhere((u) => u['userId'].toString() == userId);
      usersToAdd.removeWhere((u) => u['userId'].toString() == userId);
      selectedUserIds.remove(userId);
    });
  }

  Future<void> _handleSave() async {
    if (selectedMachineId == null || selectedZoneId == null || selectedTeamId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select Machine, Zone, and Team')),
      );
      return;
    }

    try {
      // Prepare user IDs from usersInTeam
      final userIds = usersInTeam.map((u) => u['userId']).toList();

      // Update all selected catches
      for (var catchItem in widget.selectedCatches) {
        final srNo = catchItem['srNo'];
        
        // Fetch existing transaction data
        dynamic existingTransactionData;
        if (catchItem['transactionId'] != null) {
          try {
            final response = await Api.get('/Transactions/${catchItem['transactionId']}');
            if (response.statusCode == 200) {
              existingTransactionData = jsonDecode(response.body);
            }
          } catch (e) {
            print('Error fetching transaction: $e');
          }
        }

        // Prepare post data
        final postData = {
          'transactionId': catchItem['transactionId'] ?? 0,
          'interimQuantity': existingTransactionData?['interimQuantity'] ?? catchItem['interimQuantity'] ?? 0,
          'remarks': existingTransactionData?['remarks'] ?? catchItem['remarks'] ?? '',
          'projectId': widget.projectId,
          'quantitysheetId': srNo ?? 0,
          'processId': widget.processId,
          'zoneId': int.tryParse(selectedZoneId!) ?? 0,
          'machineId': int.tryParse(selectedMachineId!) ?? 0,
          'status': existingTransactionData?['status'] ?? 0,
          'alarmId': existingTransactionData?['alarmId'] ?? '',
          'teamId': userIds,
          'lotNo': catchItem['lotNo'] ?? '',
          'voiceRecording': existingTransactionData?['voiceRecording'] ?? '',
        };

        print('Posting transaction data: $postData');
        await Api.post('/Transactions', postData);
      }

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully assigned Machine, Zone, and Team to ${widget.selectedCatches.length} catch(es)'),
        ),
      );

      widget.onSaveChanges(true);
      widget.onClose();
    } catch (e) {
      print('Error saving changes: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  String _getCatchNumbers() {
    return widget.selectedCatches
        .map((catch_) => catch_['catchNo']?.toString() ?? '-')
        .join(', ');
  }

  List<dynamic> _getAvailableUsersToAdd() {
    return allUsers.where((user) {
      return !usersInTeam.any((u) => u['userId'].toString() == user['userId'].toString());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    if (isLoading) {
      return Dialog(
        child: Container(
          padding: const EdgeInsets.all(32),
          child: const CircularProgressIndicator(),
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: isMobile ? 350 : 700,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Machine, Zone & Team',
                    style: TextStyle(
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.grey.shade600),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
            // Body
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                      // Selected Catches Info
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selected Catches:',
                              style: TextStyle(
                                fontSize: isMobile ? 12 : 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _getCatchNumbers(),
                              style: TextStyle(
                                fontSize: isMobile ? 11 : 12,
                                color: Colors.blue.shade700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Total items: ${widget.selectedCatches.length}',
                              style: TextStyle(
                                fontSize: isMobile ? 11 : 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: isMobile ? 16 : 20),

                      // Select Machine
                      Text(
                        'Select Machine',
                        style: TextStyle(
                          fontSize: isMobile ? 13 : 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      machines.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'No machines available',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: isMobile ? 12 : 13,
                                ),
                              ),
                            )
                          : DropdownButtonFormField<String>(
                              value: selectedMachineId,
                              hint: const Text('Select Machine'),
                              isExpanded: true,
                              items: machines.map((machine) {
                                final machineId = machine['machineId']?.toString() ?? '';
                                final machineName = machine['machineName'] ?? 'Unknown';
                                return DropdownMenuItem(
                                  value: machineId,
                                  child: Text(machineName, overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  _handleMachineChange(value);
                                }
                              },
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                      SizedBox(height: isMobile ? 16 : 20),

                      // Select Zone
                      Text(
                        'Select Zone',
                        style: TextStyle(
                          fontSize: isMobile ? 13 : 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      zones.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'No zones available',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: isMobile ? 12 : 13,
                                ),
                              ),
                            )
                          : DropdownButtonFormField<String>(
                              value: selectedZoneId,
                              hint: const Text('Select Zone'),
                              isExpanded: true,
                              items: zones.map((zone) {
                                final zoneId = zone['zoneId']?.toString() ?? '';
                                final zoneName = zone['zoneNo'] ?? 'Unknown';
                                return DropdownMenuItem(
                                  value: zoneId,
                                  child: Text(zoneName, overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  _handleZoneChange(value);
                                }
                              },
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                      SizedBox(height: isMobile ? 16 : 20),

                      // Select Team
                      Text(
                        'Select Team',
                        style: TextStyle(
                          fontSize: isMobile ? 13 : 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      teams.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'No teams available',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: isMobile ? 12 : 13,
                                ),
                              ),
                            )
                          : DropdownButtonFormField<String>(
                              value: selectedTeamId,
                              hint: const Text('Select a team...'),
                              isExpanded: true,
                              items: teams.map((team) {
                                final teamId = team['teamId']?.toString() ?? '';
                                final teamName = team['teamName'] ?? 'Unknown';
                                return DropdownMenuItem(
                                  value: teamId,
                                  child: Text(teamName, overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  _handleTeamChange(value);
                                }
                              },
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                      SizedBox(height: isMobile ? 16 : 20),

                      // Users in Team Section
                      if (selectedTeamId != null) ...[
                        Text(
                          'Users in selected team:',
                          style: TextStyle(
                            fontSize: isMobile ? 12 : 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (usersInTeam.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'No users in this team',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: isMobile ? 12 : 13,
                              ),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: usersInTeam.map((user) {
                              final userId = user['userId']?.toString() ?? '';
                              final userName = user['fullName'] ?? user['name'] ?? 'Unknown';
                              final isNewlyAdded = usersToAdd.any((u) => u['userId'].toString() == userId);
                              
                              return Chip(
                                label: Text(
                                  userName,
                                  style: TextStyle(
                                    fontSize: isMobile ? 11 : 12,
                                    color: Colors.white,
                                  ),
                                ),
                                backgroundColor: isNewlyAdded ? Colors.green.shade600 : Colors.blue.shade600,
                                deleteIcon: const Icon(Icons.close, size: 18, color: Colors.white),
                                onDeleted: () => _handleRemoveUser(userId),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              );
                            }).toList(),
                          ),
                        SizedBox(height: isMobile ? 16 : 20),

                        // Add Users Section
                        Text(
                          'Select Users to Add (Multiple Selection)',
                          style: TextStyle(
                            fontSize: isMobile ? 13 : 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _getAvailableUsersToAdd().isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'All users are already in the team',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: isMobile ? 12 : 13,
                                  ),
                                ),
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButton<String>(
                                  hint: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: const Text('Select users to add...'),
                                  ),
                                  isExpanded: true,
                                  underline: const SizedBox(),
                                  items: _getAvailableUsersToAdd().map((user) {
                                    final userId = user['userId']?.toString() ?? '';
                                    final userName = user['fullName'] ?? user['name'] ?? 'Unknown';
                                    return DropdownMenuItem(
                                      value: userId,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: Text(userName, overflow: TextOverflow.ellipsis),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      _handleAddUser(value);
                                    }
                                  },
                                ),
                              ),
                        const SizedBox(height: 12),
                        Text(
                          'Selected ${usersInTeam.length} user(s) total. Click "Save Changes" to assign them.',
                          style: TextStyle(
                            fontSize: isMobile ? 11 : 12,
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: widget.onClose,
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: selectedMachineId != null && selectedZoneId != null && selectedTeamId != null && usersInTeam.isNotEmpty
                        ? _handleSave
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Save Changes'),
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
