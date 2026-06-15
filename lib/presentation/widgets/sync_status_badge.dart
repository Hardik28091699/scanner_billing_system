import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/sync/sync_bloc.dart';
import '../../blocs/sync/sync_state.dart';
import '../../core/constants/app_colors.dart';

class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        if (state is SyncInProgress) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          );
        } else if (state is SyncFailure) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Tooltip(
              message: 'Sync failed: ${state.message}',
              child: Chip(
                avatar: const Icon(Icons.cloud_off, size: 14, color: Colors.white),
                label: Text(
                  '${state.pendingCount} pending',
                  style: const TextStyle(
                    fontSize: 10, 
                    color: Colors.white, 
                    fontWeight: FontWeight.bold
                  ),
                ),
                backgroundColor: AppColors.warning,
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          );
        } else if (state is SyncSuccess) {
          if (state.syncedCount > 0) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.cloud_done, color: AppColors.accent, size: 24),
            );
          }
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Icon(Icons.cloud_queue, color: AppColors.textSecondary, size: 24),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
