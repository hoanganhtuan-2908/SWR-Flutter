import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class GroupTripPage extends StatefulWidget {
  final String displayName;
  final List<Map<String, String>> trips;
  final Map<String, String>? initialTrip;
  const GroupTripPage({super.key, required this.displayName, required this.trips, this.initialTrip});
  @override
  State<GroupTripPage> createState() => _GroupTripPageState();
}

class _GroupTripPageState extends State<GroupTripPage> with WidgetsBindingObserver {
  final name = TextEditingController(), group = TextEditingController(), code = TextEditingController(), itinerary = TextEditingController();
  MapController map = MapController();
  static const configured = String.fromEnvironment('DISA_GPS_API');
  String get base => configured.isNotEmpty ? configured.replaceFirst(RegExp(r'/+$'), '') : (kIsWeb ? Uri.base.origin : 'http://10.0.2.2:8080');
  String token = '', room = '', error = '';
  Map<String, dynamic>? data;
  Timer? ticker;
  Timer? gps;
  bool acquiring = false;
  bool busy = false, polling = false, sharing = false, sending = false, foreground = true, mapReady = false;
  int generation = 0;
  DateTime? lastSent, lastSync;
  List<Map<String,dynamic>> get members => (data?['members'] as List? ?? []).map((x) => Map<String,dynamic>.from(x as Map)).toList();
  String get me => data?['me']?.toString() ?? '';
  bool get leader => data?['leader'] == me;
  bool get active => data?['status'] == 'active';
  bool get ended => data?['status'] == 'ended';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    name.text = widget.displayName;
    final t = widget.initialTrip ?? (widget.trips.isEmpty ? null : widget.trips.last);
    if (t != null) selectTrip(t);
  }
  void selectTrip(Map<String,String> t) {
    group.text = '${t['name'] ?? ''} • Group Trip';
    itinerary.text = t['detail'] ?? '';
  }
  Future<Map<String,dynamic>> request(String action, [Map<String,dynamic> payload = const {}]) async {
    final res = await http.post(Uri.parse('$base/api/$action'), headers: {
      'Content-Type':'application/json', if(token.isNotEmpty) 'Authorization':'Bearer $token',
    }, body: jsonEncode({'code':room, ...payload})).timeout(const Duration(seconds: 10));
    final decoded = Map<String,dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes)) as Map);
    if(res.statusCode != 200) throw Exception(decoded['error'] ?? 'HTTP ${res.statusCode}');
    return decoded;
  }
  void apply(Map<String,dynamic> value) {
    if (!mounted) return;
    if (data != null && (value['now'] as num) < (data!['now'] as num)) return;
    final firstLocation = !members.any((m)=>loc(m)!=null);
    setState(() { data=value; lastSync=DateTime.now(); error=''; });
    if (ended || (sharing && !members.any((m)=>m['id']==me && m['sharing']==true))) {
      generation++; setState(()=>sharing=false); gps?.cancel(); gps=null;
    }
    if(firstLocation && members.any((m)=>loc(m)!=null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if(mounted && mapReady) {
          final available=members.where((m)=>loc(m)!=null).toList();
          if(available.isNotEmpty) map.move(point(loc(available.first)!), 15);
        }
      });
    }
  }
  Future<void> run(Future<void> Function() f) async {
    if(busy) return;
    setState(() {busy=true; error='';});
    try {await f();} catch(e) {if(mounted) setState(()=>error=e.toString());}
    finally {if(mounted) setState(()=>busy=false);}
  }
  Future<void> enter(bool create) async {
    final result = await request(create?'create':'join', {
      'name':name.text.trim(), if(create) 'group':group.text.trim(),
      if(create) 'itinerary':itinerary.text.trim(), if(!create) 'code':code.text.trim(),
    });
    if(!mounted) return;
    token=result['token'] as String; room=result['code'] as String;
    result.remove('token'); apply(result);
    ticker?.cancel(); ticker=Timer.periodic(const Duration(seconds:3), (_)=>refresh());
  }
  Future<void> refresh() async {
    if(!mounted || !foreground || polling || busy || sending || room.isEmpty) return;
    polling=true; final currentRoom=room;
    try {final r=await request('state'); if(room==currentRoom && !busy && !sending) apply(r);}
    catch(e){if(mounted && room==currentRoom) setState(()=>error='Mất kết nối: $e');}
    finally {polling=false;}
  }
  Future<void> action(String a,[Map<String,dynamic> p=const {}]) async {apply(await request(a,p));}
  Future<void> startSharing() async {
    // On Safari permission is requested by getCurrentPosition after explicit consent.
    if (!mounted || !foreground) return;
    final agreed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Chia sẻ vị trí thật?'),
      content:const Text('Mọi thành viên trong nhóm này có thể xem vị trí của bạn trong lúc chuyến đi đang diễn ra. Bạn có thể dừng bất cứ lúc nào.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Không')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Đồng ý'))],
    ));
    if(agreed!=true || !mounted || !foreground) return;
    final g=++generation;
    if(!kIsWeb) {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('Hãy bật dịch vụ định vị.');
      var permission=await Geolocator.checkPermission();
      if(permission==LocationPermission.denied) permission=await Geolocator.requestPermission();
      if(permission==LocationPermission.denied || permission==LocationPermission.deniedForever) throw Exception('Bạn chưa cấp quyền GPS.');
    }
    final initial=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.high,timeLimit:Duration(seconds:20)));
    if(!mounted || !foreground || g!=generation) return;
    final result=await request('share');
    if(!mounted || !foreground || g!=generation){await request('stop');return;}
    sharing=true; lastSent=null; apply(result);
    await sendPosition(initial,g);
    if(!mounted || !sharing || g!=generation) return;
    gps=Timer.periodic(const Duration(seconds:5), (_) => acquire(g));
  }
  Future<void> acquire(int g) async {
    if(acquiring || !mounted || !sharing || !foreground || g!=generation) return;
    acquiring=true;
    try {
      final p=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.high,timeLimit:Duration(seconds:12)));
      await sendPosition(p,g);
    } catch(e){if(mounted && sharing && g==generation) setState(()=>error='GPS chưa cập nhật: $e');}
    finally{acquiring=false;}
  }
  Future<void> sendPosition(Position p,int g) async {
    if(!mounted || !sharing || !foreground || g!=generation || sending) return;
    if(lastSent!=null && DateTime.now().difference(lastSent!)<const Duration(seconds:3)) return;
    if(DateTime.now().difference(p.timestamp).abs()>const Duration(seconds:30)) return;
    sending=true; lastSent=DateTime.now();
    try {
      final result=await request('location',{'lat':p.latitude,'lon':p.longitude,'accuracy':p.accuracy});
      if(mounted && g==generation) apply(result);
    } catch(e){if(mounted && g==generation) setState(()=>error='Không gửi được GPS: $e');}
    finally{sending=false;}
  }
  Future<void> stopSharing() async {
    generation++; sharing=false; gps?.cancel(); gps=null;
    if(mounted) setState((){});
    if(room.isEmpty || token.isEmpty) return;
    try {final r=await request('stop'); if(mounted) apply(r);}
    catch(e){if(mounted) setState(()=>error='Chưa xác nhận dừng trên server; vị trí hết hạn sau 60 giây. $e');}
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    foreground=s==AppLifecycleState.resumed;
    // Inactive may be a system permission prompt; only stop when truly backgrounded.
    if(s==AppLifecycleState.paused || s==AppLifecycleState.hidden || s==AppLifecycleState.detached){if(sharing) unawaited(stopSharing());}
    if(foreground) unawaited(refresh());
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); ticker?.cancel(); generation++;
    gps?.cancel(); if(sharing && room.isNotEmpty) unawaited(request('stop').then<void>((_) {},onError:(Object _){}));
    name.dispose();group.dispose();code.dispose();itinerary.dispose();map.dispose();super.dispose();
  }
  Map<String,dynamic>? loc(Map<String,dynamic> m) {
    final l=m['loc']; if(l is! Map || m['sharing']!=true) return null;
    final age=DateTime.now().difference(lastSync ?? DateTime.now()).inMilliseconds/1000 + ((data?['now'] as num? ?? 0)-(l['at'] as num));
    if(age>60) return null; return Map<String,dynamic>.from(l);
  }
  LatLng point(Map<String,dynamic> l)=>LatLng((l['lat'] as num).toDouble(),(l['lon'] as num).toDouble());
  double? distance(Map<String,dynamic> m) {
    final a=loc(m); final leaders=members.where((x)=>x['id']==data?['leader']);
    if(a==null || leaders.isEmpty) return null; final b=loc(leaders.first);
    if(b==null) return null;
    return Geolocator.distanceBetween((a['lat'] as num).toDouble(),(a['lon'] as num).toDouble(),(b['lat'] as num).toDouble(),(b['lon'] as num).toDouble());
  }
  bool far(Map<String,dynamic> m) {
    final a=loc(m); final leaders=members.where((x)=>x['id']==data?['leader']);
    if(a==null || leaders.isEmpty || m['id']==data?['leader']) return false;
    final b=loc(leaders.first); if(b==null) return false;
    final now=(data?['now'] as num? ?? 0)+DateTime.now().difference(lastSync ?? DateTime.now()).inMilliseconds/1000;
    return now-(a['at'] as num)<15 && now-(b['at'] as num)<15 && (a['accuracy'] as num)<=100 && (b['accuracy'] as num)<=100 && (distance(m)??0)>(data?['threshold'] as num? ?? 500)+(a['accuracy'] as num)+(b['accuracy'] as num);
  }
  Widget input(TextEditingController c,String label,{int lines=1})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:c,maxLines:lines,decoration:InputDecoration(labelText:label)));
  @override
  Widget build(BuildContext context) {
    final located=members.where((m)=>loc(m)!=null).toList();
    return Scaffold(appBar:AppBar(title:const Text('Du lịch nhóm • Live GPS')),body:ListView(padding:const EdgeInsets.all(16),children:[
      Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:const Color(0xff087F70),borderRadius:BorderRadius.circular(20)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.groups,color:Colors.white,size:36),SizedBox(height:8),Text('Cùng đi, không lạc nhau',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)),Text('Chia sẻ GPS thật khi bạn đồng ý • Đồng bộ nhóm 3 giây • GPS 5 giây',style:TextStyle(color:Colors.white70))])),
      const SizedBox(height:16),
      if(error.isNotEmpty) Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(error,style:const TextStyle(color:Colors.red)))),
      if(busy) const LinearProgressIndicator(),
      if(data==null)...[
        input(name,'Tên hiển thị của bạn'),
        if(widget.trips.isNotEmpty) ...[const Text('Chọn lịch trình đã tạo:'),Wrap(spacing:8,children:widget.trips.map((t)=>ActionChip(label:Text(t['name']??'Lịch trình'),onPressed:()=>setState(()=>selectTrip(t)))).toList()),const SizedBox(height:12)],
        input(group,'Tên chuyến đi nhóm'),input(itinerary,'Lịch trình chung',lines:4),
        FilledButton.icon(onPressed:busy?null:()=>run(()=>enter(true)),icon:const Icon(Icons.group_add),label:const Text('Tạo chuyến đi nhóm')),
        const Divider(height:36),input(code,'Mã mời từ bạn bè'),
        OutlinedButton.icon(onPressed:busy?null:()=>run(()=>enter(false)),icon:const Icon(Icons.login),label:const Text('Tham gia nhóm')),
        const SizedBox(height:12),const Text('Cần kết nối server GPS chung. Mỗi người có phiên nhóm riêng, kể cả khi dùng tài khoản demo giống nhau.'),
      ] else ...[
        Text(data!['name'].toString(),style:Theme.of(context).textTheme.headlineSmall),
        ListTile(contentPadding:EdgeInsets.zero,title:Text('Mã mời: $room'),subtitle:Text(ended?'Đã kết thúc':active?'Đang diễn ra':'Chờ bắt đầu'),trailing:IconButton(tooltip:'Sao chép mã',icon:const Icon(Icons.copy),onPressed:()=>Clipboard.setData(ClipboardData(text:room)))),
        ExpansionTile(title:const Text('Lịch trình chung'),children:[Padding(padding:const EdgeInsets.all(12),child:Text(data!['itinerary'].toString()))]),
        if(leader && !active && !ended) FilledButton(onPressed:busy?null:()=>run(()=>action('start')),child:const Text('Bắt đầu hành trình')),
        if(leader && !ended) Row(children:[const Expanded(child:Text('Ngưỡng cảnh báo')),DropdownButton<int>(value:(data!['threshold'] as num).toInt(),items:[100,300,500,1000,5000].map((v)=>DropdownMenuItem(value:v,child:Text('$v m'))).toList(),onChanged:busy?null:(v){if(v!=null) run(()=>action('threshold',{'threshold':v}));})]),
        if(active) FilledButton.icon(onPressed:sharing?()=>unawaited(stopSharing()):busy?null:()=>run(startSharing),icon:Icon(sharing?Icons.location_off:Icons.my_location),label:Text(sharing?'Dừng chia sẻ vị trí':'Bật chia sẻ GPS của tôi')),
        const SizedBox(height:12),
        SizedBox(height:330,child:ClipRRect(borderRadius:BorderRadius.circular(18),child:FlutterMap(mapController:map,options:MapOptions(initialCenter:located.isEmpty?const LatLng(10.7769,106.7009):point(loc(located.first)!),initialZoom:located.isEmpty?12:15,onMapReady:(){mapReady=true;}),children:[
          TileLayer(urlTemplate:'https://tile.openstreetmap.org/{z}/{x}/{y}.png',userAgentPackageName:'com.example.swr'),
          MarkerLayer(markers:located.map((m)=>Marker(point:point(loc(m)!),width:100,height:55,child:Column(children:[Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:3),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(8)),child:Text(m['name'].toString(),overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12))),Icon(Icons.location_pin,size:29,color:far(m)?Colors.red:m['id']==me?Colors.blue:Colors.green)]))).toList()),
          RichAttributionWidget(attributions:[TextSourceAttribution('© OpenStreetMap contributors')]),
        ]))),
        const Align(alignment:Alignment.centerRight,child:Text('© OpenStreetMap contributors',style:TextStyle(fontSize:11))),
        if(located.isEmpty) const Padding(padding:EdgeInsets.all(8),child:Text('Chưa có vị trí được chia sẻ. Bản đồ đang ở vị trí mặc định, không phải GPS của thành viên.')),
        Text('Thành viên (${members.length})',style:Theme.of(context).textTheme.titleLarge),
        for(final m in members) Card(child:ListTile(
          leading:Icon(Icons.person_pin_circle,color:far(m)?Colors.red:const Color(0xff087F70)),
          title:Text('${m['name']}${m['id']==me?' (Bạn)':''}${m['id']==data!['leader']?' • Trưởng nhóm':''}'),
          subtitle:Text(loc(m)==null?(m['sharing']==true?'Đang chờ GPS / mất tín hiệu':'Không chia sẻ vị trí'):'Cách trưởng nhóm: ${distance(m)?.round().toString()??'—'} m • GPS ±${(loc(m)!['accuracy'] as num).round()} m\n${DateTime.now().difference(lastSync??DateTime.now()).inSeconds+((data!['now'] as num)-(loc(m)!['at'] as num)).round()} giây trước${far(m)?' • Xa nhóm':''}'),
          trailing:loc(m)==null?null:IconButton(icon:const Icon(Icons.my_location),tooltip:'Xem vị trí trên bản đồ',onPressed:(){final l=loc(m);if(mapReady && l!=null) map.move(point(l),16);}),
        )),
        for(final m in members.where(far)) Card(color:Colors.red.shade50,child:ListTile(leading:const Icon(Icons.warning,color:Colors.red),title:Text('${m['name']} đang ở xa trưởng nhóm'),subtitle:Text('Khoảng cách ${distance(m)?.round()} m. Hãy liên hệ để kiểm tra.'))),
        const SizedBox(height:12),
        if(leader && !ended) OutlinedButton(onPressed:busy?null:()=>run(()async{await stopSharing();await action('end');}),child:const Text('Kết thúc chuyến đi')),
        OutlinedButton(onPressed:busy?null:()=>run(()async{await stopSharing();await request('leave');ticker?.cancel();if(mounted)setState((){data=null;room='';token='';mapReady=false;map=MapController();});}),child:Text(ended?'Đóng nhóm':leader?'Rời nhóm (kết thúc nhóm)':'Rời nhóm')),
      ],
    ]));
  }
}
