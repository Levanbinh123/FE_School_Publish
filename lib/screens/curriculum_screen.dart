import 'package:flutter/material.dart';
import '../core/api_client.dart';

class CurriculumScreen extends StatefulWidget {
  const CurriculumScreen({super.key});
  @override
  State<CurriculumScreen> createState() => _CurriculumScreenState();
}
class _CurriculumScreenState extends State<CurriculumScreen> {
  final api = ApiClient.instance;
  static const base = '/api/admin/curricula';
  List<Map<String,dynamic>> rows = [], majors = [], subjects = [];
  bool busy = false;
  String? error;
  @override
  void initState() { super.initState(); run(load); }
  Future<void> load() async {
    final r = asList(unwrapData(await api.get(base)));
    final m = asList(unwrapData(await api.get('/api/admin/majors')));
    final s = asList(unwrapData(await api.get('/api/admin/Subjects')));
    if (mounted) setState(() { rows=r; majors=m; subjects=s; });
  }
  Future<void> run(Future<void> Function() task) async {
    if (!mounted || busy) return;
    setState(() { busy=true; error=null; });
    try { await task(); } catch(e) { if(mounted) setState(()=>error=e.toString()); }
    finally { if(mounted) setState(()=>busy=false); }
  }
  String name(List<Map<String,dynamic>> list, dynamic id) {
    for(final x in list) { if('${x['id']}'=='$id') return '${x['name'] ?? id}'; }
    return '#$id';
  }
  Future<List<String>?> ask(String title, List<String> labels, List<String> initial, {List<Map<String,dynamic>>? choices}) async {
    final values=List<String>.from(initial);
    return showDialog<List<String>>(context:context,builder:(ctx)=>AlertDialog(title:Text(title),content:SizedBox(width:440,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      for(var i=0;i<labels.length;i++) Padding(padding:const EdgeInsets.only(bottom:12),child:i==0 && choices!=null ? DropdownButtonFormField<String>(value:choices.any((x)=>'${x['id']}'==values[0])?values[0]:null,isExpanded:true,decoration:InputDecoration(labelText:labels[i]),items:[for(final x in choices) DropdownMenuItem(value:'${x['id']}',child:Text('${x['name'] ?? x['id']}',overflow:TextOverflow.ellipsis))],onChanged:(v)=>values[0]=v??'') : TextFormField(initialValue:values[i],decoration:InputDecoration(labelText:labels[i]),onChanged:(v)=>values[i]=v)),
    ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Hủy')),FilledButton(onPressed:()=>Navigator.pop(ctx,values),child:const Text('Xác nhận'))]));
  }
  int positive(String v) { final n=int.tryParse(v.trim()); if(n==null||n<=0) throw Exception('Cần số nguyên dương'); return n; }
  Future<void> create() async {
    final v=await ask('Tạo phiên bản',['Ngành','Tên phiên bản'],['',''],choices:majors);
    if(v==null)return;
    await run(() async { final version=v[1].trim(); if(version.isEmpty||version.length>80) throw Exception('Tên phiên bản không hợp lệ'); await api.post(base,body:{'majorId':positive(v[0]),'version':version}); await load(); });
  }
  Future<void> policy(Map<String,dynamic> c) async {
    final v=await ask('Chính sách tốt nghiệp',['Tín chỉ yêu cầu','GPA tối thiểu (0–4)'],['${c['requiredCredits']}','${c['minimumGraduationGpa']}']); if(v==null)return;
    await run(() async { final g=double.tryParse(v[1]); if(g==null||!g.isFinite||g<0||g>4) throw Exception('GPA không hợp lệ'); await api.put('$base/${c['id']}/policy',body:{'requiredCredits':positive(v[0]),'minimumGraduationGpa':g}); await load(); });
  }
  Future<void> subject(Map<String,dynamic> c,[Map<String,dynamic>? item]) async {
    final v=await ask('Cập nhật môn',['Môn học','Năm học','Bắt buộc: 1, tự chọn: 0'],[item==null?'':'${item['subjectId']}','${item?['yearLevel']??1}',item?['isRequired']==false?'0':'1'],choices:item==null?subjects:subjects.where((x)=>'${x['id']}'=='${item['subjectId']}').toList()); if(v==null)return;
    await run(() async { if(!['0','1'].contains(v[2]))throw Exception('Nhập 0 hoặc 1'); await api.put('$base/${c['id']}/subjects/${positive(v[0])}',body:{'yearLevel':positive(v[1]),'isRequired':v[2]=='1'}); await load(); });
  }
  Future<void> confirm(String title, Future<void> Function() action) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(title),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Hủy')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Xác nhận'))]));
    if(ok==true) await run(() async { await action(); await load(); });
  }
  Future<void> assign(Map<String,dynamic> c) async {
    final v=await ask('Gán chương trình (không thể đổi lại)',['ID sinh viên'],['']); if(v==null)return;
    await run(() async { await api.put('$base/${c['id']}/students/${positive(v[0])}'); if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Đã gán chương trình'))); await load(); });
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Chương trình đào tạo'),actions:[IconButton(onPressed:busy?null:()=>run(load),icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(16),children:[
    if(busy) const LinearProgressIndicator(), if(error!=null) Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    FilledButton(onPressed:busy||majors.isEmpty?null:create,child:const Text('Tạo phiên bản')),
    for(final c in rows) Card(child:ExpansionTile(key:ValueKey(c['id']),title:Text('${c['version']} — ${name(majors,c['majorId'])}'),subtitle:Text('${c['isArchived']==true?'Lưu trữ':c['isPublished']==true?'Đã công bố':'Bản nháp'} | ${c['requiredCredits']} tín chỉ | GPA ${c['minimumGraduationGpa']}'),children:[
      for(final s in asList(c['subjects'])) ListTile(title:Text(name(subjects,s['subjectId'])),subtitle:Text('${s['credits']} tín chỉ • Năm ${s['yearLevel']} • ${s['isRequired']==true?'Bắt buộc':'Tự chọn'}'),trailing:c['isPublished']==true||c['isArchived']==true?null:Wrap(children:[IconButton(onPressed:busy?null:()=>subject(c,s),icon:const Icon(Icons.edit)),IconButton(onPressed:busy?null:()=>confirm('Xóa môn khỏi chương trình?',() async {await api.delete('$base/${c['id']}/subjects/${s['subjectId']}');}),icon:const Icon(Icons.delete))])),
      Wrap(spacing:8,runSpacing:8,children:[if(c['isPublished']!=true&&c['isArchived']!=true)...[OutlinedButton(onPressed:busy?null:()=>policy(c),child:const Text('Chính sách')),OutlinedButton(onPressed:busy?null:()=>subject(c),child:const Text('Thêm môn')),FilledButton(onPressed:busy?null:()=>confirm('Công bố và khóa chỉnh sửa?',() async {await api.post('$base/${c['id']}/publish');}),child:const Text('Công bố'))] else if(c['isArchived']!=true)...[FilledButton(onPressed:busy?null:()=>assign(c),child:const Text('Gán sinh viên')),OutlinedButton(onPressed:busy?null:()=>confirm('Lưu trữ phiên bản?',() async {await api.post('$base/${c['id']}/archive');}),child:const Text('Lưu trữ'))]])
    ]))
  ]));
}
