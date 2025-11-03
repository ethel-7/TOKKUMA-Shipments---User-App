import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserScreen extends StatefulWidget {
  @override
  _UserScreenState createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> with TickerProviderStateMixin {
  final supabase = Supabase.instance.client;
  int _selectedIndex = 0;
  late TabController _tabController;

  // Track Order Tab Controllers
  final _plateController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _currentShipment;
  Map<String, dynamic>? _currentCar;

  // Recent Orders Tab
  List<Map<String, dynamic>> _recentOrders = [];
  bool _isLoadingRecent = false;
  String _userPhone = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _createComplaintTable();
  }

  @override
  void dispose() {
    _plateController.dispose();
    _phoneController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _createComplaintTable() async {
    try {
      await supabase.rpc('create_complaint_table');
    } catch (error) {
      // Table might already exist
    }
  }

  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[400] : Colors.green[400],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _trackOrder() async {
    final plateNumber = _plateController.text.trim();
    final phoneNumber = _phoneController.text.trim();

    if (plateNumber.isEmpty || phoneNumber.isEmpty) {
      _showToast('Please enter both plate number and phone number.',
          isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Get shipment by phone number and assigned car
      final shipmentResponse = await supabase
          .from('shipments')
          .select('*')
          .eq('recipient_phone', phoneNumber)
          .eq('assigned_car', plateNumber);

      if (shipmentResponse.isEmpty) {
        _showToast('No shipment found with the provided details.',
            isError: true);
        setState(() {
          _currentShipment = null;
          _currentCar = null;
        });
        return;
      }

      final shipment = shipmentResponse.first;

      // Get car information
      final carResponse = await supabase
          .from('cars')
          .select('*')
          .eq('plate_number', plateNumber);

      final car = carResponse.isNotEmpty ? carResponse.first : null;

      setState(() {
        _currentShipment = shipment;
        _currentCar = car;
        _userPhone = phoneNumber;
      });

      _showToast('Order found successfully!');
      HapticFeedback.lightImpact();
    } catch (error) {
      _showToast('An error occurred while tracking your order.', isError: true);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadRecentOrders() async {
    if (_userPhone.isEmpty) return;

    setState(() {
      _isLoadingRecent = true;
    });

    try {
      final response = await supabase
          .from('shipments')
          .select('*')
          .eq('recipient_phone', _userPhone)
          .order('created_at', ascending: false);

      setState(() {
        _recentOrders = List<Map<String, dynamic>>.from(response);
      });
    } catch (error) {
      _showToast('Error loading recent orders.', isError: true);
    } finally {
      setState(() {
        _isLoadingRecent = false;
      });
    }
  }

  Future<void> _confirmDelivery() async {
    if (_currentShipment == null) return;

    try {
      // Insert into delivered table
      await supabase.from('delivered').insert([
        {'shipment_id': _currentShipment!['id'], 'status': 'delivered'}
      ]);

      // Update shipment status
      await supabase
          .from('shipments')
          .update({'status': 'delivered'}).eq('id', _currentShipment!['id']);

      setState(() {
        _currentShipment!['status'] = 'delivered';
      });

      _showToast('Delivery confirmed successfully!');
      HapticFeedback.heavyImpact();
    } catch (error) {
      _showToast('Error confirming delivery.', isError: true);
    }
  }

  void _showComplaintDialog() {
    String complaintType = '';
    final descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text('Submit Complaint'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Complaint Type',
                        border: OutlineInputBorder(),
                      ),
                      value: complaintType.isEmpty ? null : complaintType,
                      items: [
                        'Delivery Delay',
                        'Damaged Package',
                        'Wrong Address',
                        'Poor Service',
                        'Other'
                      ].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          complaintType = newValue ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    descriptionController.dispose();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (complaintType.isEmpty ||
                        descriptionController.text.trim().isEmpty) {
                      _showToast('Please fill in all fields.', isError: true);
                      return;
                    }

                    try {
                      await supabase.from('complaints').insert([
                        {
                          'shipment_id': _currentShipment!['id'],
                          'complaint_type': complaintType,
                          'description': descriptionController.text.trim(),
                          'customer_phone':
                              _currentShipment!['recipient_phone'],
                          'customer_name': _currentShipment!['recipient_name'],
                          'status': 'pending'
                        }
                      ]);

                      Navigator.of(context).pop();
                      _showToast('Complaint submitted successfully!');
                      HapticFeedback.lightImpact();
                    } catch (error) {
                      _showToast('Error submitting complaint.', isError: true);
                    }

                    descriptionController.dispose();
                  },
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'in transit':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Widget _buildTrackOrderTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.search, color: Colors.blue[600], size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'Track Your Order',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _plateController,
                    decoration: const InputDecoration(
                      labelText: 'Car Plate Number',
                      prefixIcon: Icon(Icons.directions_car),
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                    onChanged: (value) {
                      _userPhone = value;
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _trackOrder,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('Track Order'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_currentShipment != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Shipment Details',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getStatusColor(_currentShipment!['status']),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _currentShipment!['status']
                                .toString()
                                .toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _buildDetailRow(
                        'Shipment ID', _currentShipment!['id'].toString()),
                    _buildDetailRow(
                        'Item', _currentShipment!['shipment_item'] ?? 'N/A'),
                    _buildDetailRow(
                        'Amount', _currentShipment!['amount'] ?? 'N/A'),
                    _buildDetailRow('Recipient',
                        _currentShipment!['recipient_name'] ?? 'N/A'),
                    _buildDetailRow('Address',
                        _currentShipment!['recipient_address'] ?? 'N/A'),
                    _buildDetailRow('Estimated Delivery',
                        _currentShipment!['estimated_delivery'] ?? 'N/A'),
                    if (_currentCar != null) ...[
                      const Divider(height: 24),
                      Text(
                        'Vehicle Details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildDetailRow(
                          'Car Model', _currentCar!['car_model'] ?? 'N/A'),
                      _buildDetailRow('Plate Number',
                          _currentCar!['plate_number'] ?? 'N/A'),
                      _buildDetailRow('Roll Number',
                          _currentCar!['car_roll_number'] ?? 'N/A'),
                      _buildDetailRow('Driver',
                          _currentCar!['driver_name'] ?? 'Not assigned'),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (_currentShipment!['status'] != 'delivered')
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _confirmDelivery,
                              icon: const Icon(Icons.check_circle),
                              label: const Text('Confirm Delivery'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                              ),
                            ),
                          ),
                        if (_currentShipment!['status'] != 'delivered')
                          const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _showComplaintDialog,
                            icon: const Icon(Icons.report_problem),
                            label: const Text('Report Issue'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.orange[600],
                              side: BorderSide(color: Colors.orange[300]!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrdersTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Orders',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              IconButton(
                onPressed: _loadRecentOrders,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingRecent
              ? const Center(child: CircularProgressIndicator())
              : _recentOrders.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No recent orders found',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Track an order first to see your history',
                            style: TextStyle(
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _recentOrders.length,
                      itemBuilder: (context, index) {
                        final order = _recentOrders[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: _getStatusColor(order['status']),
                              child: Icon(
                                order['status'] == 'delivered'
                                    ? Icons.check
                                    : Icons.local_shipping,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              order['shipment_item'] ?? 'Unknown Item',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text('ID: ${order['id']}'),
                                Text('Amount: ${order['amount'] ?? 'N/A'}'),
                                Text(
                                    'Delivery: ${order['estimated_delivery'] ?? 'N/A'}'),
                              ],
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getStatusColor(order['status']),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                order['status'].toString().toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOKKUMMA',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Shipments',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              _loadRecentOrders();
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTrackOrderTab(),
          _buildRecentOrdersTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: TabBar(
          controller: _tabController,
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
            if (index == 1) {
              _loadRecentOrders();
            }
            HapticFeedback.selectionClick();
          },
          tabs: const [
            Tab(
              icon: Icon(Icons.search),
              text: 'Track Order',
            ),
            Tab(
              icon: Icon(Icons.history),
              text: 'Recent Orders',
            ),
          ],
          labelColor: const Color(0xFF2563EB),
          unselectedLabelColor: Colors.grey[500],
          indicatorColor: const Color(0xFF2563EB),
          indicatorWeight: 3,
        ),
      ),
    );
  }
}
