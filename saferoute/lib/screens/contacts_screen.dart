import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({Key? key}) : super(key: key);

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  late ApiService _apiService;
  List<EmergencyContact> _contacts = [];
  bool _isLoading = false;
  final String _userId = 'user_123'; // In production, get from auth

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _relationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _loadContacts();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);
    final contacts = await _apiService.getEmergencyContacts(userId: _userId);
    if (mounted) {
      setState(() {
        _contacts = contacts;
        _isLoading = false;
      });
    }
  }

  Future<void> _addContact() async {
    if (_nameController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _relationController.text.isEmpty) {
      _showErrorSnackbar('Please fill in all fields');
      return;
    }

    final contact = await _apiService.addEmergencyContact(
      userId: _userId,
      name: _nameController.text,
      phone: _phoneController.text,
      relation: _relationController.text,
    );

    if (contact != null) {
      _nameController.clear();
      _phoneController.clear();
      _relationController.clear();
      _loadContacts();
      if (mounted) {
        Navigator.pop(context);
        _showSuccessSnackbar('Emergency contact added successfully');
      }
    } else {
      _showErrorSnackbar('Failed to add emergency contact');
    }
  }

  Future<void> _deleteContact(String contactId) async {
    final success = await _apiService.deleteEmergencyContact(contactId: contactId);
    if (success) {
      _loadContacts();
      _showSuccessSnackbar('Emergency contact deleted');
    } else {
      _showErrorSnackbar('Failed to delete emergency contact');
    }
  }

  void _showAddContactDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Emergency Contact'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  hintText: 'Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  hintText: 'Phone Number',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _relationController,
                decoration: const InputDecoration(
                  hintText: 'Relation (e.g., Mother, Friend)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _addContact,
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Contacts'),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _contacts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.contacts_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Emergency Contacts',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Add contacts to notify them\nin case of emergency',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _contacts.length,
                  itemBuilder: (context, index) {
                    final contact = _contacts[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Icon(
                            (contact.relation?.toLowerCase().contains('mother') ?? false)
                                ? Icons.woman
                                : (contact.relation?.toLowerCase().contains('father') ?? false)
                                    ? Icons.man
                                    : (contact.relation?.toLowerCase().contains('friend') ?? false)
                                        ? Icons.people
                                        : Icons.person,
                          ),
                        ),
                        title: Text(contact.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(contact.phone),
                            const SizedBox(height: 2),
                            Text(
                              contact.relation ?? 'Contact',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteContact(contact.id),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddContactDialog,
        tooltip: 'Add Emergency Contact',
        child: const Icon(Icons.add),
      ),
    );
  }
}
