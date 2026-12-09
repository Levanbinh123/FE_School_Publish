import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

// ============================================================
// DATA
// ============================================================

class _RatesData {
  final List<TuitionRate> rates;
  final List<SessionItem> sessions;

  const _RatesData(this.rates, this.sessions);
}

// ============================================================
// SCREEN
// ============================================================

class TuitionRatesScreen extends StatefulWidget {
  final bool embedded;

  const TuitionRatesScreen({super.key, this.embedded = false});

  @override
  State<TuitionRatesScreen> createState() => _TuitionRatesScreenState();
}

class _TuitionRatesScreenState extends State<TuitionRatesScreen> {
  static const Color _primary = Color(0xFF2563EB);
  static const Color _background = Color(0xFFF5F7FB);
  static const Color _textDark = Color(0xFF172033);
  static const Color _textGrey = Color(0xFF718096);

  int _tick = 0;
  String _query = '';

  Future<_RatesData> _load() async {
    final rates = await SchoolApi.instance.tuitionRates();

    List<SessionItem> sessions = [];
    try {
      sessions = await SchoolApi.instance.sessions();
    } catch (_) {}

    return _RatesData(rates, sessions);
  }

  // ==========================================================
  // FORMAT
  // ==========================================================

  String _sessionName(TuitionRate rate, Map<int, String> names) {
    return rate.sessionName ??
        names[rate.sessionId] ??
        'Học kỳ #${rate.sessionId}';
  }

  List<TuitionRate> _filteredRates(
    List<TuitionRate> rates,
    Map<int, String> names,
  ) {
    final keyword = _query.trim().toLowerCase();

    if (keyword.isEmpty) return rates;

    return rates.where((rate) {
      final name = _sessionName(rate, names).toLowerCase();
      final price = rate.pricePerCredit.toString();

      return name.contains(keyword) || price.contains(keyword);
    }).toList();
  }

  // ==========================================================
  // PRICE DIALOG
  // ==========================================================

  Future<double?> _askPrice(String title, {double? initial}) async {
    final ctrl = TextEditingController(
      text: initial == null ? '' : initial.toStringAsFixed(0),
    );

    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Đơn giá mỗi tín chỉ',
            hintText: 'Ví dụ: 500000',
            suffixText: 'VNĐ',
            prefixIcon: const Icon(Icons.payments_outlined),
            filled: true,
            fillColor: _background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _primary),
            onPressed: () {
              final value = double.tryParse(
                ctrl.text.replaceAll(RegExp(r'[.,\s]'), ''),
              );

              if (value == null || value <= 0) {
                showSnack(ctx, 'Vui lòng nhập đơn giá hợp lệ.', error: true);
                return;
              }

              Navigator.pop(ctx, value);
            },
            child: const Text('Lưu đơn giá'),
          ),
        ],
      ),
    );

    ctrl.dispose();
    return result;
  }

  // ==========================================================
  // ADD RATE
  // ==========================================================

  Future<void> _add(_RatesData data) async {
    final usedSessionIds = data.rates.map((r) => r.sessionId).toSet();

    final freeSessions = data.sessions
        .where((s) => !usedSessionIds.contains(s.id))
        .toList();

    if (freeSessions.isEmpty) {
      if (mounted) {
        showSnack(
          context,
          data.sessions.isEmpty
              ? 'Chưa có học kỳ để thiết lập đơn giá.'
              : 'Tất cả học kỳ đã có đơn giá.',
          error: true,
        );
      }
      return;
    }

    SessionItem? selected = freeSessions.first;
    final ctrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.add_card, color: _primary),
              SizedBox(width: 10),
              Text('Thêm đơn giá'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chọn học kỳ cần thiết lập học phí.',
                style: TextStyle(color: _textGrey, fontSize: 13),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SessionItem>(
                value: selected,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Học kỳ',
                  prefixIcon: const Icon(Icons.calendar_month_outlined),
                  filled: true,
                  fillColor: _background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: [
                  for (final session in freeSessions)
                    DropdownMenuItem(
                      value: session,
                      child: Text(
                        '${session.name} – ${session.academicYear}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  setLocal(() => selected = value);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Đơn giá / tín chỉ',
                  hintText: 'Nhập số tiền',
                  suffixText: 'VNĐ',
                  prefixIcon: const Icon(Icons.payments_outlined),
                  filled: true,
                  fillColor: _background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Huỷ'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _primary),
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.check),
              label: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );

    final price = double.tryParse(ctrl.text.replaceAll(RegExp(r'[.,\s]'), ''));

    ctrl.dispose();

    if (ok != true || selected == null) return;

    if (price == null || price <= 0) {
      if (mounted) {
        showSnack(context, 'Đơn giá không hợp lệ.', error: true);
      }
      return;
    }

    try {
      await SchoolApi.instance.createTuitionRate(selected!.id, price);

      if (!mounted) return;

      showSnack(context, 'Đã thêm đơn giá thành công.');
      setState(() => _tick++);
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(context, e.message, error: true);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Không thể thêm đơn giá: $e', error: true);
      }
    }
  }

  // ==========================================================
  // EDIT RATE
  // ==========================================================

  Future<void> _edit(TuitionRate rate) async {
    final price = await _askPrice(
      'Cập nhật đơn giá',
      initial: rate.pricePerCredit,
    );

    if (price == null) return;

    try {
      await SchoolApi.instance.updateTuitionRate(rate.id, price);

      if (!mounted) return;

      showSnack(context, 'Đã cập nhật đơn giá.');
      setState(() => _tick++);
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(context, e.message, error: true);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Không thể cập nhật đơn giá: $e', error: true);
      }
    }
  }

  // ==========================================================
  // DELETE RATE
  // ==========================================================

  Future<void> _delete(TuitionRate rate) async {
    final confirmed = await confirmDialog(
      context,
      'Xoá đơn giá',
      'Bạn có chắc muốn xoá đơn giá của học kỳ này không?',
      okText: 'Xoá',
    );

    if (!confirmed) return;

    try {
      await SchoolApi.instance.deleteTuitionRate(rate.id);

      if (!mounted) return;

      showSnack(context, 'Đã xoá đơn giá.');
      setState(() => _tick++);
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(context, e.message, error: true);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Không thể xoá đơn giá: $e', error: true);
      }
    }
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _buildHeader(_RatesData data) {
    final total = data.rates.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF4F7DF3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 25,
              ),
              SizedBox(width: 10),
              Text(
                'QUẢN LÝ HỌC PHÍ',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Đơn giá tín chỉ',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Thiết lập và quản lý mức học phí theo từng học kỳ.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _headerStat(
                  icon: Icons.price_change_outlined,
                  label: 'Đã thiết lập',
                  value: '$total học kỳ',
                ),
              ),
              Container(height: 42, width: 1, color: Colors.white30),
              const SizedBox(width: 18),
              Expanded(
                child: _headerStat(
                  icon: Icons.calendar_month_outlined,
                  label: 'Tổng học kỳ',
                  value: '${data.sessions.length} học kỳ',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 23),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SEARCH
  // ==========================================================

  Widget _buildSearch() {
    return TextField(
      onChanged: (value) {
        setState(() => _query = value);
      },
      decoration: InputDecoration(
        hintText: 'Tìm theo tên học kỳ hoặc đơn giá...',
        prefixIcon: const Icon(Icons.search, color: _textGrey),
        suffixIcon: _query.isNotEmpty
            ? IconButton(
                onPressed: () {
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // ==========================================================
  // RATE CARD
  // ==========================================================

  Widget _buildRateCard(TuitionRate rate, Map<int, String> names) {
    final name = _sessionName(rate, names);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9EEF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF1FF),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.school_outlined,
                    color: _primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _textDark,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Mã học kỳ: ${rate.sessionId}',
                        style: const TextStyle(color: _textGrey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Đã thiết lập',
                    style: TextStyle(
                      color: Color(0xFF16834A),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8FF),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ĐƠN GIÁ / TÍN CHỈ',
                          style: TextStyle(
                            color: _textGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Mức học phí áp dụng',
                          style: TextStyle(color: _textGrey, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Text(
                      fmtMoney(rate.pricePerCredit),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: _primary,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _edit(rate),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Chỉnh sửa'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primary,
                      side: const BorderSide(color: Color(0xFFD8E4FF)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _delete(rate),
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Xoá'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC4545),
                    side: const BorderSide(color: Color(0xFFFFDEDE)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // EMPTY SEARCH
  // ==========================================================

  Widget _buildNoResult() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_outlined, size: 45, color: Color(0xFF9AA7B8)),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy đơn giá',
            style: TextStyle(fontWeight: FontWeight.bold, color: _textDark),
          ),
          SizedBox(height: 5),
          Text(
            'Thử tìm kiếm bằng tên học kỳ khác.',
            style: TextStyle(color: _textGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 0,
              title: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đơn giá tín chỉ',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                  Text(
                    'Quản lý mức học phí theo học kỳ',
                    style: TextStyle(
                      fontSize: 11,
                      color: _textGrey,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Tải lại',
                  onPressed: () => setState(() => _tick++),
                  icon: const Icon(Icons.refresh, color: _primary),
                ),
                const SizedBox(width: 5),
              ],
            ),
      body: AsyncBody<_RatesData>(
        key: ValueKey(_tick),
        load: _load,
        builder: (context, data, reload) {
          final names = {
            for (final session in data.sessions)
              session.id: '${session.name} – ${session.academicYear}',
          };

          final filtered = _filteredRates(data.rates, names);

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _tick++);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                _buildHeader(data),
                const SizedBox(height: 22),

                const Text(
                  'Danh sách đơn giá',
                  style: TextStyle(
                    color: _textDark,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${data.rates.length} đơn giá đã được thiết lập',
                  style: const TextStyle(color: _textGrey, fontSize: 12),
                ),
                const SizedBox(height: 14),

                _buildSearch(),
                const SizedBox(height: 16),

                if (filtered.isEmpty && data.rates.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const EmptyView(
                      'Chưa có đơn giá nào. Nhấn nút bên dưới để thêm.',
                      icon: Icons.price_change_outlined,
                    ),
                  )
                else if (filtered.isEmpty)
                  _buildNoResult()
                else ...[
                  for (final rate in filtered) _buildRateCard(rate, names),
                ],
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 3,
        onPressed: () async {
          try {
            final data = await _load();
            if (!mounted) return;
            await _add(data);
          } on ApiException catch (e) {
            if (mounted) {
              showSnack(context, e.message, error: true);
            }
          } catch (e) {
            if (mounted) {
              showSnack(context, 'Không thể tải dữ liệu: $e', error: true);
            }
          }
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'Thêm đơn giá',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
