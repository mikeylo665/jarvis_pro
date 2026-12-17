import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torch_light/torch_light.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main(){ runApp(const JarvisApp()); }
class JarvisApp extends StatelessWidget{
  const JarvisApp({super.key});
  @override Widget build(BuildContext c){ return MaterialApp(debugShowCheckedModeBanner:false, theme:ThemeData.dark().copyWith(scaffoldBackgroundColor:const Color(0xFF020A14)), home:const JarvisHome()); }
}
class JarvisHome extends StatefulWidget{ const JarvisHome({super.key}); @override State<JarvisHome> createState()=>_JState(); }
class _JState extends State<JarvisHome> with SingleTickerProviderStateMixin{
  final stt.SpeechToText _speech=stt.SpeechToText();
  final FlutterTts _tts=FlutterTts();
  final FlutterLocalNotificationsPlugin _notif=FlutterLocalNotificationsPlugin();
  bool _list=false; bool _always=false;
  String _last="Esperando orden..."; String _resp="JARVIS PRO en línea. Di Hey Jarvis.";
  List<String> _rem=[];
  Map<String,String> _contacts={"mama":"5512345678","papa":"5512345678"};
  late AnimationController _pulse;
  @override void initState(){ super.initState(); _pulse=AnimationController(vsync:this,duration:const Duration(seconds:2))..repeat(reverse:true); _tts.setLanguage("es-MX"); _tts.setSpeechRate(0.55); _load(); _initNotif(); }
  Future<void> _initNotif() async{ const a=AndroidInitializationSettings('@mipmap/ic_launcher'); await _notif.initialize(const InitializationSettings(android:a)); }
  Future<void> _load() async{ final p=await SharedPreferences.getInstance(); setState(()=>_rem=p.getStringList('reminders')??[]); }
  Future<void> _speak(String t) async{ setState(()=>_resp=t); await _tts.speak(t); }
  Future<void> _startAlways() async{ bool ok=await _speech.initialize(); if(!ok) return; setState(()=>_always=true); await _speak("Modo Hey Jarvis activado."); _loop(); }
  Future<void> _loop() async{ if(!_always) return; await _speech.listen(localeId:"es_MX", onResult:(r) async{ if(r.finalResult){ String txt=r.recognizedWords.toLowerCase(); if(txt.contains("jarvis")){ await _speak("Dígame, señor."); await Future.delayed(const Duration(milliseconds:800)); await _speech.listen(localeId:"es_MX", onResult:(r2){ if(r2.finalResult) _cmd(r2.recognizedWords.toLowerCase()); }); } else _loop(); } }); }
  Future<void> _once() async{ bool ok=await _speech.initialize(); if(!ok) return; setState(()=>_list=true); await _speech.listen(localeId:"es_MX", onResult:(r){ if(r.finalResult) _cmd(r.recognizedWords.toLowerCase()); }); }
  void _cmd(String cmd) async{ setState((){_last=cmd; _list=false;}); await _speech.stop();
    if(cmd.contains("hora")){ await _speak("Son las ${DateFormat('hh:mm a').format(DateTime.now())}, señor."); }
    else if(cmd.contains("linterna") && cmd.contains("enciende")){ await TorchLight.enableTorch(); await _speak("Linterna encendida."); }
    else if(cmd.contains("linterna") && cmd.contains("apaga")){ await TorchLight.disableTorch(); await _speak("Linterna apagada."); }
    else if(cmd.contains("brillo") && cmd.contains("sube")){ await ScreenBrightness().setScreenBrightness(1.0); await _speak("Brillo al máximo."); }
    else if(cmd.contains("brillo") && cmd.contains("baja")){ await ScreenBrightness().setScreenBrightness(0.2); await _speak("Brillo bajo."); }
    else if(cmd.contains("música") || cmd.contains("musica") || cmd.contains("spotify")){ await _speak("Abriendo Spotify."); await launchUrl(Uri.parse("https://open.spotify.com"), mode:LaunchMode.externalApplication); }
    else if(cmd.contains("alarma") || cmd.contains("despiertame")){ DateTime t=DateTime.now().add(const Duration(minutes:10)); await _speak("Alarma puesta en 10 minutos."); const d=AndroidNotificationDetails('jarvis_alarm','Alarmas',importance:Importance.max,priority:Priority.high); await _notif.schedule(DateTime.now().millisecondsSinceEpoch~/1000,"Alarma JARVIS","Hora de despertar, señor.",t,const NotificationDetails(android:d),androidScheduleMode:AndroidScheduleMode.exactAllowWhileIdle); }
    else if(cmd.contains("abre whatsapp")){ await _speak("Abriendo WhatsApp."); await launchUrl(Uri.parse("https://wa.me/"), mode:LaunchMode.externalApplication); }
    else if(cmd.contains("abre youtube")){ await _speak("Abriendo YouTube."); await launchUrl(Uri.parse("https://www.youtube.com"), mode:LaunchMode.externalApplication); }
    else if(cmd.contains("llama")){ String? f; for(var k in _contacts.keys){ if(cmd.contains(k)) f=k; } if(f==null){ await _speak("¿A quién llamo? Diga llama a mamá."); } else { await _speak("Llamando a $f."); await launchUrl(Uri.parse("tel:${_contacts[f]}")); } }
    else if(cmd.contains("recuerda")){ String clean=cmd.replaceAll("recuerda","").trim(); final p=await SharedPreferences.getInstance(); _rem.add(clean); await p.setStringList('reminders',_rem); setState((){}); await _speak("Recordatorio guardado: $clean"); }
    else if(cmd.contains("descansa")){ setState(()=>_always=false); await _speech.cancel(); await _speak("Descansando, señor."); return; }
    else { await _speak("Comando recibido: $cmd"); }
    if(_always){ await Future.delayed(const Duration(seconds:1)); _loop(); }
  }
  @override void dispose(){ _pulse.dispose(); _speech.cancel(); super.dispose(); }
  @override Widget build(BuildContext c){ return Scaffold(body:SafeArea(child:Column(children:[
    const SizedBox(height:16), const Text("J.A.R.V.I.S  PRO", style:TextStyle(fontSize:26,letterSpacing:6,color:Colors.cyanAccent,fontWeight:FontWeight.bold)),
    Text(_always?"HEY JARVIS: ACTIVO":"HEY JARVIS: INACTIVO", style:TextStyle(color:_always?Colors.greenAccent:Colors.white54)),
    const SizedBox(height:20),
    AnimatedBuilder(animation:_pulse, builder:(ctx,ch)=>Container(width:180+(_pulse.value*15),height:180+(_pulse.value*15),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:Colors.cyanAccent,width:2),boxShadow:[BoxShadow(color:Colors.cyan.withOpacity(0.4),blurRadius:30)]),child:Center(child:Container(width:105,height:105,decoration:const BoxDecoration(shape:BoxShape.circle,color:Color(0xFF0A2A3A)),child:Icon(_list||_always?Icons.mic:Icons.mic_none,size:48,color:Colors.cyanAccent))))),
    const SizedBox(height:14), Text("USTED: $_last", textAlign:TextAlign.center, style:const TextStyle(color:Colors.white70)),
    Padding(padding:const EdgeInsets.all(20), child:Text(_resp, textAlign:TextAlign.center, style:const TextStyle(fontSize:15))),
    const Spacer(),
    Padding(padding:const EdgeInsets.symmetric(horizontal:20,vertical:4), child:SizedBox(width:double.infinity,height:50,child:ElevatedButton.icon(onPressed:_always?null:_startAlways, icon:const Icon(Icons.hearing), label:Text(_always?"HEY JARVIS ACTIVO":"ACTIVAR HEY JARVIS"), style:ElevatedButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black)))),
    Padding(padding:const EdgeInsets.fromLTRB(20,0,20,20), child:SizedBox(width:double.infinity,height:58,child:ElevatedButton.icon(onPressed:_list?null:_once, icon:const Icon(Icons.graphic_eq), label:Text(_list?"ESCUCHANDO...":"HABLAR UNA VEZ"), style:ElevatedButton.styleFrom(backgroundColor:Colors.cyanAccent,foregroundColor:Colors.black)))),
  ]))); }
}
