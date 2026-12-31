import 'package:flutter/material.dart';

import '../../core/digits.dart';
import '../../data/template_repository.dart';
import 'arenas.dart';
import 'leaderboard_api.dart';

/// ۱۰ نفر اول بر اساس امتیاز کل و رتبه‌ی خودت. تا عضو نشی چیزی فرستاده نمی‌شه.
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({
    super.key,
    required this.repository,
    required this.api,
    required this.score,
  });

  final TemplateRepository repository;
  final LeaderboardApi api;
  final int score;

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  final TextEditingController _name = TextEditingController();
  Board? _board;
  String? _token;
  String? _error;
  bool _busy = true;

  static const Map<String, String> _messages = {
    'name_taken': 'این اسم رو یکی دیگه برداشته.',
    'bad_name': 'اسم باید ۳ تا ۲۰ حرف یا عدد باشه.',
    'offline': 'وصل نشد. اینترنت رو چک کن.',
    'too_soon': 'هنوز ۷ روز از تغییر قبلی نگذشته.',
  };

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on LeaderboardError catch (e) {
      _error = _messages[e.code] ?? 'سرور جواب درستی نداد. بعداً امتحان کن.';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _refresh() => _run(() async {
        final saved = await widget.repository.getMeta(lbTokenKey);
        _token = saved == null || saved.isEmpty ? null : saved;
        if (_token != null) {
          try {
            _board = await widget.api.submit(_token!, widget.score);
            return;
          } on LeaderboardError catch (e) {
            // از سرور حذف شده؛ دوباره باید عضو شه.
            if (e.code != 'unknown_player') rethrow;
            _token = null;
            await widget.repository.setMeta(lbTokenKey, '');
          }
        }
        _board = await widget.api.board(null);
      });

  Future<void> _join() => _run(() async {
        final name = _name.text.trim();
        final token = await widget.api.join(name);
        await widget.repository.setMeta(lbTokenKey, token);
        await widget.repository.setMeta(lbNameKey, name);
        _token = token;
        _board = await widget.api.submit(token, widget.score);
      });

  Future<void> _askName() async {
    var typed = _board?.me?.name ?? '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اسم تازه'),
        content: TextFormField(
          key: const ValueKey('lb_new_name'),
          initialValue: typed,
          maxLength: 20,
          autofocus: true,
          onChanged: (value) => typed = value,
          decoration: const InputDecoration(
              helperMaxLines: 3,
              helperText: 'تغییر بعدی ۷ روز دیگه؛ امتیازات سر جاشه.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بی‌خیال'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, typed.trim()),
            child: const Text('عوضش کن'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    await _run(() async {
      _board = await widget.api.rename(_token!, name);
      await widget.repository.setMeta(lbNameKey, _board!.me!.name);
    });
  }

  Widget _renameButton(int renameIn) {
    const day = 86400000;
    return TextButton.icon(
      key: const ValueKey('lb_rename'),
      onPressed: _busy || renameIn > 0 ? null : _askName,
      icon: const Icon(Icons.edit),
      label: Text(renameIn > 0
          ? 'تغییر اسم تا ${faDigits((renameIn + day - 1) ~/ day)} روز دیگه'
          : 'تغییر اسم'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final board = _board;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لیدربورد'),
          actions: [
            IconButton(
              tooltip: 'تازه کردن',
              icon: const Icon(Icons.refresh),
              onPressed: _busy ? null : _refresh,
            ),
          ],
          bottom: const TabBar(
            tabs: [Tab(text: 'امتیاز کل'), Tab(text: 'رنک')],
          ),
        ),
        body: TabBarView(
          children: [
            _list(theme, [
              if (board?.me != null) ...[
                _row(board!.rank!, board.me!, mine: true),
                _renameButton(board.renameIn),
              ],
              if (board != null) ...[
                _heading(theme, board.top.isEmpty),
                for (var i = 0; i < board.top.length; i++)
                  _row(i + 1, board.top[i]),
              ],
            ]),
            _list(theme, [
              if (board?.rankedMe != null)
                _rankRow(board!.rankedRank!, board.rankedMe!, mine: true),
              if (board != null) ...[
                _heading(theme, board.rankedTop.isEmpty),
                for (var i = 0; i < board.rankedTop.length; i++)
                  _rankRow(i + 1, board.rankedTop[i]),
              ],
            ]),
          ],
        ),
      ),
    );
  }

  Widget _list(ThemeData theme, List<Widget> rows) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.error)),
            ),
          if (_token == null) _joinCard(theme),
          ...rows,
        ],
      );

  Widget _heading(ThemeData theme, bool empty) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
        child: Text(empty ? 'هنوز کسی نیست. اولی باش!' : '۱۰ نفر اول',
            style: theme.textTheme.titleMedium),
      );

  Widget _rankRow(int rank, RankRow row, {bool mine = false}) => Card(
        color: mine ? Theme.of(context).colorScheme.primaryContainer : null,
        child: ListTile(
          leading: CircleAvatar(child: Text(faDigits(rank))),
          title: Text(mine ? '${row.name} (خودت)' : row.name),
          subtitle: Text('${faDigits(row.wins)} برد'),
          trailing: Text(faDigits(row.rating),
              style: Theme.of(context).textTheme.titleMedium),
        ),
      );

  Widget _joinCard(ThemeData theme) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('یه اسم مستعار انتخاب کن', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text(
                'فقط همین اسم و امتیاز کلت فرستاده می‌شه و همه می‌بیننش. '
                'اسم واقعی یا شماره ننویس.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('lb_name'),
                controller: _name,
                maxLength: 20,
                decoration: const InputDecoration(labelText: 'اسم'),
              ),
              FilledButton(
                key: const ValueKey('lb_join'),
                onPressed: _busy ? null : _join,
                child: const Text('عضو شو'),
              ),
            ],
          ),
        ),
      );

  Widget _row(int rank, LeaderRow row, {bool mine = false}) => Card(
        color: mine ? Theme.of(context).colorScheme.primaryContainer : null,
        child: ListTile(
          leading: CircleAvatar(child: Text(faDigits(rank))),
          title: Text(mine ? '${row.name} (خودت)' : row.name),
          subtitle: Text('آرنای ${Arena.of(row.score).label}'),
          trailing:
              Text(faDigits(row.score), style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}
