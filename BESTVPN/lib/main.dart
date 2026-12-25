import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sing_box/sing_box.dart';

void main() => runApp(const BestVpnApp());

class Server {
  final String uri;
  final String name;
  final String protocol;
  final String flag;
  const Server(this.uri, this.name, this.protocol, this.flag);
  Map<String, String> toMap() => {'uri': uri, 'name': name, 'protocol': protocol, 'flag': flag};
  factory Server.fromMap(Map m) => Server(m['uri'] ?? '', m['name'] ?? 'Server', m['protocol'] ?? 'Proxy', m['flag'] ?? '🌐');
  factory Server.parse(String raw) {
    final u = Uri.parse(raw.trim());
    final scheme = u.scheme.toLowerCase();
    final protocol = switch (scheme) {
      'vless' => 'VLESS', 'vmess' => 'VMess', 'trojan' => 'Trojan',
      'ss' => 'Shadowsocks', 'socks' || 'socks5' => 'SOCKS',
      'hysteria2' || 'hy2' => 'Hysteria2', 'tuic' => 'TUIC', _ => scheme.toUpperCase()
    };
    final name = (u.fragment.isNotEmpty ? Uri.decodeComponent(u.fragment) : '${u.host}:${u.port}');
    return Server(raw.trim(), name, protocol, _flagFromName(name));
  }
}

String _flagFromName(String value) {
  final s = value.toLowerCase();
  if (s.contains('iran') || s.contains('tehran')) return '🇮🇷';
  if (s.contains('us') || s.contains('usa') || s.contains('america')) return '🇺🇸';
  if (s.contains('germany') || s.contains('de')) return '🇩🇪';
  if (s.contains('france')) return '🇫🇷';
  if (s.contains('turkey') || s.contains('turkiye')) return '🇹🇷';
  if (s.contains('netherlands') || s.contains('holland')) return '🇳🇱';
  if (s.contains('uk') || s.contains('britain')) return '🇬🇧';
  if (s.contains('canada')) return '🇨🇦';
  if (s.contains('japan')) return '🇯🇵';
  if (s.contains('singapore')) return '🇸🇬';
  return '🌐';
}

class BestVpnApp extends StatelessWidget {
  const BestVpnApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'BESTVPN',
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xff080d12),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff16d69a), brightness: Brightness.dark),
      cardTheme: CardThemeData(color: const Color(0xff111a22), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))),
    home: const HomePage());
}

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState() => _HomePageState(); }
class _HomePageState extends State<HomePage> {
  final List<Server> servers = [];
  int selected = -1;
  bool connected = false, busy = false;
  String status = 'آماده اتصال', traffic = '۰ B/s';
  dynamic box;
  StreamSubscription? statsSub;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getStringList('servers') ?? [];
    setState(() => servers.addAll(saved.map((e) { final parts = e.split('|'); return Server(parts[0], parts.length>1?parts[1]:'Server', parts.length>2?parts[2]:'Proxy', parts.length>3?parts[3]:'🌐'); })));
  }
  Future<void> _save() async { final p=await SharedPreferences.getInstance(); await p.setStringList('servers', servers.map((s)=>'${s.uri}|${s.name}|${s.protocol}|${s.flag}').toList()); }
  Future<void> _add(String input) async {
    final lines=input.split(RegExp(r'[\r\n]+')).map((e)=>e.trim()).where((e)=>e.isNotEmpty && e.contains('://'));
    int count=0;
    for(final line in lines) { try { final s=Server.parse(line); if(!servers.any((x)=>x.uri==s.uri)){servers.add(s); count++;} } catch (_) {} }
    await _save(); if(mounted) setState((){});
    if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$count سرور اضافه شد')));
  }
  Future<void> _showImport() async {
    final c=TextEditingController();
    await showModalBottomSheet(context:context, isScrollControlled:true, backgroundColor:const Color(0xff111a22), builder:(ctx)=>Padding(
      padding:EdgeInsets.only(left:20,right:20,top:24,bottom:MediaQuery.of(ctx).viewInsets.bottom+24),
      child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('افزودن کانفیگ',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)), const SizedBox(height:12),
        TextField(controller:c,maxLines:5,decoration:const InputDecoration(hintText:'لینک یا چند کانفیگ را وارد کن…',border:OutlineInputBorder())),
        const SizedBox(height:14), SizedBox(width:double.infinity,child:FilledButton(onPressed:(){Navigator.pop(ctx);_add(c.text);},child:const Text('افزودن سرورها')))
      ])));
  }
  Future<void> _toggle() async {
    if(selected<0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اول یک سرور انتخاب کن')));return;}
    setState(()=>busy=true);
    try {
      box ??= SingBox.instance;
      if(!connected){ await box.initialize(); await box.connect(servers[selected].uri); setState(()=>status='در حال اتصال'); connected=true; }
      else { await box.disconnect(); connected=false; status='قطع شده'; await statsSub?.cancel(); }
    } catch(e) { status='خطا در اتصال'; if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('اتصال ناموفق: $e'))); }
    if(mounted)setState(()=>busy=false);
  }
  @override void dispose(){statsSub?.cancel();super.dispose();}
  @override Widget build(BuildContext context) => Directionality(textDirection:TextDirection.rtl,child:Scaffold(
    appBar:AppBar(backgroundColor:Colors.transparent,title:Row(children:[Container(width:38,height:38,decoration:BoxDecoration(color:const Color(0xff16d69a),borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.bolt,color:Colors.black)),const SizedBox(width:10),const Text('BESTVPN',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.4))]),actions:[IconButton(onPressed:_showImport,icon:const Icon(Icons.add_link))]),
    body:SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[
      Card(child:Padding(padding:const EdgeInsets.all(22),child:Column(children:[
        const Text('اتصال امن و سریع',style:TextStyle(color:Colors.white70)),const SizedBox(height:18),
        GestureDetector(onTap:busy?null:_toggle,child:AnimatedContainer(duration:const Duration(milliseconds:250),width:156,height:156,decoration:BoxDecoration(shape:BoxShape.circle,color:connected?const Color(0xff123d32):const Color(0xff14232c),border:Border.all(color:connected?const Color(0xff16d69a):const Color(0xff29414e),width:3),boxShadow:[BoxShadow(color:(connected?const Color(0xff16d69a):Colors.black).withOpacity(.18),blurRadius:28,spreadRadius:5)]),child:Center(child:busy?const CircularProgressIndicator():Icon(connected?Icons.power_settings_new:Icons.power_settings_new,size:58,color:connected?const Color(0xff16d69a):Colors.white70)))),
        const SizedBox(height:16),Text(connected?'متصل':'قطع اتصال',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:connected?const Color(0xff16d69a):Colors.white)),const SizedBox(height:6),Text(status,style:const TextStyle(color:Colors.white54,fontSize:12))
      ]))),
      const SizedBox(height:18),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[const Text('سرورهای من',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),Text('${servers.length} سرور',style:const TextStyle(color:Colors.white54))]),const SizedBox(height:10),
      if(servers.isEmpty) Card(child:Padding(padding:const EdgeInsets.all(22),child:Column(children:[const Icon(Icons.dns_outlined,size:38,color:Colors.white38),const SizedBox(height:8),const Text('هنوز سروری اضافه نکردی'),const SizedBox(height:10),FilledButton.icon(onPressed:_showImport,icon:const Icon(Icons.add),label:const Text('افزودن کانفیگ'))])))
      else ...servers.asMap().entries.map((entry){final i=entry.key,s=entry.value;return Card(child:ListTile(onTap:(){setState(()=>selected=i);},leading:Text(s.flag,style:const TextStyle(fontSize:28)),title:Text(s.name,maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text(s.protocol,style:const TextStyle(color:Colors.white54)),trailing:Row(mainAxisSize:MainAxisSize.min,children:[if(selected==i)const Icon(Icons.check_circle,color:Color(0xff16d69a)),IconButton(onPressed:(){setState(()=>servers.removeAt(i));if(selected==i)selected=-1;_save();},icon:const Icon(Icons.delete_outline,color:Colors.white38))])));}),
      const SizedBox(height:18),Card(child:Padding(padding:const EdgeInsets.all(16),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('پروتکل‌ها',style:TextStyle(fontWeight:FontWeight.bold)),SizedBox(height:10),Wrap(spacing:8,runSpacing:8,children:[_Chip('VLESS'),_Chip('VMess'),_Chip('Trojan'),_Chip('Shadowsocks'),_Chip('Hysteria2'),_Chip('TUIC')])]))),
      const SizedBox(height:12),const Center(child:Text('BESTVPN • نسخه آزمایشی',style:TextStyle(color:Colors.white30,fontSize:11)))
    ])),floatingActionButton:FloatingActionButton(onPressed:_showImport,backgroundColor:const Color(0xff16d69a),foregroundColor:Colors.black,child:const Icon(Icons.add))));
}
class _Chip extends StatelessWidget { final String label; const _Chip(this.label); @override Widget build(BuildContext context)=>Chip(label:Text(label),backgroundColor:const Color(0xff1b2b35),side:BorderSide.none); }
