import 'package:flutter/material.dart';

import '../widgets/admin_app_bar.dart';
import '../widgets/admin_scope.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final account = AdminScope.accountOf(context);
    final repository = AdminScope.repositoryOf(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: const AdminAppBar(title: 'Admin Profile', showBackButton: true),
      body: ListenableBuilder(
        listenable: Listenable.merge([account, repository]),
        builder: (context, _) {
          final identity = account.identity;
          if (identity == null ||
              repository.error != null ||
              repository.isLoading) {
            return const Center(
              child: Text(
                'Sign in with a nursery admin account to view your profile.',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                identity.fullName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(identity.email),
              ),
              ListTile(
                leading: const Icon(Icons.school_outlined),
                title: Text(repository.nursery.name),
              ),
              const ListTile(
                leading: Icon(Icons.admin_panel_settings_outlined),
                title: Text('Nursery Administrator'),
              ),
              const Text(
                'Account and access changes are managed through your nursery’s account administrator.',
              ),
            ],
          );
        },
      ),
    );
  }
}
