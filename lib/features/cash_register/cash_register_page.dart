import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'cash_register_service.dart';

class CashRegisterPage extends ConsumerWidget {
  const CashRegisterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);

    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
            child: SectionHeader(
              title: 'Cash Register',
              subtitle: 'Manage shifts and view past history.',
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Current Shift', icon: Icon(Icons.point_of_sale)),
              Tab(text: 'History', icon: Icon(Icons.history)),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _CurrentShiftView(currency: currency),
                _HistoryView(currency: currency),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── TAB 1: CURRENT SHIFT (OPEN/CLOSE) ────────────────────────────────
class _CurrentShiftView extends ConsumerWidget {
  final String currency;
  const _CurrentShiftView({required this.currency});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(activeSessionProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Text('Error: $e', style: const TextStyle(color: AppColors.danger)),
        data: (session) {
          if (session == null) {
            return _OpenRegisterView(currency: currency);
          } else {
            return _CloseRegisterView(session: session, currency: currency);
          }
        },
      ),
    );
  }
}

// ── TAB 2: HISTORY (PAGINATED) ───────────────────────────────────────
class _HistoryView extends ConsumerStatefulWidget {
  final String currency;
  const _HistoryView({required this.currency});

  @override
  ConsumerState<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<_HistoryView> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(cashRegisterHistoryProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Text('Error: $e', style: const TextStyle(color: AppColors.danger)),
        data: (allSessions) {
          if (allSessions.isEmpty) {
            return const Center(child: Text('No past shifts recorded yet.'));
          }

          // --- PAGINATION LOGIC ---
          final totalPages = (allSessions.length / _itemsPerPage).ceil();
          if (_currentPage >= totalPages) {
            _currentPage = totalPages - 1;
          }

          final startIndex = _currentPage * _itemsPerPage;
          final endIndex = (startIndex + _itemsPerPage > allSessions.length)
              ? allSessions.length
              : startIndex + _itemsPerPage;

          final paginatedSessions = allSessions.sublist(startIndex, endIndex);

          return AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final s in paginatedSessions)
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.border, width: 0.5),
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: (s.actualCash ?? 0) >= s.expectedCash
                            ? AppColors.success.withValues(alpha: 0.1)
                            : AppColors.danger.withValues(alpha: 0.1),
                        child: Icon(
                          (s.actualCash ?? 0) >= s.expectedCash
                              ? Icons.check
                              : Icons.warning,
                          color: (s.actualCash ?? 0) >= s.expectedCash
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                      ),
                      title: Text(
                        'Shift: ${s.openedAt.toString().substring(0, 16)}',
                        style: AppTypography.titleMedium,
                      ),
                      subtitle: Text(
                        'Opened: ${widget.currency}${s.openingBalance.toStringAsFixed(2)}  •  '
                        'Expected: ${widget.currency}${s.expectedCash.toStringAsFixed(2)}  •  '
                        'Actual: ${widget.currency}${(s.actualCash ?? 0).toStringAsFixed(2)}',
                        style: AppTypography.bodySmall,
                      ),
                      trailing: Text(
                        '${(s.actualCash ?? 0) - s.expectedCash >= 0 ? '+' : ''}${widget.currency}${((s.actualCash ?? 0) - s.expectedCash).toStringAsFixed(2)}',
                        style: TextStyle(
                          color: (s.actualCash ?? 0) - s.expectedCash >= 0
                              ? AppColors.success
                              : AppColors.danger,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                // --- PAGINATION CONTROLS ---
                if (totalPages > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Showing ${startIndex + 1}-$endIndex of ${allSessions.length} shifts',
                          style: AppTypography.bodySmall,
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              tooltip: 'Previous Page',
                              onPressed: _currentPage > 0
                                  ? () => setState(() => _currentPage--)
                                  : null,
                            ),
                            Text(
                              'Page ${_currentPage + 1} of $totalPages',
                              style: AppTypography.bodyMedium,
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              tooltip: 'Next Page',
                              onPressed: _currentPage < totalPages - 1
                                  ? () => setState(() => _currentPage++)
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── VIEW: NO ACTIVE SESSION (OPEN REGISTER) ────────────────────────────────
class _OpenRegisterView extends ConsumerStatefulWidget {
  final String currency;
  const _OpenRegisterView({required this.currency});

  @override
  ConsumerState<_OpenRegisterView> createState() => _OpenRegisterViewState();
}

class _OpenRegisterViewState extends ConsumerState<_OpenRegisterView> {
  final _amountCtrl = TextEditingController(text: '0.00');
  bool _saving = false;

  Future<void> _open() async {
    final amount = double.tryParse(_amountCtrl.text) ?? 0;
    final user = ref.read(authProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('You must be logged in to open the register.'),
            backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(cashRegisterServiceProvider).openRegister(
            openingBalance: amount,
            userId: user.id,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Register opened!'),
            backgroundColor: AppColors.success),
      );
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_open, size: 48, color: AppColors.success),
              const SizedBox(height: AppSpacing.md),
              Text('Open Register',
                  style: AppTypography.headlineMedium,
                  textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.xs),
              Text(
                  'Enter the cash currently in the drawer to start your shift.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall),
              const SizedBox(height: AppSpacing.lg),
              AppInput(
                label: 'Opening Balance',
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _saving ? 'Opening...' : 'Open Register',
                isLoading: _saving,
                onPressed: _saving ? null : _open,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── VIEW: ACTIVE SESSION (CLOSE REGISTER) ──────────────────────────────────
class _CloseRegisterView extends ConsumerStatefulWidget {
  final dynamic session;
  final String currency;
  const _CloseRegisterView({required this.session, required this.currency});

  @override
  ConsumerState<_CloseRegisterView> createState() => _CloseRegisterViewState();
}

class _CloseRegisterViewState extends ConsumerState<_CloseRegisterView> {
  final _actualCtrl = TextEditingController(text: '0.00');
  bool _saving = false;

  Future<void> _close() async {
    final actual = double.tryParse(_actualCtrl.text) ?? 0;
    setState(() => _saving = true);
    try {
      await ref.read(cashRegisterServiceProvider).closeRegister(
            sessionId: widget.session.id,
            actualCash: actual,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Register closed!'),
            backgroundColor: AppColors.success),
      );
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final opening = widget.session.openingBalance as double;
    final expected = widget.session.expectedCash as double;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock, size: 48, color: AppColors.primary),
              const SizedBox(height: AppSpacing.md),
              Text('Register is Open',
                  style: AppTypography.headlineMedium,
                  textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.xs),
              Text(
                  'Opened at ${widget.session.openedAt.toString().substring(0, 16)}',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall),
              const Divider(height: AppSpacing.xl),
              _row('Opening Balance', opening),
              _row('Expected Cash (System)', expected),
              const SizedBox(height: AppSpacing.md),
              AppInput(
                label: 'Actual Cash in Drawer',
                controller: _actualCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _saving ? 'Closing...' : 'Close Register',
                isLoading: _saving,
                onPressed: _saving ? null : _close,
                expand: true,
                variant: AppButtonVariant.danger,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodyMedium),
          Text('${widget.currency}${value.toStringAsFixed(2)}',
              style: AppTypography.numberSmall),
        ],
      ),
    );
  }
}
