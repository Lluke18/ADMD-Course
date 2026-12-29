import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_service.dart';
import '../models/bank_account.dart';
import '../models/book.dart';
import '../models/library.dart';
import '../models/library_item.dart';
import '../models/magazine.dart';
import '../models/user.dart' as app_models;

/// Authenticated home screen integrating Lab 5 views and Lab 6 navigation.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    final auth = authService ?? AuthService();

    final List<app_models.User> users = [
      app_models.User(name: 'Ana Mere', age: 21, email: 'ana@gmail.com'),
      app_models.User(name: 'Bob Ragnarson', age: null, email: 'bob@yahoo.com'),
      app_models.User(name: 'Ion Ion', age: null, email: null),
    ];

    final acc1 = BankAccount(
      holderName: 'Mihai VIteazu',
      balance: 1500.0,
      bankBranch: 'Raiffeisen',
    )..initializeAccount('RO123');

    final acc2 = BankAccount(
      holderName: 'Stefan cel mare',
      balance: 300.0,
    )..initializeAccount('MD321');

    final acc3 = BankAccount(
      holderName: 'Vlad Tepes',
      balance: 50.0,
      bankBranch: 'BCR',
    );

    final List<BankAccount> accounts = [acc1, acc2, acc3];

    final List<LibraryItem> items = [
      Book(
        title: 'Hamlet',
        author: 'Will. Shakesword',
        publishDate: DateTime(1000, 1, 1),
        pageCount: 200,
        isbn: '2',
      ),
      Magazine(
        title: 'Aurora',
        publisher: 'NatGeo',
        issueNumber: 5,
        publishDate: DateTime(2023, 5, 1),
      ),
    ];
    final library = Library(items: items);
    library.addItem(
      Book(
        title: 'Iona',
        author: 'Marin Sorescu',
        publishDate: DateTime(1925, 4, 10),
        pageCount: 180,
        isbn: '1',
        borrower: users[0],
        dueDate: DateTime(2024, 6, 1),
      ),
    );
    library.returnItem(items[2]);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('ADMD Home'),
        actions: [
          IconButton(
            key: const Key('nav_live_button'),
            tooltip: 'Live WebSocket Screen',
            onPressed: () => context.push('/live'),
            icon: const Icon(Icons.bolt),
          ),
          IconButton(
            key: const Key('nav_todos_button'),
            tooltip: 'Todos',
            onPressed: () => context.push('/todos'),
            icon: const Icon(Icons.checklist),
          ),
          IconButton(
            key: const Key('sign_out_button'),
            tooltip: 'Sign Out',
            onPressed: auth.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        children: [
          StreamBuilder<User?>(
            stream: auth.authStateChanges(),
            initialData: auth.currentUser,
            builder: (context, snapshot) {
              final user = snapshot.data;
              return Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(user?.displayName ?? user?.email ?? 'Signed in'),
                  subtitle: Text(
                    user?.email != null
                        ? 'Signed in as ${user!.email}'
                        : 'Authenticated session',
                  ),
                  trailing: FilledButton.tonalIcon(
                    onPressed: () => context.push('/live'),
                    icon: const Icon(Icons.sensors),
                    label: const Text('Live'),
                  ),
                ),
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.all(12.0),
            child: Text(
              'Users',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...users.map(
            (user) => ListTile(
              title: Text(user.name),
              subtitle: Text(
                'Age: ${user.getDisplayAge()} | Email: ${user.email ?? 'Not provided'}',
              ),
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(12.0),
            child: Text(
              'Bank Accounts',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...accounts.map(
            (a) => ListTile(
              title: Text(a.holderName),
              subtitle: Text(
                !a.checkInit() ? 'Uninit' : (a.bankBranch ?? 'Not provided'),
              ),
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(12.0),
            child: Text(
              'Library Items',
              style: TextStyle(fontSize: 18),
            ),
          ),
          ...library.items.map(
            (item) => ListTile(
              title: Text(item.title),
              subtitle: Text('Author: ${item.author ?? 'Not provided'}'),
            ),
          ),
        ],
      ),
    );
  }
}
