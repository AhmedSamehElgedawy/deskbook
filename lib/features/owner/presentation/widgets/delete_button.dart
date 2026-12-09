import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../cubit/delete_cubit.dart';

class DeleteScope extends StatelessWidget {
  const DeleteScope({super.key, required this.onDelete, required this.child});

  final Future<Result<void>> Function() onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DeleteCubit(onDelete),
      child: BlocConsumer<DeleteCubit, DeleteState>(
        listenWhen: (previous, current) => current.deleted && !previous.deleted,
        listener: (context, _) => Navigator.of(context).pop(true),
        builder: (context, state) => PopScope(
          canPop: !state.isDeleting,
          child: AbsorbPointer(absorbing: state.isDeleting, child: child),
        ),
      ),
    );
  }
}

class DeleteButton extends StatelessWidget {
  const DeleteButton({
    super.key,
    required this.label,
    required this.dialogTitle,
    required this.dialogMessage,
    required this.name,
    this.detail,
    this.enabled = true,
  });

  final String label;
  final String dialogTitle;
  final String dialogMessage;

  final String name;
  final String? detail;

  final bool enabled;

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<DeleteCubit>();
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: dialogTitle,
      message: dialogMessage,
      name: name,
      detail: detail,
      confirmLabel: label,
    );
    if (confirmed) await cubit.delete();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeleteCubit, DeleteState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 20),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ErrorText(state.errorMessage!),
            ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              disabledBackgroundColor: AppColors.error.withAlpha(110),
            ),
            onPressed: enabled && !state.isDeleting
                ? () => _confirm(context)
                : null,
            child: state.isDeleting
                ? const ButtonSpinner()
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.delete_outline, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
