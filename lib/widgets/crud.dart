import 'package:flutter/material.dart';

import '../core/api_client.dart';
import 'common.dart';

Future<bool> runAction(
  BuildContext context,
  Future<dynamic> Function() fn, {
  String? success,
}) async {
  try {
    final r = await fn();

    if (context.mounted) {
      final msg = r is String ? r : success;
      if (msg != null) showSnack(context, msg);
    }

    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      showSnack(context, e.message, error: true);
    }
    return false;
  } catch (e) {
    if (context.mounted) {
      showSnack(context, 'Lỗi: $e', error: true);
    }
    return false;
  }
}

class RowView {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? badge;

  const RowView(
    this.title, {
    this.subtitle,
    this.icon = Icons.label_outline,
    this.badge,
  });
}

class RowAction<T> {
  final String label;
  final IconData icon;
  final bool danger;
  final bool Function(T item)? visible;
  final Future<bool?> Function(BuildContext context, T item) run;

  const RowAction(
    this.label,
    this.icon,
    this.run, {
    this.danger = false,
    this.visible,
  });
}

class CrudListScreen<T> extends StatefulWidget {
  final String title;
  final Future<List<T>> Function() load;
  final RowView Function(T item) rowOf;
  final List<RowAction<T>> actions;

  final Future<bool?> Function(BuildContext context)? onAdd;
  final Future<bool?> Function(BuildContext context, T item)? onTap;
  final String Function(T item)? searchText;
  final String emptyText;
  final List<Widget> appBarActions;

  // true: màn hình được nhúng trong TabBarView.
  final bool embedded;

  const CrudListScreen({
    super.key,
    required this.title,
    required this.load,
    required this.rowOf,
    this.actions = const [],
    this.onAdd,
    this.onTap,
    this.searchText,
    this.emptyText = 'Chưa có dữ liệu',
    this.appBarActions = const [],
    this.embedded = false,
  });

  @override
  State<CrudListScreen<T>> createState() => _CrudListScreenState<T>();
}

class _CrudListScreenState<T> extends State<CrudListScreen<T>> {
  final GlobalKey<AsyncBodyState<List<T>>> _bodyKey = GlobalKey();

  String _query = '';

  Future<void> _reload() async {
    await _bodyKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: widget.embedded
          ? null
          : AppBar(title: Text(widget.title), actions: widget.appBarActions),

      floatingActionButton: widget.onAdd == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final changed = await widget.onAdd!(context);
                if (changed == true) await _reload();
              },
              icon: const Icon(Icons.add),
              label: const Text('Thêm'),
            ),

      body: Column(
        children: [
          if (widget.searchText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Tìm kiếm...',
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFEAEAEA)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFEAEAEA)),
                  ),
                ),
                onChanged: (v) {
                  setState(() {
                    _query = v.trim().toLowerCase();
                  });
                },
              ),
            ),

          Expanded(
            child: AsyncBody<List<T>>(
              key: _bodyKey,
              load: widget.load,
              builder: (context, data, reload) {
                final items = (widget.searchText == null || _query.isEmpty)
                    ? data
                    : data
                          .where(
                            (e) => widget.searchText!
                                .call(e)
                                .toLowerCase()
                                .contains(_query),
                          )
                          .toList();

                if (items.isEmpty) {
                  return EmptyView(widget.emptyText);
                }

                return RefreshIndicator(
                  onRefresh: reload,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      12,
                      12,
                      12,
                      widget.onAdd == null ? 12 : 88,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final item = items[i];
                      final row = widget.rowOf(item);

                      final acts = widget.actions
                          .where((a) => a.visible == null || a.visible!(item))
                          .toList();

                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            child: Icon(
                              row.icon,
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                            ),
                          ),

                          title: Text(row.title),

                          subtitle: row.subtitle == null && row.badge == null
                              ? null
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (row.subtitle != null)
                                      Text(row.subtitle!),
                                    if (row.badge != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: row.badge!,
                                      ),
                                  ],
                                ),

                          isThreeLine:
                              row.subtitle != null && row.badge != null,

                          onTap: widget.onTap == null
                              ? null
                              : () async {
                                  final changed = await widget.onTap!(
                                    context,
                                    item,
                                  );

                                  if (changed == true) {
                                    await reload();
                                  }
                                },

                          trailing: acts.isEmpty
                              ? (widget.onTap != null
                                    ? const Icon(Icons.chevron_right)
                                    : null)
                              : PopupMenuButton<int>(
                                  onSelected: (idx) async {
                                    final changed = await acts[idx].run(
                                      context,
                                      item,
                                    );

                                    if (changed == true) {
                                      await reload();
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    for (var k = 0; k < acts.length; k++)
                                      PopupMenuItem<int>(
                                        value: k,
                                        child: Row(
                                          children: [
                                            Icon(
                                              acts[k].icon,
                                              size: 20,
                                              color: acts[k].danger
                                                  ? Theme.of(
                                                      context,
                                                    ).colorScheme.error
                                                  : null,
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              acts[k].label,
                                              style: TextStyle(
                                                color: acts[k].danger
                                                    ? Theme.of(
                                                        context,
                                                      ).colorScheme.error
                                                    : null,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
