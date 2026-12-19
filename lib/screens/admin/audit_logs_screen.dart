import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});
  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  final _search = TextEditingController();
  int _page = 1;
  late Future<dynamic> _future = _load();

  Future<dynamic> _load() => ApiClient.instance.get(
    '/api/admin/audit-logs',
    query: {'page': _page, 'search': _search.text.trim()},
  );

  void _refresh([int? page]) => setState(() {
    if (page != null) _page = page;
    _future = _load();
  });

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Nhật ký thao tác'),
      actions: [
        IconButton(
          onPressed: () => _refresh(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _search,
            maxLength: 120,
            onSubmitted: (_) => _refresh(1),
            decoration: InputDecoration(
              labelText: 'Tìm thao tác, tên hoặc tài khoản Admin',
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _refresh(1),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: FutureBuilder<dynamic>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError)
                  return ErrorView(
                    message: '${snap.error}',
                    onRetry: () => _refresh(),
                  );
                final data = Map<String, dynamic>.from(snap.data as Map);
                final items = asList(data['items']);
                final total = (data['total'] as num).toInt();
                final size = (data['size'] as num).toInt();
                return Column(
                  children: [
                    Expanded(
                      child: items.isEmpty
                          ? const Center(
                              child: Text('Không có nhật ký phù hợp.'),
                            )
                          : ListView.separated(
                              itemCount: items.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (context, i) {
                                final row = items[i];
                                final date = DateTime.tryParse(
                                  '${row['createdAt']}',
                                );
                                return ListTile(
                                  leading: const Icon(Icons.history),
                                  title: Text('${row['action']}'),
                                  subtitle: Text(
                                    '${row['actorName'] == null ? '' : "${row['actorName']} · "}'
                                    '${row['actor'] ?? row['userId']} • ${date == null ? '—' : fmtDateTime(date)}',
                                  ),
                                );
                              },
                            ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('$total thao tác • Trang $_page'),
                        IconButton(
                          onPressed: _page > 1
                              ? () => _refresh(_page - 1)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        IconButton(
                          onPressed: _page * size < total
                              ? () => _refresh(_page + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
