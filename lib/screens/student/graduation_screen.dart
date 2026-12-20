import 'package:flutter/material.dart';
import '../../core/api_client.dart';

class GraduationScreen extends StatefulWidget {
  const GraduationScreen({super.key});
  @override
  State<GraduationScreen> createState() => _GraduationScreenState();
}

class _GraduationScreenState extends State<GraduationScreen> {
  Map<String, dynamic>? data;
  String? error;
  bool loading = true;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; data = null; });
    try {
      final result = unwrapData(await ApiClient.instance.get('/api/student/graduation'));
      if (result is! Map) throw Exception('Phản hồi không hợp lệ');
      if (mounted) setState(() => data = Map<String, dynamic>.from(result));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kết quả tốt nghiệp'), actions: [IconButton(onPressed: loading ? null : load, icon: const Icon(Icons.refresh))]),
    body: loading ? const Center(child: CircularProgressIndicator()) : error != null
      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(error!)))
      : ListView(padding: const EdgeInsets.all(24), children: [
        Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(data?['isGraduated'] == true ? Icons.school : Icons.info_outline, size: 40),
          const SizedBox(height: 12),
          Text(data?['isGraduated'] == true ? 'Đã tốt nghiệp' : 'Chưa được công nhận tốt nghiệp', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Text('Sinh viên: ${data?["fullName"] ?? ""}'),
          Text('Chương trình đào tạo: ${data?['curriculumVersion'] ?? "Chưa gán phiên bản"}'),
          Text('Tín chỉ yêu cầu: ${data?["requiredCredits"] ?? "—"}'),
          if (data?['record'] is Map) ...[
            Text('Tín chỉ tích lũy: ${data!['record']['passedCredits']}'),
            Text('Tín chỉ thuộc chương trình: ${data!['record']['curriculumPassedCredits']}'),
            Text('GPA tốt nghiệp: ${data!['record']['gpa']} / yêu cầu ${data!['record']['minimumGpa']}'),
            Text('Ngày phê duyệt (UTC): ${data!['record']['approvedAt']}'),
          ] else if (data?['isGraduated'] == true)
            const Text('Chưa có hồ sơ tốt nghiệp lưu tại thời điểm phê duyệt.'),
          const SizedBox(height: 12),
          const Text('Thông tin phản ánh trạng thái hiện tại trong hệ thống, không thay thế bằng tốt nghiệp.'),
        ]))),
      ]),
  );
}
