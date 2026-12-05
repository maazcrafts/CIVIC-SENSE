import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/civic_card.dart';
class EditProfileScreen extends StatefulWidget{
 const EditProfileScreen({super.key,required this.name,required this.email});final String name,email;
 @override State<EditProfileScreen> createState()=>_EditProfileScreenState();
}
class _EditProfileScreenState extends State<EditProfileScreen>{
 final _key=GlobalKey<FormState>();late final _name=TextEditingController(text:widget.name);late final _email=TextEditingController(text:widget.email);final _phone=TextEditingController(text:'+91 98765 43210');
 @override void dispose(){_name.dispose();_email.dispose();_phone.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Edit Profile')),body:Form(key:_key,child:ListView(padding:AppSpacing.screenPadding,children:[
 const CircleAvatar(radius:36,backgroundColor:AppColors.lightBlueGrey,child:Icon(Icons.person,size:40,color:AppColors.teal)),const SizedBox(height:22),
 _field('Full name',_name,(v)=>v==null||v.trim().isEmpty?'Enter your name':null),_field('Email address',_email,(v)=>v==null||!v.contains('@')?'Enter a valid email':null),_field('Mobile number',_phone,(v)=>v==null||v.replaceAll(RegExp(r'\D'),'').length<10?'Enter a valid mobile number':null),
 const SizedBox(height:18),FilledButton(onPressed:(){if(!_key.currentState!.validate())return;ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Profile changes saved for this session.')));Navigator.pop(context);},child:const Text('Save Changes')),const SizedBox(height:10),const Text('Changes are local to this UI prototype.',style:TextStyle(color:AppColors.secondaryGrey,fontSize:12))
 ])));
 Widget _field(String label,TextEditingController c,String? Function(String?) validate)=>Padding(padding:const EdgeInsets.only(bottom:15),child:TextFormField(controller:c,validator:validate,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder())));
}
class CivicSettingsScreen extends StatefulWidget{const CivicSettingsScreen({super.key});@override State<CivicSettingsScreen> createState()=>_CivicSettingsScreenState();}
class _CivicSettingsScreenState extends State<CivicSettingsScreen>{
 String language='English';bool push=true,email=true,sms=false;
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Settings')),body:ListView(padding:AppSpacing.screenPadding,children:[
 CivicCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('Language',style:TextStyle(fontWeight:FontWeight.w700)),DropdownButtonFormField<String>(value:language,items:['English','Hindi','Marathi'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>language=v??language)),
 const SizedBox(height:12),const Text('Notification preferences',style:TextStyle(fontWeight:FontWeight.w700)),
 SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Push notifications'),value:push,onChanged:(v)=>setState(()=>push=v)),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Email updates'),value:email,onChanged:(v)=>setState(()=>email=v)),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('SMS updates'),value:sms,onChanged:(v)=>setState(()=>sms=v))
 ])),const SizedBox(height:14),CivicCard(child:Column(children:[
 ListTile(title:const Text('Privacy settings'),leading:const Icon(Icons.lock_outline,color:AppColors.teal),onTap:()=>_info('Privacy settings','Your prototype data stays on this device.')),
 const Divider(),ListTile(title:const Text('Terms and conditions'),leading:const Icon(Icons.description_outlined,color:AppColors.teal),onTap:()=>_info('Terms and conditions','Terms will be published with the production service.')),
 const Divider(),ListTile(title:const Text('Help and support'),leading:const Icon(Icons.support_agent,color:AppColors.teal),onTap:()=>_info('Help and support','Contact your local municipal support channel for assistance.'))
 ])),const SizedBox(height:14),FilledButton(onPressed:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Preferences saved for this session.'))),child:const Text('Save Preferences'))
 ]));
 void _info(String t,String m)=>showDialog<void>(context:context,builder:(_)=>AlertDialog(title:Text(t),content:Text(m),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('OK'))]));
}
class CivicInfoScreen extends StatelessWidget{const CivicInfoScreen({super.key,required this.title,required this.message});final String title,message;@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(title)),body:Padding(padding:AppSpacing.screenPadding,child:Text(message,style:const TextStyle(color:AppColors.charcoal,height:1.5))));}
