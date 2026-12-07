import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../models/complaint_models.dart';
class FeedbackScreen extends StatefulWidget{const FeedbackScreen({super.key,required this.complaint});final ComplaintItem complaint;@override State<FeedbackScreen> createState()=>_FeedbackScreenState();}
class _FeedbackScreenState extends State<FeedbackScreen>{int rating=0;String resolved='Yes';final comment=TextEditingController();@override void dispose(){comment.dispose();super.dispose();}
@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Share Feedback')),body:ListView(padding:AppSpacing.screenPadding,children:[
Text('How was the resolution?',style:Theme.of(context).textTheme.titleLarge?.copyWith(color:AppColors.navy,fontWeight:FontWeight.w800)),const SizedBox(height:8),Text(widget.complaint.id,style:const TextStyle(color:AppColors.secondaryGrey)),const SizedBox(height:22),const Text('Rate your experience',style:TextStyle(fontWeight:FontWeight.w700)),
Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(5,(i)=>IconButton(onPressed:()=>setState(()=>rating=i+1),icon:Icon(i<rating?Icons.star_rounded:Icons.star_outline_rounded,size:38,color:AppColors.amber)))),
const SizedBox(height:16),const Text('Was your problem resolved?',style:TextStyle(fontWeight:FontWeight.w700)),...['Yes','Partially','No'].map((v)=>RadioListTile<String>(contentPadding:EdgeInsets.zero,value:v,groupValue:resolved,onChanged:(x)=>setState(()=>resolved=x!),title:Text(v))),
const SizedBox(height:12),TextField(controller:comment,maxLines:4,decoration:const InputDecoration(labelText:'Additional feedback (optional)',alignLabelWithHint:true,border:OutlineInputBorder())),const SizedBox(height:22),
FilledButton(onPressed:(){if(rating==0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Please select a star rating.')));return;}ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Thank you. Feedback saved locally.')));Navigator.pop(context);},child:const Text('Submit Feedback'))
]));}
