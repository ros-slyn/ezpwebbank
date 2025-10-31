import 'dart:async';
import 'package:sembast/sembast.dart';
import 'package:sembast_web/sembast_web.dart';
import 'package:path/path.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

// --- Transaction Model ---
class Transaction {
  final String id;
  final String type; // 'receive' or 'send'
  final double amount;
  final DateTime date;
  final String? note;
  final String? accountId; // Recipient/Sender

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    this.note,
    this.accountId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'date': date.toIso8601String(),
      'note': note,
      'accountId': accountId,
    };
  }

  static Transaction fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as String,
      type: map['type'] as String,
      amount: map['amount'] as double,
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
      accountId: map['accountId'] as String?,
    );
  }
}

// --- Payment Method Model ---
class PaymentMethod {
  final String name;
  final String id;
  final IconData icon;
  final Color color;
  final bool isDefault;

  PaymentMethod({
    required this.name,
    required this.id,
    required this.icon,
    required this.color,
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'id': id,
      'icon_code': icon.codePoint,
      'color_code': color.value,
      'isDefault': isDefault,
    };
  }

  static PaymentMethod fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      name: map['name'] as String,
      id: map['id'] as String,
      icon: IconData(map['icon_code'] as int, fontFamily: 'MaterialIcons'),
      color: Color(map['color_code'] as int),
      isDefault: map['isDefault'] as bool? ?? false,
    );
  }
}

// =================================================================
// --- DATABASE SERVICE (WITH BALANCE FIX) ---
// =================================================================
class DatabaseService {
  DatabaseService._internal();
  static final DatabaseService instance = DatabaseService._internal();
  factory DatabaseService() => instance;

  late Database _db;

  String? _currentUserId;

  // Stores
  final StoreRef<int, Map<String, dynamic>> _transactionStore =
      intMapStoreFactory.store('transactions');
  final StoreRef<String, Map<String, dynamic>> _paymentStore =
      stringMapStoreFactory.store('payments');
  final StoreRef<String, Map<String, dynamic>> _userStore =
      stringMapStoreFactory.store('users');

  // Expose _db for direct use in the fix
  Database get _database => _db;
  StoreRef<int, Map<String, dynamic>> get transactionStore => _transactionStore;

  Future<void> init() async {
    final factory = databaseFactoryWeb;
    final dbPath = join('wallet_app_data.db');
    _db = await factory.openDatabase(dbPath);
    print('Web Database initialized at: $dbPath');
  }

  // -------------------------
  // --- SESSION METHODS ---
  // -------------------------

  String? getCurrentUserId() {
    return _currentUserId;
  }

  Future<void> logout() async {
    _currentUserId = null;
  }

  // -------------------------
  // --- AUTHENTICATION METHODS ---
  // -------------------------

  Future<bool> signUp(String accountId, String password, String name) async {
    final existingUser = await _userStore.record(accountId).get(_db);

    if (existingUser != null) {
      return false;
    }

    await _userStore.record(accountId).put(_db, {
      'password': password,
      'name': name,
      'balance': 500.0,
    });

    _currentUserId = accountId;

    return true;
  }

  Future<void> initializeExistingUserBalance(String accountId) async {
    final record = _userStore.record(accountId);
    Map<String, dynamic>? userData = await record.get(_db);

    if (userData != null) {
      final double? balance = userData['balance'] as double?;
      const double initialBalance = 500.0;

      if (balance == null || balance <= 0.0) {
        await record.update(_db, {'balance': initialBalance});
        print(
          'INFO: Balance was missing/zero. Initialized for user $accountId to $initialBalance',
        );
      }
    }
  }

  Future<Map<String, String>?> login(String accountId, String password) async {
    final userData = await _userStore.record(accountId).get(_db);

    if (userData != null) {
      if (userData['password'] == password) {
        await initializeExistingUserBalance(accountId);

        _currentUserId = accountId;

        return {'accountId': accountId, 'name': userData['name'] as String};
      }
    }
    return null;
  }

  Future<bool> resetPassword(String accountId, String newPassword) async {
    final record = _userStore.record(accountId);
    final userData = await record.get(_db);

    if (userData != null) {
      await record.update(_db, {
        'password': newPassword,
        'name': userData['name'],
        'balance': userData['balance'],
      });
      return true;
    }
    return false;
  }

  // -------------------------
  // --- BALANCE & TRANSFER METHODS ---
  // -------------------------

  Future<bool> doesAccountExist(String accountId) async {
    final userData = await _userStore.record(accountId).get(_db);
    return userData != null;
  }

  Future<double?> getUserBalance(String accountId) async {
    final userData = await _userStore.record(accountId).get(_db);
    return userData?['balance'] as double?;
  }

  /// **FIX: Method to update a single account balance.**
  /// Use negative `amountChange` for deduction (like a payment).
  Future<bool> updateAccountBalance({
    required String accountId,
    required double amountChange, // Negative for deduction
  }) async {
    final record = _userStore.record(accountId);

    // Use transaction for atomic balance update
    return await _db.transaction((txn) async {
      Map<String, dynamic>? userData = await record.get(txn);

      if (userData == null) return false;

      final double currentBalance = userData['balance'] as double;
      final double newBalance = currentBalance + amountChange;

      // Critical check for insufficient funds if deducting
      if (newBalance < 0) return false;

      await record.update(txn, {'balance': newBalance});
      return true;
    });
  }

  Future<bool> fundTransfer({
    required String senderId,
    required String receiverId,
    required double amount,
    String? note,
  }) async {
    if (senderId == receiverId) return false;
    if (amount <= 0) return false;

    final receiverExists = await doesAccountExist(receiverId);
    if (!receiverExists) {
      return false;
    }

    bool success = false;
    await _db.transaction((txn) async {
      final senderRecord = _userStore.record(senderId);
      final receiverRecord = _userStore.record(receiverId);

      Map<String, dynamic>? senderData = await senderRecord.get(txn);
      Map<String, dynamic>? receiverDataTxn = await receiverRecord.get(txn);

      if (senderData == null || receiverDataTxn == null) return;

      final double senderBalance = senderData['balance'] as double;
      final double receiverBalance = receiverDataTxn['balance'] as double;

      if (senderBalance < amount) return;

      await senderRecord.update(txn, {'balance': senderBalance - amount});
      await receiverRecord.update(txn, {'balance': receiverBalance + amount});

      // Transaction recording (needs to be unique for each user's perspective)

      // 1. Transaction from Sender's view (type: 'send', accountId: receiverId)
      final sendTx = Transaction(
        id: const Uuid().v4(),
        type: 'send',
        amount: amount,
        date: DateTime.now(),
        accountId: receiverId,
        note: note,
      );
      await _transactionStore.add(txn, {...sendTx.toMap(), 'userId': senderId});

      // 2. Transaction from Receiver's view (type: 'receive', accountId: senderId)
      final receiveTx = Transaction(
        id: const Uuid().v4(),
        type: 'receive',
        amount: amount,
        date: DateTime.now(),
        accountId: senderId,
        note: 'Transfer from $senderId',
      );
      await _transactionStore.add(txn, {
        ...receiveTx.toMap(),
        'userId': receiverId,
      });

      success = true;
    });

    return success;
  }

  // -------------------------
  // --- TRANSACTION & PAYMENT METHODS ---
  // -------------------------

  /// **FIX: Modified to accept the current `userId` to tag the transaction.**
  Future<void> saveTransaction(Transaction transaction, String userId) async {
    await _transactionStore.add(_db, {
      ...transaction.toMap(),
      'userId': userId,
    });
  }

  Future<List<Transaction>> getTransactions(String accountId) async {
    final snapshots = await _transactionStore.find(
      _db,
      finder: Finder(
        filter: Filter.equals('userId', accountId),
        sortOrders: [SortOrder(Field.key, false)],
      ),
    );
    return snapshots
        .map((snapshot) => Transaction.fromMap(snapshot.value))
        .toList();
  }

  Future<void> savePaymentMethod(PaymentMethod payment) async {
    await _paymentStore.record(payment.name).put(_db, payment.toMap());
  }

  Future<List<PaymentMethod>> getPaymentMethods() async {
    final snapshots = await _paymentStore.find(_db);
    return snapshots
        .map((snapshot) => PaymentMethod.fromMap(snapshot.value))
        .toList();
  }

  Future<void> deletePaymentMethod(String name) async {
    await _paymentStore.record(name).delete(_db);
  }
}
