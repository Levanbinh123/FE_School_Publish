import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import 'teacher_class_scores_screen.dart';

class TeacherScoresScreen extends StatefulWidget {
  const TeacherScoresScreen({super.key});

  @override
  State<TeacherScoresScreen> createState() => _TeacherScoresScreenState();
}

class _TeacherScoresScreenState extends State<TeacherScoresScreen> {
  List<TeacherClassSession> _classSessions = [];
  bool _loading = true;
  final _search = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  int _request = 0;

  static const Color _primary = Color(0xFF3A3A3A);
  static const Color _background = Color(0xFFF6F6F6);

  @override
  void initState() {
    super.initState();
    _loadClassSessions();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (ModalRoute.of(context)?.isCurrent == true) _loadClassSessions();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _search.dispose();
    super.dispose();
  }

  // ============================================================
  // TẢI DANH SÁCH LỚP HỌC PHẦN
  // ============================================================

  Future<void> _loadClassSessions() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _classSessions = [];
      _search.clear();
    });
    try {
      final result = await SchoolApi.instance.currentScoreClasses();
      if (!mounted || request != _request) return;
      setState(() {
        _classSessions = result.where((e) => !e.isCancelled).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() => _loading = false);
      _showMessage('Không tải được danh sách lớp học phần: $e');
    }
  }

  // ============================================================
  // THÔNG BÁO
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // ============================================================
  // TÌM KIẾM
  // ============================================================

  List<TeacherClassSession> get _filteredSessions {
    final keyword = _search.text.trim().toLowerCase();

    if (keyword.isEmpty) return _classSessions;

    return _classSessions.where((item) {
      return item.subjectName.toLowerCase().contains(keyword) ||
          item.className.toLowerCase().contains(keyword) ||
          item.label.toLowerCase().contains(keyword) ||
          item.id.toString().contains(keyword);
    }).toList();
  }

  // ============================================================
  // MỞ BẢNG ĐIỂM
  // ============================================================

  Future<void> _openScores(TeacherClassSession item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherClassScoresScreen(classSession: item),
      ),
    );
    if (mounted) await _loadClassSessions();
  }

  // ============================================================
  // GIAO DIỆN CHÍNH
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Quản lý bảng điểm',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: _loading ? null : _loadClassSessions,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadClassSessions,
              child: _buildContent(),
            ),
    );
  }

  // ============================================================
  // NỘI DUNG
  // ============================================================

  Widget _buildContent() {
    final sessions = _filteredSessions;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeader(),

        const SizedBox(height: 16),

        _buildSearch(),

        const SizedBox(height: 16),

        if (_classSessions.isEmpty)
          _buildEmpty('Không có lớp học phần trong học kỳ đang hoạt động.')
        else if (sessions.isEmpty)
          _buildEmpty('Không tìm thấy lớp học phần.')
        else
          _buildTable(sessions),
      ],
    );
  }

  // ============================================================
  // THẺ THÔNG TIN
  // ============================================================

  Widget _buildHeader() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8E8E8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F1F1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: Color(0xFF383838),
                size: 27,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Môn phụ trách trong học kỳ hiện tại',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Chọn cột Điểm của môn học để quản lý bảng điểm.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    '${_classSessions.length} lớp học phần',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TÌM KIẾM
  // ============================================================

  Widget _buildSearch() {
    return TextField(
      controller: _search,
      decoration: InputDecoration(
        hintText: 'Tìm môn học, lớp hoặc mã lớp học phần...',
        prefixIcon: const Icon(Icons.search),

        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  setState(_search.clear);
                },
                icon: const Icon(Icons.close),
              ),

        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD7D7D7)),
        ),

        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 14,
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  // ============================================================
  // BẢNG DANH SÁCH LỚP HỌC PHẦN
  // ============================================================

  Widget _buildTable(List<TeacherClassSession> sessions) {
    return Card(
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TIÊU ĐỀ BẢNG
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'DANH SÁCH MÔN HỌC',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F1F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${sessions.length}',
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // QUAN TRỌNG:
          // LẤY CHIỀU RỘNG THỰC TẾ CỦA CARD
          // VÀ ÉP BẢNG TỐI THIỂU BẰNG CHIỀU RỘNG ĐÓ.
          LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: availableWidth),
                  child: DataTable(
                    headingRowHeight: 56,
                    dataRowMinHeight: 62,
                    dataRowMaxHeight: 70,

                    horizontalMargin: 24,
                    columnSpacing: 28,

                    headingRowColor: WidgetStateProperty.all(
                      const Color(0xFFF1F1F1),
                    ),

                    columns: const [
                      DataColumn(
                        label: SizedBox(
                          width: 90,
                          child: Text(
                            'Mã lớp HP',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),

                      DataColumn(
                        label: SizedBox(
                          width: 280,
                          child: Text(
                            'Môn học',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),

                      DataColumn(
                        label: SizedBox(
                          width: 180,
                          child: Text(
                            'Lớp',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),

                      DataColumn(
                        label: SizedBox(
                          width: 180,
                          child: Text(
                            'Điểm',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],

                    rows: sessions.map((item) {
                      return DataRow(
                        cells: [
                          DataCell(
                            SizedBox(width: 90, child: Text('${item.id}')),
                          ),

                          DataCell(
                            SizedBox(
                              width: 280,
                              child: Text(
                                item.subjectName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                          DataCell(
                            SizedBox(
                              width: 180,
                              child: Text(
                                item.className,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                          DataCell(
                            SizedBox(
                              width: 180,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () => _openScores(item),

                                  icon: const Icon(
                                    Icons.table_view_outlined,
                                    size: 18,
                                  ),

                                  label: const Text('Xem bảng điểm'),

                                  style: TextButton.styleFrom(
                                    foregroundColor: _primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRẠNG THÁI TRỐNG
  // ============================================================

  Widget _buildEmpty(String message) {
    return Card(
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 42,
                color: Colors.grey.shade400,
              ),

              const SizedBox(height: 12),

              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
