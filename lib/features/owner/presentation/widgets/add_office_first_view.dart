import 'package:flutter/material.dart';

import '../../../rooms/presentation/widgets/message_view.dart';
import '../pages/office_form_page.dart';

class AddOfficeFirstView extends StatelessWidget {
  const AddOfficeFirstView({
    super.key,
    required this.ownerId,
    required this.onAdded,
  });

  final String ownerId;
  final VoidCallback onAdded;

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: Icons.apartment,
      message: 'Add an office first',
      actionLabel: 'Add office',
      onAction: () async {
        final saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => OfficeFormPage(ownerId: ownerId)),
        );
        if (saved == true && context.mounted) onAdded();
      },
    );
  }
}
