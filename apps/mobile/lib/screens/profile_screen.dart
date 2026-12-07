import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../main.dart' show LoginScreen;
import '../services/auth_service.dart';
import '../widgets/civic_card.dart';
import 'profile_tools_screens.dart';
class ProfileScreen extends StatefulWidget {
 const ProfileScreen({super.key,this.initialProfile}); final Map<String,dynamic>? initialProfile;
 @override State<ProfileScreen> createState()=>_ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen>{
 bool _busy=false;
 @override Widget build(BuildContext context){
 final n=(widget.initialProfile?['full_name'] as String?)?.trim(),e=(widget.initialProfile?['email'] as String?)?.trim();
 final name=n?.isNotEmpty==true?n!:(AuthService.currentUserDisplayName??'Citizen Member'),email=e?.isNotEmpty==true?e!:(AuthService.currentUserEmail??'citizen@civicconnect.gov');
 return SafeArea(child:SingleChildScrollView(padding:AppSpacing.screenPadding,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('Profile',style:AppTextStyles.displayTitle),const SizedBox(height:6),const Text('Your account and civic activity',style:AppTextStyles.subtitle),const SizedBox(height:20),
 CivicCard(child:Row(children:[const CircleAvatar(radius:30,backgroundColor:AppColors.lightBlueGrey,child:Icon(Icons.person_rounded,size:32,color:AppColors.teal)),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(name,style:AppTextStyles.sectionTitle),Text(email,style:AppTextStyles.caption,overflow:TextOverflow.ellipsis),const Text('CivicConnect Citizen',style:TextStyle(color:AppColors.teal,fontSize:12,fontWeight:FontWeight.w700))]))])),
 const SizedBox(height:18),CivicCard(padding:EdgeInsets.zero,child:Column(children:[
 _tile(context,Icons.edit_outlined,'Edit Profile','Update personal information',EditProfileScreen(name:name,email:email)),
 const Divider(height:1),_tile(context,Icons.settings_outlined,'Settings','Language, privacy and preferences',const CivicSettingsScreen()),
 const Divider(height:1),_tile(context,Icons.notifications_outlined,'Notification Preferences','Manage local alerts',const CivicSettingsScreen()),
 const Divider(height:1),_tile(context,Icons.privacy_tip_outlined,'Privacy information','Local prototype data',const CivicInfoScreen(title:'Privacy',message:'This prototype keeps report and preference changes in local app state. No complaint is sent to a municipal server.')),
 const Divider(height:1),_tile(context,Icons.help_outline,'Help and Support','Support information',const CivicInfoScreen(title:'Help and Support',message:'For urgent safety concerns, contact your local municipal helpline or emergency services.')),
 const Divider(height:1),_tile(context,Icons.info_outline,'About CivicConnect','Smart civic reporting prototype',const CivicInfoScreen(title:'About CivicConnect',message:'CivicConnect helps citizens report and follow civic issues.')),
 ])),
 const SizedBox(height:22),SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:_busy?null:()async{setState(()=>_busy=true);try{await AuthService.signOut();if(!context.mounted)return;Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder:(_)=>const LoginScreen()),(_)=>false);}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not complete logout. Please retry.')));}finally{if(mounted)setState(()=>_busy=false);}},icon:const Icon(Icons.logout),label:Text(_busy?'Signing out…':'Log Out'))),const SizedBox(height:24)
 ])));
 }
 Widget _tile(BuildContext c,IconData icon,String title,String sub,Widget page)=>ListTile(leading:Icon(icon,color:AppColors.teal),title:Text(title,style:AppTextStyles.bodyMedium),subtitle:Text(sub,style:AppTextStyles.caption),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>page)));
}