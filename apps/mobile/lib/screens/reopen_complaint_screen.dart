import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../models/complaint_models.dart';
class ReopenComplaintScreen extends StatefulWidget{const ReopenComplaintScreen({super.key,required this.complaint});final ComplaintItem complaint;@override State<ReopenComplaintScreen> createState()=>_ReopenComplaintScreenState();}
class _ReopenComplaintScreenState extends State<ReopenComplaintScreen>{final keyForm=GlobalKey<FormState>();String? reason;final details=TextEditingController();@override void dispose(){details.dispose();super.dispose();}
@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Reopen Complaint')),body:Form(key:keyForm,child:ListView(padding:AppSpacing.screenPadding,children:[
Text('Request another review',style:Theme.of(context).textTheme.titleLarge?.copyWith(color:AppColors.navy,fontWeight:FontWeight.w800)),const SizedBox(height:8),Text('Complaint: '+widget.complaint.id,style:const TextStyle(color:AppColors.secondaryGrey)),const SizedBox(height:20),
DropdownButtonFormField<String>(decoration:const InputDecoration(labelText:'Reason for reopening',border:OutlineInputBorder()),items:['Issue is not resolved','Issue has returned','Resolution quality is insufficient','Other'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>reason=v,validator:(v)=>v==null?'Select a reason':null),
const SizedBox(height:16),TextFormField(controller:details,maxLines:5,decoration:const InputDecoration(labelText:'Additional description',alignLabelWithHint:true,border:OutlineInputBorder()),validator:(v)=>v==null||v.trim().isEmpty?'Please explain why the issue needs attention':null),
const SizedBox(height:16),OutlinedButton.icon(onPressed:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Photo attachment is available in the report photo flow.'))),icon:const Icon(Icons.add_a_photo_outlined),label:const Text('Add new photograph')),
const SizedBox(height:22),FilledButton(onPressed:(){if(!keyForm.currentState!.validate())return;ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Reopen request saved locally.')));Navigator.pop(context);},child:const Text('Submit Reopen Request')),
const SizedBox(height:10),const Text('This prototype request is not sent to a municipal department.',style:TextStyle(color:AppColors.secondaryGrey,fontSize:12))
])));
}
