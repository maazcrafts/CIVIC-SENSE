import 'package:flutter/material.dart';
void main()=>runApp(const CivicSenseApp());
class CivicSenseApp extends StatelessWidget{
 const CivicSenseApp({super.key});
 @override Widget build(BuildContext context){
  const navy=Color(0xFF101D35);const teal=Color(0xFF147D83);
  return MaterialApp(title:'CIVIC SENSE',debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:teal),scaffoldBackgroundColor:const Color(0xFFF2F5F4),appBarTheme:const AppBarTheme(backgroundColor:navy,foregroundColor:Colors.white),useMaterial3:true),home:const CitizenHomePage());
 }
}
class CitizenHomePage extends StatelessWidget{
 const CitizenHomePage({super.key});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('CIVIC SENSE')),body:Padding(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Your city. Your voice.',style:TextStyle(fontSize:28,fontWeight:FontWeight.bold)),const SizedBox(height:8),const Text('Report civic issues and follow their progress.'),const SizedBox(height:28),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Report form is the next implementation step.'))),icon:const Icon(Icons.add_location_alt),label:const Text('Report an issue'))),const SizedBox(height:16),const Card(child:ListTile(leading:Icon(Icons.track_changes),title:Text('Track a complaint'),subtitle:Text('Submitted reports will appear here.')))])));
 }
}
