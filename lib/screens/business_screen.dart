import 'package:flutter/material.dart';
import '../core/api_client.dart';
import 'prerequisite_screen.dart';
import 'curriculum_screen.dart';
import 'reconciliation_screen.dart';

class BusinessScreen extends StatefulWidget {
  final String role;
  const BusinessScreen({super.key, required this.role});
  @override
  State<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends State<BusinessScreen> {
  final api = ApiClient.instance;
  bool busy = false;
  bool history = false;
  String refundProvider = 'sepay';
  int page = 1;
  String? error;
  List<Map<String, dynamic>> rows = [];
  Map<String, dynamic>? review;
  int? reviewedStudent;
  final student = TextEditingController();
  @override
  void initState() { super.initState(); if (widget.role == 'Teacher') history = true; load(); }
  @override
  void dispose() { student.dispose(); super.dispose(); }
  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try { await task(); } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> fetch() async {
    final data = unwrapData(await api.get(widget.role == 'Accountant' ? (history ? '/api/accountant/refunds/history?provider=$refundProvider&page=$page&pageSize=30' : '/api/accountant/refunds/pending') : history ? '/api/grade-corrections/history?page=$page&pageSize=30' : '/api/grade-corrections/pending'));
    final result = widget.role == 'Accountant' && !history && data is Map ? [for (final p in ['sepay','vnpay']) for (final r in asList(data[p])) {...r, 'provider':p}] : asList(data);
    if (mounted) setState(() => rows = result);
  }
  Future<void> load() => run(fetch);
  Future<List<String>?> ask(String title, List<String> labels) async {
    final values = List<String>.filled(labels.length, '');
    return showDialog<List<String>>(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [for (var i=0;i<labels.length;i++) Padding(padding: const EdgeInsets.only(bottom:12), child: TextFormField(decoration: InputDecoration(labelText: labels[i]), onChanged: (v) => values[i]=v))]))), actions: [TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text('Hủy')), FilledButton(onPressed: ()=>Navigator.pop(ctx, values), child: const Text('Xác nhận'))]));
  }
  int id(String v) { final n=int.tryParse(v.trim()); if(n==null || n<=0) throw Exception('ID không hợp lệ'); return n; }
  double number(String v, double max) { final n=double.tryParse(v.trim()); if(n==null || !n.isFinite || n<0 || n>max) throw Exception('Giá trị không hợp lệ'); return n; }
  String reason(String v) { if(v.trim().isEmpty || v.trim().length>1000) throw Exception('Cần nhập lý do hợp lệ'); return v.trim(); }
  void success() { if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã ghi nhận thành công'))); }
  Future<void> refund(Map<String,dynamic> r) async {
    final v=await ask('Chỉ xác nhận sau khi đã hoàn tiền thực tế: ${r['amount']}', ['Mã giao dịch hoàn tiền']); if(v==null || !mounted) return;
    await run(() async { final ref=reason(v[0]); if(ref.length>100) throw Exception('Mã tối đa 100 ký tự'); await api.post('/api/accountant/refunds/${r['provider']}/${r['feeId']}/${r['id']}/confirm',body:{'reference':ref,'amount':r['amount']}); success(); await fetch(); });
  }
  Future<void> decide(Map<String,dynamic> r, bool approve) async {
    final v=await ask(approve?'Phê duyệt sửa điểm':'Từ chối sửa điểm',['Lý do']); if(v==null || !mounted) return;
    await run(() async { await api.post('/api/grade-corrections/${r['id']}/${approve?'approve':'reject'}',body:{'reason':reason(v[0])}); success(); await fetch(); });
  }
  Future<void> propose() async {
    final v=await ask('Yêu cầu sửa điểm',['ID lớp học phần','ID bản ghi điểm (StudentScore)','Điểm danh','Bài tập','Giữa kỳ','Cuối kỳ','Lý do']); if(v==null || !mounted) return;
    await run(() async { await api.post('/api/grade-corrections/class/${id(v[0])}/score/${id(v[1])}',body:{'attendance':number(v[2],10),'quiz':number(v[3],10),'midterm':number(v[4],10),'final':number(v[5],10),'reason':reason(v[6])}); success(); await fetch(); });
  }
  Future<void> policy(bool gpa) async {
    final v=await ask(gpa?'Cấu hình GPA':'Phân loại môn học',gpa?['ID ngành','GPA tối thiểu (0–4)']:['ID ngành','ID môn','Bắt buộc: 1, tự chọn: 0']); if(v==null || !mounted) return;
    await run(() async { final path='/api/admin/majors/${id(v[0])}/graduation-policy'; if(gpa) { await api.put('$path/gpa',body:{'minimumGpa':number(v[1],4)}); } else { if(!['0','1'].contains(v[2].trim())) throw Exception('Nhập 0 hoặc 1'); await api.put('$path/subjects/${id(v[1])}',body:{'isRequired':v[2].trim()=='1'}); } success(); });
  }
  Future<void> check() => run(() async { setState(() { review=null; reviewedStudent=null; }); final n=id(student.text); final data=unwrapData(await api.get('/api/admin/students/$n/graduation-review')); if(data is! Map) throw Exception('Phản hồi không hợp lệ'); if(mounted) setState(() { review=Map<String,dynamic>.from(data); reviewedStudent=n; }); });
  Future<void> graduate() async {
    final n=reviewedStudent; if(n==null || review?['eligible']!=true) return;
    final v=await ask('Phê duyệt tốt nghiệp sinh viên #$n',['Lý do']); if(v==null || !mounted) return;
    await run(() async { await api.post('/api/admin/students/$n/graduation-review/approve',body:{'reason':reason(v[0])}); if(mounted) setState(() {review=null; reviewedStudent=null;}); success(); });
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Nghiệp vụ bổ sung')), body: ListView(padding: const EdgeInsets.all(20), children:[
    if(busy) const LinearProgressIndicator(), if(error!=null) Text(error!,style: TextStyle(color: Theme.of(context).colorScheme.error)),
    if(widget.role=='Teacher') FilledButton(onPressed:busy?null:propose,child:const Text('Gửi yêu cầu sửa điểm')),
    if(widget.role=='Admin') ...[
      OutlinedButton(onPressed: busy ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CurriculumScreen())), child: const Text('Quản lý chương trình đào tạo')),
      OutlinedButton(onPressed: busy ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrerequisiteScreen())), child: const Text('Quản lý môn tiên quyết')),
      Wrap(spacing:8,runSpacing:8,children:[OutlinedButton(onPressed:busy?null:()=>policy(true),child:const Text('Cấu hình GPA')),OutlinedButton(onPressed:busy?null:()=>policy(false),child:const Text('Phân loại môn'))]),
      const SizedBox(height:16), const Text('Xét tốt nghiệp',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
      TextField(controller:student,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'ID sinh viên'),onChanged:(_)=>setState((){review=null;reviewedStudent=null;})),
      OutlinedButton(onPressed:busy?null:check,child:const Text('Kiểm tra điều kiện')),
      if(review!=null) ...[for(final e in review!.entries) ListTile(dense:true,title:Text(e.key),subtitle:Text('${e.value}')),FilledButton(onPressed:busy || review!['eligible']!=true?null:graduate,child:const Text('Phê duyệt tốt nghiệp'))], const Divider(),
    ],
    if(widget.role=='Admin') SwitchListTile(title:const Text('Lịch sử yêu cầu sửa điểm'),value:history,onChanged:busy?null:(v){setState((){history=v;page=1;rows=[];});load();}),
    if(widget.role=='Accountant') ...[
      OutlinedButton(onPressed: busy ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReconciliationScreen())), child: const Text('Đối soát tài chính')),
      SwitchListTile(title:const Text('Lịch sử hoàn tiền'),value:history,onChanged:busy?null:(v){setState((){history=v;page=1;rows=[];});load();}),
      if(history) DropdownButton<String>(value:refundProvider,items:const [DropdownMenuItem(value:'sepay',child:Text('SePay')),DropdownMenuItem(value:'vnpay',child:Text('VNPay'))],onChanged:busy?null:(v){if(v==null)return;setState((){refundProvider=v;page=1;rows=[];});load();}),
    ],
    if(history) Row(children:[TextButton(onPressed:busy || page==1?null:(){setState(()=>page--);load();},child:const Text('Trang trước')),Text('Trang $page'),TextButton(onPressed:busy || rows.length<30?null:(){setState(()=>page++);load();},child:const Text('Trang sau'))]),
    ...[Row(children:[Expanded(child:Text(widget.role=='Accountant'?(history?'Lịch sử hoàn tiền':'Giao dịch chờ hoàn tiền'):history?'Lịch sử sửa điểm':'Yêu cầu sửa điểm',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold))),IconButton(onPressed:busy?null:load,icon:const Icon(Icons.refresh))]),if(rows.isEmpty && !busy && error==null) const Text('Không có dữ liệu đang chờ'),for(final r in rows) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[for(final e in r.entries) Text('${e.key}: ${e.value}'),Wrap(spacing:8,children:[if(widget.role=='Accountant' && !history) FilledButton(onPressed:busy?null:()=>refund(r),child:const Text('Xác nhận đã hoàn tiền')) else if(widget.role=='Admin' && r['status']=='Pending') ...[FilledButton(onPressed:busy?null:()=>decide(r,true),child:const Text('Duyệt')),OutlinedButton(onPressed:busy?null:()=>decide(r,false),child:const Text('Từ chối'))]])])))],
  ]));
}
