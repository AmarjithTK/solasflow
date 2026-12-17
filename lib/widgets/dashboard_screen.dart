import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n/app_localizations.dart';

import '../models/session_log.dart';
import '../services/session_log_service.dart';
import '../theme/palette.dart' show AppColorAccess;
import 'day_summary_card.dart';
import 'lumen_backdrop.dart';
import 'shadcn_primitives.dart';

/// Scrollable dashboard showing daily study/non-study time utilization.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _service = SessionLogService();
  List<(DateTime date, DailySummary summary)> _summaries = [];
  bool _loading = true;
  String? _loadError;

  Timer? _refreshTimer;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    SessionLogService.revision.addListener(_onSessionsChanged);
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) => _load());
    _load();
  }

  void _onSessionsChanged() => _load();

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    try {
      final data = await _service.getRecentSummaries(days: 90);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _summaries = data;
        _loadError = null;
        _loading = false;
      });
    } catch (error) {
      debugPrint('[DB] Dashboard history load failed: $error');
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loadError = AppLocalizations.of(context)!.dashboardLoadError;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    SessionLogService.revision.removeListener(_onSessionsChanged);
    super.dispose();
  }

  Widget _warmBackButton(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.surfaceBorder),
          boxShadow: [
            BoxShadow(
              color: c.shadow.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: c.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final l10n = AppLocalizations.of(context)!;
    final canPop = Navigator.of(context).canPop();
    return LumenBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 64,
          leading: canPop ? _warmBackButton(context) : null,
          titleSpacing: canPop ? 4 : 20,
          title: Text(
            l10n.dashboardTimeUtilization,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: c.textPrimary,
            ),
          ),
        ),
        body: LumenPanel(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: c.accentLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: c.accentBorder,
                              ),
                            ),
                            child: Icon(
                              Icons.error_outline_rounded,
                              color: c.accent,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _loadError!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              color: c.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ShadcnButton(
                            onPressed: () {
                              setState(() {
                                _loading = true;
                                _loadError = null;
                              });
                              _load();
                            },
                            icon: Icons.refresh_rounded,
                            label: l10n.settingsPanelRetry,
                          ),
                        ],
                      ),
                    ),
                  )
                : _loading
                ? Center(
                    child: CircularProgressIndicator(
                      color: c.accent,
                      strokeWidth: 3,
                    ),
                  )
                : _summaries.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.dashboardNoSessions,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          color: c.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    itemCount: _summaries.length,
                    itemBuilder: (context, index) {
                      final (date, summary) = _summaries[index];
                      return DaySummaryCard(date: date, summary: summary);
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
