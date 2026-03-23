import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart' hide Permission;
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:appwrite/appwrite.dart';
import '../constants/app_constants.dart';
import '../models/user_model.dart';
import 'appwrite_service.dart';

class Contact {
  final String name;
  final String phoneNumber;
  final bool isRegistered;
  final UserModel? userProfile;

  Contact({
    required this.name,
    required this.phoneNumber,
    this.isRegistered = false,
    this.userProfile,
  });
}

class ContactService {
  static final ContactService _instance = ContactService._internal();
  factory ContactService() => _instance;
  ContactService._internal();

  final _appwriteService = AppwriteService();

  // Request contacts permission
  Future<bool> requestPermission() async {
    try {
      final status = await ph.Permission.contacts.status;

      if (status.isGranted) return true;

      if (status.isDenied) {
        final newStatus = await ph.Permission.contacts.request();
        return newStatus.isGranted;
      }

      if (status.isPermanentlyDenied) {
        await openAppSettings();
        return false;
      }

      return false;
    } catch (e) {
      debugPrint('Permission error: $e');
      return false;
    }
  }

  // Get all device contacts
  Future<List<Contact>> getDeviceContacts() async {
    try {
      final hasPermission = await requestPermission();
      if (!hasPermission) return [];

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );

      final Map<String, Contact> uniqueContacts = {};

      for (var contact in contacts) {
        if (contact.phones.isNotEmpty) {
          for (var phone in contact.phones) {
            if (phone.number.isNotEmpty) {
              final cleanPhone = _cleanPhoneNumber(phone.number);
              if (cleanPhone.length >= 7 && !uniqueContacts.containsKey(cleanPhone)) {
                uniqueContacts[cleanPhone] = Contact(
                  name: contact.displayName.isNotEmpty ? contact.displayName : cleanPhone,
                  phoneNumber: cleanPhone,
                );
              }
            }
          }
        }
      }

      return uniqueContacts.values.toList();
    } catch (e) {
      debugPrint('Get contacts error: $e');
      return [];
    }
  }

  // Check which contacts are registered on ChatVault (batch lookup)
  Future<List<Contact>> getRegisteredContacts(List<Contact> deviceContacts) async {
    try {
      if (deviceContacts.isEmpty) return [];

      final databases = _appwriteService.databases;
      final List<Contact> registeredContacts = [];

      // Batch query in groups of 25 (Appwrite query limit)
      const batchSize = 25;
      for (int i = 0; i < deviceContacts.length; i += batchSize) {
        final batch = deviceContacts.skip(i).take(batchSize).toList();
        final phoneNumbers = batch.map((c) => c.phoneNumber).toList();

        try {
          final result = await databases.listDocuments(
            databaseId: AppConstants.databaseId,
            collectionId: AppConstants.usersCollectionId,
            queries: [
              Query.equal('phone_number', phoneNumbers),
              Query.limit(batchSize),
            ],
          );

          for (final doc in result.documents) {
            final profile = UserModel.fromMap(doc.data);
            final matchingContact = batch.firstWhere(
              (c) => c.phoneNumber == profile.phoneNumber,
              orElse: () => Contact(
                name: profile.name,
                phoneNumber: profile.phoneNumber,
              ),
            );

            registeredContacts.add(Contact(
              name: matchingContact.name,
              phoneNumber: profile.phoneNumber,
              isRegistered: true,
              userProfile: profile,
            ));
          }
        } catch (e) {
          debugPrint('Batch contact lookup error: $e');
        }
      }

      return registeredContacts;
    } catch (e) {
      debugPrint('Get registered contacts error: $e');
      return [];
    }
  }

  // Check if a single phone number is registered
  Future<Map<String, dynamic>> checkIfRegistered(String phoneNumber) async {
    try {
      final databases = _appwriteService.databases;

      final result = await databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        queries: [Query.equal('phone_number', phoneNumber), Query.limit(1)],
      );

      if (result.documents.isNotEmpty) {
        final profile = UserModel.fromMap(result.documents.first.data);
        return {'registered': true, 'profile': profile};
      }

      return {'registered': false, 'profile': null};
    } catch (e) {
      return {'registered': false, 'profile': null};
    }
  }

  // Clean phone number for consistent comparison
  String _cleanPhoneNumber(String phone) {
    // Remove everything except digits and leading +
    String cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'[^\d+]'), '');

    // Fix common +0 → + issue
    if (cleaned.startsWith('+0')) {
      cleaned = cleaned.replaceFirst('+0', '+');
    }

    return cleaned;
  }

  // Get all registered users
  Future<List<UserModel>> getAllRegisteredUsers() async {
    try {
      final databases = _appwriteService.databases;

      final result = await databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        queries: [Query.limit(100)],
      );

      return result.documents
          .map((doc) => UserModel.fromMap(doc.data))
          .toList();
    } catch (e) {
      debugPrint('Get all users error: $e');
      return [];
    }
  }
}
