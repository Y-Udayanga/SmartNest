// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';
import '../services/locale_service.dart';

/// Instant, in-memory trilingual dictionary for all visible UI elements in SmartNest.
///
/// Translates phrases dynamically with O(1) performance as soon as the locale changes.
class AppStrings {
  AppStrings._();

  static String tr(String text, [BuildContext? context]) {
    if (text.isEmpty) return text;
    final code = LocaleService.instance.currentLocale.languageCode;
    if (code == 'si') {
      return _sinhala[text] ?? _sinhala[text.trim()] ?? _translateDynamic(text, _sinhala) ?? text;
    } else if (code == 'ta') {
      return _tamil[text] ?? _tamil[text.trim()] ?? _translateDynamic(text, _tamil) ?? text;
    }
    return text;
  }

  static String? _translateDynamic(String text, Map<String, String> dict) {
    // Check greeting pattern "Good Morning, <Name>!"
    final greetingMatch = RegExp(r'^(Good\s+(?:Morning|Afternoon|Evening)),\s*(.*?)(!.*)?$', caseSensitive: false).firstMatch(text);
    if (greetingMatch != null) {
      final greet = greetingMatch.group(1)!;
      final name = greetingMatch.group(2)!;
      final punctuation = greetingMatch.group(3) ?? '!';
      final translatedGreet = dict[greet] ?? greet;
      return '$translatedGreet, $name$punctuation';
    }

    // Check age pattern "<N> yrs • <Class> • Teacher: <Teacher>"
    final childMetaMatch = RegExp(r'^(\d+)\s*yrs\s*•\s*(.*?)\s*•\s*Teacher:\s*(.*)$').firstMatch(text);
    if (childMetaMatch != null) {
      final age = childMetaMatch.group(1)!;
      final cls = childMetaMatch.group(2)!;
      final teacher = childMetaMatch.group(3)!;
      if (dict == _sinhala) {
        return 'වසර $age • $cls • ගුරුතුමිය: $teacher';
      } else {
        return '$age வயது • $cls • ஆசிரியர்: $teacher';
      }
    }

    return null;
  }

  // --- Sinhala (සිංහල) Translations ---
  static final Map<String, String> _sinhala = {
    // Auth & Onboarding
    'SmartNest Portal': 'ස්මාර්ට්නෙස්ට් පද්ධතිය',
    'Revisit Onboarding Tour': 'මඟපෙන්වීමේ චාරිකාව නරඹන්න',
    'Welcome Back!': 'නැවත සාදරයෙන් පිළිගනිමු!',
    'Sign in to continue your SmartNest journey.': 'ඔබේ ස්මාර්ට්නෙස්ට් ගමන දිගටම කරගෙන යාමට පුරනය වන්න.',
    'Parent': 'දෙමාපියන්',
    'Teacher': 'ගුරුතුමිය',
    'Admin': 'පරිපාලක',
    'Family & Child': 'පවුල සහ දරුවා',
    'Educator & Class': 'අධ්‍යාපන සහ පන්ති',
    'Email Address': 'විද්‍යුත් තැපැල් ලිපිනය',
    'Please enter your email address': 'කරුණාකර ඔබගේ විද්‍යුත් තැපැල් ලිපිනය ඇතුළත් කරන්න',
    'Enter your email address': 'ඔබගේ විද්‍යුත් තැපැල් ලිපිනය ඇතුළත් කරන්න',
    'Password': 'මුරපදය',
    'Enter your password': 'ඔබේ මුරපදය ඇතුළත් කරන්න',
    'Forgot Password?': 'මුරපදය අමතකද?',
    'Sign In': 'ඇතුල් වන්න',
    'Don\'t have an account?': 'ගිණුමක් නැද්ද?',
    'Create Account': 'ගිණුමක් සාදන්න',
    'Already have an account?': 'දැනටමත් ගිණුමක් තිබේද?',
    'Join SmartNest': 'ස්මාර්ට්නෙස්ට් හා එක්වන්න',
    'SmartNest Family': 'ස්මාර්ට්නෙස්ට් පවුල',
    'Select your account type:': 'ඔබගේ ගිණුම් වර්ගය තෝරන්න:',
    'Full Name': 'සම්පූර්ණ නම',
    'Phone Number': 'දුරකථන අංකය',
    'Confirm Password': 'මුරපදය තහවුරු කරන්න',
    'By signing in, you agree to SmartNest\'s Terms of Service and Privacy Policy.':
        'පුරනය වීමෙන්, ඔබ ස්මාර්ට්නෙස්ට් සේවා කොන්දේසි සහ රහස්‍යතා ප්‍රතිපත්තියට එකඟ වේ.',
    'Let\'s begin a wonderful learning journey together!': 'අපි එක්ව සුන්දර ඉගෙනුම් ගමනක් අරඹමු!',
    'Requested User Role *': 'අවශ්‍ය පරිශීලක භූමිකාව *',
    'Personal Information': 'පුද්ගලික තොරතුරු',
    'Full Name *': 'සම්පූර්ණ නම *',
    'Email Address *': 'විද්‍යුත් තැපැල් ලිපිනය *',
    'Phone Number *': 'දුරකථන අංකය *',
    'Child Details (Parent Account)': 'දරුවාගේ විස්තර (දෙමාපිය ගිණුම)',
    'Child\'s Full Name *': 'දරුවාගේ සම්පූර්ණ නම *',
    'Classroom & School (Teacher Account)': 'පන්ති කාමරය සහ පාසල (ගුරු ගිණුම)',
    'School or Invitation Code *': 'පාසල හෝ ආරාධනා කේතය *',
    'Security & Password': 'ආරක්ෂාව සහ මුරපදය',
    'Password *': 'මුරපදය *',
    'Confirm Password *': 'මුරපදය තහවුරු කරන්න *',
    'Password Requirements': 'මුරපද අවශ්‍යතා',
    '0 / 4 satisfied': '0 / 4 සපුරා ඇත',
    '1 / 4 satisfied': '1 / 4 සපුරා ඇත',
    '2 / 4 satisfied': '2 / 4 සපුරා ඇත',
    '3 / 4 satisfied': '3 / 4 සපුරා ඇත',
    '4 / 4 satisfied': '4 / 4 සපුරා ඇත',
    'At least 8 characters': 'අවම වශයෙන් අක්ෂර 8ක්',
    'At least one letter': 'අවම වශයෙන් එක් අකුරක්',
    'At least one number': 'අවම වශයෙන් එක් අංකයක්',
    'Password and confirmation match': 'මුරපද දෙක එකිනෙක ගැළපේ',
    'Terms & Privacy': 'කොන්දේසි සහ රහස්‍යතාව',
    'I have read and agree to SmartNest\'s Terms of Service and Privacy Policy *':
        'මම ස්මාර්ට්නෙස්ට් සේවා කොන්දේසි සහ රහස්‍යතා ප්‍රතිපත්තිය කියවා එකඟ වෙමි *',
    'Explore Roles & Capabilities': 'භූමිකාවන් සහ හැකියාවන් ගවේෂණය කරන්න',
    'Review permissions and role capabilities': 'අවසර සහ භූමිකාවේ හැකියාවන් සමාලෝචනය කරන්න',
    'Version 1.0.0 • SmartNest': 'අනුවාදය 1.0.0 • ස්මාර්ට්නෙස්ට්',
    'Sunflower Garden Preschool': 'සන්ෆ්ලවර් ගාර්ඩන් පෙරපාසල',
    'SmartNest Preschool': 'ස්මාර්ට්නෙස්ට් පෙරපාසල',
    'Cheerful ☀️': 'ප්‍රීතිමත් ☀️',
    'Not recorded': 'වාර්තා වී නැත',
    '36.6 °C Normal': '36.6 °C සාමාන්‍ය',
    'Nursery record': 'පෙරපාසල් වාර්තාව',

    // Headers & Greetings
    'Good Morning': 'සුබ උදෑසනක්',
    'Good Afternoon': 'සුබ දහවලක්',
    'Good Evening': 'සුබ සන්ධ්‍යාවක්',
    'Parent Dashboard': 'දෙමාපිය පුවරුව',
    'Teacher Dashboard': 'ගුරු පුවරුව',
    'Admin Dashboard': 'පරිපාලන පුවරුව',
    'User Profile': 'පරිශීලක පැතිකඩ',
    'Preschool Management': 'පෙරපාසල් කළමනාකරණය',
    'Preschool': 'පෙරපාසල',

    // Parent Dashboard
    'Switch': 'මාරු කරන්න',
    'Present Today': 'අද පැමිණ ඇත',
    'Attendance': 'පැමිණීම',
    'Not recorded today': 'අද වාර්තා වී නැත',
    'Attendance • Not recorded': 'පැමිණීම • වාර්තා වී නැත',
    'Opens when the nursery publishes today\'s record.': 'පෙරපාසල අද වාර්තාව ප්‍රකාශයට පත් කළ විට විවෘත වේ.',
    'Checked in at': 'පැමිණි වේලාව:',
    'No check-in time recorded': 'පැමිණි වේලාවක් වාර්තා වී නැත',
    'Today\'s Status': 'අද දින තත්ත්වය',
    'Today’s Overview': 'අද දින දළ විශ්ලේෂණය',
    'Real-time summary of child\'s preschool day': 'දරුවාගේ පෙරපාසල් දිනයේ සජීවී සාරාංශය',
    'Real-time summary of preschool day': 'පෙරපාසල් දිනයේ සජීවී සාරාංශය',
    'Quick Actions': 'ක්ෂණික ක්‍රියා',
    'Teacher\'s Observations': 'ගුරු නිරීක්ෂණ',
    'Teacher Update': 'ගුරු පණිවිඩ',
    'Daily Activities': 'දෛනික ක්‍රියාකාරකම්',
    'Today\'s Activity Timeline': 'අද දින ක්‍රියාකාරකම් කාලරාමුව',
    'View All Activities': 'සියලු ක්‍රියාකාරකම් බලන්න',
    'View All Activities & Observations': 'සියලු ක්‍රියාකාරකම් සහ නිරීක්ෂණ බලන්න',
    'Preschool Events': 'පෙරපාසල් උත්සව',
    'Meals & Diet': 'ආහාර සහ පෝෂණය',
    'Home Play': 'නිවසේ සෙල්ලම්',
    'Events & Trips': 'උත්සව සහ චාරිකා',
    'Fees & Invoices': 'ගාස්තු සහ ඉන්වොයිසි',
    'Child Summary': 'දරුවාගේ සාරාංශය',
    'Class Teacher': 'පන්ති භාර ගුරුතුමිය',
    'No teacher note has been published today.': 'අද දින ගුරු සටහනක් ප්‍රකාශයට පත් කර නොමැත.',
    'Send appreciation:': 'අගය කිරීමක් යවන්න:',
    'Loved it': 'ඉතා ප්‍රිය කළා',
    'Thank you': 'ස්තූතියි',
    'Warm wishes': 'සුභ පැතුම්',
    'Today\'s Mood': 'අද මනෝභාවය',
    'Hydration': 'ජලය පානය',
    'Nap Time': 'විවේක කාලය',
    'Learning': 'ඉගෙනුම',
    'SmartNest AI Insight': 'ස්මාර්ට්නෙස්ට් AI විදසුන්',
    'SmartNest AI Insight (Simulated)': 'ස්මාර්ට්නෙස්ට් AI විදසුන්',
    'Generate response': 'පිළිතුරක් සාදන්න',
    'Save to Favorites': 'ප්‍රියතමයන්ට එක් කරන්න',
    'Suggestions are created from the current context and are ready for your review.':
        'වත්මන් තොරතුරු මත පදනම්ව යෝජනා සාදා ඇති අතර ඔබගේ සමාලෝචනයට සූදානම්ය.',

    // Navigation Tabs
    'Home': 'මුල් පිටුව',
    'Activities': 'ක්‍රියාකාරකම්',
    'Calendar': 'දින දර්ශනය',
    'Summary': 'සාරාංශය',
    'Profile': 'පැතිකඩ',
    'Students': 'සිසුන්',
    'Staff': 'කාර්ය මණ්ඩලය',
    'Rooms': 'පන්ති කාමර',
    'Classrooms': 'පන්ති කාමර',
    'Plans': 'සැලසුම්',
    'Reports': 'වාර්තා',
    'Dashboard': 'පුවරුව',

    // Profile Screen & Settings
    'Preferences': 'මනාපයන්',
    'Push Notifications': 'තල්ලු දැනුම්දීම් (Push Notifications)',
    'Instant alerts on check-in, messages, and nursery updates': 'පැමිණීම, පණිවිඩ සහ පෙරපාසල් යාවත්කාලීන ක්ෂණිකව ලබා ගන්න',
    'Daily Activity Alerts': 'දෛනික ක්‍රියාකාරකම් දැනුම්දීම්',
    'Receive learning activity notifications': 'ඉගෙනුම් ක්‍රියාකාරකම් පිළිබඳ දැනුම්දීම් ලබා ගන්න',
    'Appearance': 'පෙනුම / තේමාව',
    'Language': 'භාෂාව',
    'System': 'පද්ධති',
    'Light': 'ආලෝකමත්',
    'Dark': 'අඳුරු',
    'Account Actions': 'ගිණුම් ක්‍රියාමාර්ග',
    'Edit Profile': 'පැතිකඩ සංස්කරණය',
    'Update your display name, phone, and avatar': 'ඔබගේ නම, දුරකථන අංකය සහ රූපය යාවත්කාලීන කරන්න',
    'Settings': 'සැකසීම්',
    'Appearance, notifications, and activity alerts': 'පෙනුම, දැනුම්දීම් සහ ක්‍රියාකාරකම් ඇඟවීම්',
    'View Role Information': 'භූමිකාවේ තොරතුරු බලන්න',
    'Review permissions and capabilities': 'අවසර සහ හැකියාවන් සමාලෝචනය කරන්න',
    'About SmartNest': 'ස්මාර්ට්නෙස්ට් ගැන',
    'Log Out': 'ඉවත් වන්න',
    'Logout': 'ඉවත් වන්න',
    'Return to Login': 'නැවත පුරනය වීමට යන්න',
    'View Profile': 'පැතිකඩ බලන්න',
    'Log Out of SmartNest?': 'ස්මාර්ට්නෙස්ට් ගිණුමෙන් ඉවත් වන්නද?',
    'Are you sure you want to log out of SmartNest?': 'ඔබට ස්මාර්ට්නෙස්ට් ගිණුමෙන් ඉවත් වීමට අවශ්‍ය බව සහතිකද?',
    'Cancel': 'අවලංගු කරන්න',

    // Teacher & Admin Dashboard Sections
    'Classroom Highlights': 'පන්ති කාමරයේ විශේෂ අවස්ථා',
    'Classroom Overview': 'පන්ති කාමර දළ විශ්ලේෂණය',
    'Details': 'විස්තර',
    'Total Students': 'මුළු සිසුන්',
    'Active Students': 'සක්‍රිය සිසුන්',
    'Active Teachers & Staff': 'සක්‍රිය ගුරුවරුන් සහ කාර්ය මණ්ඩලය',
    'Active Classrooms': 'සක්‍රිය පන්ති කාමර',
    'Planned Activities': 'සැලසුම් කළ ක්‍රියාකාරකම්',
    'Pending Observations': 'පොරොත්තුවේ ඇති නිරීක්ෂණ',
    'Attendance Overview': 'පැමිණීමේ දළ විශ්ලේෂණය',
    'Open Register': 'පැමිණීමේ ලේඛනය අරින්න',
    'Today\'s Schedule': 'අද කාලසටහන',
    'Daily Schedule': 'දෛනික කාලසටහන',
    'Manage': 'කළමනාකරණය',
    'Teacher Tasks for Today': 'අද දින ගුරු කාර්යයන්',
    'Pending': 'පොරොත්තුවේ',
    'Nursery Overview': 'පෙරපාසල් දළ විශ්ලේෂණය',
    'Real-time indicators across classrooms, staff, and finances': 'පන්ති කාමර, කාර්ය මණ්ඩලය සහ මුදල් පිළිබඳ සජීවී දර්ශක',
    'Pending Fees': 'අයවිය යුතු ගාස්තු',
    'Collected Fees': 'එකතු වූ ගාස්තු',
    'Quick Management Actions': 'ක්ෂණික කළමනාකරණ ක්‍රියා',
    'Immediate access to core administrative functions': 'මූලික පරිපාලන කාර්යයන් සඳහා ක්ෂණික ප්‍රවේශය',
    'Enrollment Overview': 'ඇතුළත් කරගැනීම් දළ විශ්ලේෂණය',
    'Classroom Capacity Overview': 'පන්ති කාමර ධාරිතාව',
    'Financial Snapshot (LKR)': 'මූල්‍ය සාරාංශය (LKR)',
    'Recent Administrative Activity': 'මෑතකාලීන පරිපාලන ක්‍රියාකාරකම්',
    'Recent Activities': 'මෑත ක්‍රියාකාරකම්',
    'Administrative Notifications': 'පරිපාලන දැනුම්දීම්',

    // Chatbot Screen
    'SmartNest AI Chatbot': 'ස්මාර්ට්නෙස්ට් AI සහායකයා',
    'What would you like help with?': 'ඔබට කුමන කරුණකට සහාය අවශ්‍යද?',
    'Ask about nursery learning, classroom ideas or everyday routines. Keep names and private records out of your messages.':
        'පෙරපාසල් ඉගෙනුම, පන්ති කාමර අදහස් හෝ දෛනික චර්යාවන් ගැන අසන්න. පෞද්ගලික නම් සහ තොරතුරු ඇතුළත් නොකරන්න.',
    'Ask SmartNest…': 'ස්මාර්ට්නෙස්ට්ගෙන් අසන්න…',
    'Send message': 'පණිවිඩය යවන්න',
    'Clear conversation': 'ውරදු සංවාදය මකන්න',
    'Waiting for the AI response…': 'AI පිළිතුර ලැබෙන තෙක් රැඳී සිටින්න…',
    'AI Chat': 'AI සංවාදය',

    // Days & Months
    'Monday': 'සඳුදා',
    'Tuesday': 'අඟහරුවාදා',
    'Wednesday': 'බදාදා',
    'Thursday': 'බ්‍රහස්පතින්දා',
    'Friday': 'සිකුරාදා',
    'Saturday': 'සෙනසුරාදා',
    'Sunday': 'ඉරිදා',
    'January': 'ජනවාරි',
    'February': 'පෙබරවාරි',
    'March': 'මාර්තු',
    'April': 'අප්‍රේල්',
    'May': 'මැයි',
    'June': 'ජූනි',
    'July': 'ජූලි',
    'August': 'අගෝස්තු',
    'September': 'සැප්තැම්බර්',
    'October': 'ඔක්තෝබර්',
    'November': 'නොවැම්බර්',
    'December': 'දෙසැම්බර්',
  };

  // --- Tamil (தமிழ்) Translations ---
  static final Map<String, String> _tamil = {
    // Auth & Onboarding
    'SmartNest Portal': 'ஸ்மார்ட்நெஸ்ட் தளம்',
    'Revisit Onboarding Tour': 'வழிகாட்டல் சுற்றுப்பயணம்',
    'Welcome Back!': 'மீண்டும் வருக!',
    'Sign in to continue your SmartNest journey.': 'உங்கள் ஸ்மார்ட்நெஸ்ட் பயணத்தைத் தொடர உள்நுழையவும்.',
    'Parent': 'பெற்றோர்',
    'Teacher': 'ஆசிரியர்',
    'Admin': 'நிர்வாகி',
    'Family & Child': 'குடும்பம் & குழந்தை',
    'Educator & Class': 'ஆசிரியர் & வகுப்பறை',
    'Email Address': 'மின்னஞ்சல் முகவரி',
    'Please enter your email address': 'தயவுசெய்து உங்கள் மின்னஞ்சல் முகவரியை உள்ளிடவும்',
    'Enter your email address': 'உங்கள் மின்னஞ்சல் முகவரியை உள்ளிடவும்',
    'Password': 'கடவுச்சொல்',
    'Enter your password': 'உங்கள் கடவுச்சொல்லை உள்ளிடவும்',
    'Forgot Password?': 'கடவுச்சொல் மறந்துவிட்டதா?',
    'Sign In': 'உள்நுழைய',
    'Don\'t have an account?': 'கணக்கு இல்லையா?',
    'Create Account': 'கணக்கை உருவாக்கு',
    'Already have an account?': 'ஏற்கனவே கணக்கு உள்ளதா?',
    'Join SmartNest': 'ஸ்மார்ட்நெஸ்ட்டில் இணையுங்கள்',
    'SmartNest Family': 'ஸ்மார்ட்நெஸ்ட் குடும்பம்',
    'Select your account type:': 'உங்கள் கணக்கு வகையைத் தேர்ந்தெடுக்கவும்:',
    'Full Name': 'முழுப் பெயர்',
    'Phone Number': 'தொலைபேசி எண்',
    'Confirm Password': 'கடவுச்சொல்லை உறுதிப்படுத்துக',
    'By signing in, you agree to SmartNest\'s Terms of Service and Privacy Policy.':
        'உள்நுழைவதன் மூலம், நீங்கள் ஸ்மார்ட்நெஸ்ட்டின் சேவை விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையை ஏற்றுக்கொள்கிறீர்கள்.',
    'Let\'s begin a wonderful learning journey together!': 'ஒன்றாக ஒரு சிறந்த கற்றல் பயணத்தைத் தொடங்குவோம்!',
    'Requested User Role *': 'கோரப்பட்ட பயனர் பாத்திரம் *',
    'Personal Information': 'தனிப்பட்ட தகவல்',
    'Full Name *': 'முழுப் பெயர் *',
    'Email Address *': 'மின்னஞ்சல் முகவரி *',
    'Phone Number *': 'தொலைபேசி எண் *',
    'Child Details (Parent Account)': 'குழந்தையின் விவரங்கள் (பெற்றோர் கணக்கு)',
    'Child\'s Full Name *': 'குழந்தையின் முழுப் பெயர் *',
    'Classroom & School (Teacher Account)': 'வகுப்பறை மற்றும் பள்ளி (ஆசிரியர் கணக்கு)',
    'School or Invitation Code *': 'பள்ளி அல்லது அழைப்பு குறியீடு *',
    'Security & Password': 'பாதுகாப்பு மற்றும் கடவுச்சொல்',
    'Password *': 'கடவுச்சொல் *',
    'Confirm Password *': 'கடவுச்சொல்லை உறுதிப்படுத்துக *',
    'Password Requirements': 'கடவுச்சொல் தேவைகள்',
    '0 / 4 satisfied': '0 / 4 பூர்த்தி செய்யப்பட்டுள்ளது',
    '1 / 4 satisfied': '1 / 4 பூர்த்தி செய்யப்பட்டுள்ளது',
    '2 / 4 satisfied': '2 / 4 பூர்த்தி செய்யப்பட்டுள்ளது',
    '3 / 4 satisfied': '3 / 4 பூர்த்தி செய்யப்பட்டுள்ளது',
    '4 / 4 satisfied': '4 / 4 பூர்த்தி செய்யப்பட்டுள்ளது',
    'At least 8 characters': 'குறைந்தது 8 எழுத்துக்கள்',
    'At least one letter': 'குறைந்தது ஒரு எழுத்து',
    'At least one number': 'குறைந்தது ஒரு எண்',
    'Password and confirmation match': 'கடவுச்சொற்கள் பொருந்துகின்றன',
    'Terms & Privacy': 'விதிமுறைகள் மற்றும் தனியுரிமை',
    'I have read and agree to SmartNest\'s Terms of Service and Privacy Policy *':
        'ஸ்மார்ட்நெஸ்ட்டின் சேவை விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையை படித்து ஏற்றுக்கொள்கிறேன் *',
    'Explore Roles & Capabilities': 'பாத்திரங்கள் மற்றும் திறன்களை ஆராயுங்கள்',
    'Review permissions and role capabilities': 'அனுமதிகள் மற்றும் பாத்திர திறன்களை மதிப்பாய்வு செய்யவும்',
    'Version 1.0.0 • SmartNest': 'பதிப்பு 1.0.0 • ஸ்மார்ட்நெஸ்ட்',
    'Sunflower Garden Preschool': 'சன்ஃப்ளவர் கார்டன் முன்பள்ளி',
    'SmartNest Preschool': 'ஸ்மார்ட்நெஸ்ட் முன்பள்ளி',
    'Cheerful ☀️': 'மகிழ்ச்சியான ☀️',
    'Not recorded': 'பதிவு செய்யப்படவில்லை',
    '36.6 °C Normal': '36.6 °C இயல்பான',
    'Nursery record': 'முன்பள்ளி பதிவு',

    // Headers & Greetings
    'Good Morning': 'காலை வணக்கம்',
    'Good Afternoon': 'மதிய வணக்கம்',
    'Good Evening': 'மாலை வணக்கம்',
    'Parent Dashboard': 'பெற்றோர் முகப்பு',
    'Teacher Dashboard': 'ஆசிரியர் முகப்பு',
    'Admin Dashboard': 'நிர்வாக முகப்பு',
    'User Profile': 'பயனர் சுயவிவரம்',
    'Preschool Management': 'முன்பள்ளி மேலாண்மை',
    'Preschool': 'முன்பள்ளி',

    // Parent Dashboard
    'Switch': 'மாற்று',
    'Present Today': 'இன்று வருகை தந்துள்ளார்',
    'Attendance': 'வருகை',
    'Not recorded today': 'இன்று பதிவு செய்யப்படவில்லை',
    'Attendance • Not recorded': 'வருகை • பதிவு செய்யப்படவில்லை',
    'Opens when the nursery publishes today\'s record.': 'முன்பள்ளி இன்றைய பதிவை வெளியிடும் போது திறக்கும்.',
    'Checked in at': 'வருகை நேரம்:',
    'No check-in time recorded': 'வருகை நேரம் பதிவு செய்யப்படவில்லை',
    'Today\'s Status': 'இன்றைய நிலை',
    'Today’s Overview': 'இன்றைய கண்ணோட்டம்',
    'Real-time summary of child\'s preschool day': 'குழந்தையின் முன்பள்ளி நாளின் நேரடி சுருக்கம்',
    'Real-time summary of preschool day': 'முன்பள்ளி நாளின் நேரடி சுருக்கம்',
    'Quick Actions': 'விரைவு நடவடிக்கைகள்',
    'Teacher\'s Observations': 'ஆசிரியரின் கவனிப்புகள்',
    'Teacher Update': 'ஆசிரியரின் குறிப்புகள்',
    'Daily Activities': 'தினசரி செயல்பாடுகள்',
    'Today\'s Activity Timeline': 'இன்றைய செயல்பாட்டு காலவரிசை',
    'View All Activities': 'அனைத்து செயல்பாடுகளையும் காண்க',
    'View All Activities & Observations': 'அனைத்து செயல்பாடுகளையும் காண்க',
    'Preschool Events': 'முன்பள்ளி நிகழ்வுகள்',
    'Meals & Diet': 'உணவு & ஊட்டச்சத்து',
    'Home Play': 'வீட்டு விளையாட்டு',
    'Events & Trips': 'நிகழ்வுகள் & பயணங்கள்',
    'Fees & Invoices': 'கட்டணங்கள் & விலைப்பட்டியல்கள்',
    'Child Summary': 'குழந்தை சுருக்கம்',
    'Class Teacher': 'வகுப்பு ஆசிரியர்',
    'No teacher note has been published today.': 'இன்று ஆசிரியர் குறிப்பு எதுவும் வெளியிடப்படவில்லை.',
    'Send appreciation:': 'பாராட்டை அனுப்பவும்:',
    'Loved it': 'மிகவும் பிடித்தது',
    'Thank you': 'நன்றி',
    'Warm wishes': 'வாழ்த்துக்கள்',
    'Today\'s Mood': 'இன்றைய மனநிலை',
    'Hydration': 'நீர் உட்கொள்ளல்',
    'Nap Time': 'ஓய்வு நேரம்',
    'Learning': 'கற்றல்',
    'SmartNest AI Insight': 'ஸ்மார்ட்நெஸ்ட் AI பார்வை',
    'SmartNest AI Insight (Simulated)': 'ஸ்மார்ட்நெஸ்ட் AI பார்வை',
    'Generate response': 'பதிலை உருவாக்கு',
    'Save to Favorites': 'விருப்பமானவற்றில் சேமிக்கவும்',
    'Suggestions are created from the current context and are ready for your review.':
        'தற்போதைய சூழலில் இருந்து பரிந்துரைகள் உருவாக்கப்பட்டுள்ளன.',

    // Navigation Tabs
    'Home': 'முகப்பு',
    'Activities': 'செயல்பாடுகள்',
    'Calendar': 'நாட்காட்டி',
    'Summary': 'சுருக்கம்',
    'Profile': 'சுயவிவரம்',
    'Students': 'மாணவர்கள்',
    'Staff': 'பணியாளர்கள்',
    'Rooms': 'வகுப்பறைகள்',
    'Classrooms': 'வகுப்பறைகள்',
    'Plans': 'திட்டங்கள்',
    'Reports': 'அறிக்கைகள்',
    'Dashboard': 'முகப்பு',

    // Profile Screen & Settings
    'Preferences': 'விருப்பத்தேர்வுகள்',
    'Push Notifications': 'அறிவிப்புகள் (Push Notifications)',
    'Instant alerts on check-in, messages, and nursery updates': 'வருகை, செய்திகள் மற்றும் முன்பள்ளி அறிவிப்புகளை உடனடியாகப் பெறுங்கள்',
    'Daily Activity Alerts': 'தினசரி செயல்பாட்டு அறிவிப்புகள்',
    'Receive learning activity notifications': 'கற்றல் செயல்பாட்டு அறிவிப்புகளைப் பெறுங்கள்',
    'Appearance': 'தோற்றம் / தீம்',
    'Language': 'மொழி',
    'System': 'கணினி',
    'Light': 'வெளிச்சம்',
    'Dark': 'இருண்டது',
    'Account Actions': 'கணக்கு நடவடிக்கைகள்',
    'Edit Profile': 'சுயவிவரத்தைத் திருத்தவும்',
    'Update your display name, phone, and avatar': 'உங்கள் பெயர், தொலைபேசி மற்றும் படத்தை மாற்றவும்',
    'Settings': 'அமைப்புகள்',
    'Appearance, notifications, and activity alerts': 'தோற்றம், அறிவிப்புகள் மற்றும் எச்சரிக்கைகள்',
    'View Role Information': 'பங்குத் தகவலைக் காண்க',
    'Review permissions and capabilities': 'அனுமதிகள் மற்றும் திறன்களை மதிப்பாய்வு செய்யவும்',
    'About SmartNest': 'ஸ்மார்ட்நெஸ்ட் பற்றி',
    'Log Out': 'வெளியேறு',
    'Logout': 'வெளியேறு',
    'Return to Login': 'உள்நுழைவுக்குத் திரும்பு',
    'View Profile': 'சுயவிவரத்தைக் காண்க',
    'Log Out of SmartNest?': 'ஸ்மார்ட்நெஸ்ட்டில் இருந்து வெளியேறவா?',
    'Are you sure you want to log out of SmartNest?': 'நீங்கள் நிச்சயமாக வெளியேற விரும்புகிறீர்களா?',
    'Cancel': 'ரத்துசெய்',

    // Teacher & Admin Dashboard Sections
    'Classroom Highlights': 'வகுப்பறை சிறப்பம்சங்கள்',
    'Classroom Overview': 'வகுப்பறை கண்ணோட்டம்',
    'Details': 'விவரங்கள்',
    'Total Students': 'மொத்த மாணவர்கள்',
    'Active Students': 'செயலில் உள்ள மாணவர்கள்',
    'Active Teachers & Staff': 'செயலில் உள்ள ஆசிரியர்கள் & ஊழியர்கள்',
    'Active Classrooms': 'செயலில் உள்ள வகுப்பறைகள்',
    'Planned Activities': 'திட்டமிடப்பட்ட செயல்பாடுகள்',
    'Pending Observations': 'நிலுவையில் உள்ள அவதானிப்புகள்',
    'Attendance Overview': 'வருகை கண்ணோட்டம்',
    'Open Register': 'வருகைப் பதிவேட்டைத் திறக்கவும்',
    'Today\'s Schedule': 'இன்றைய அட்டவணை',
    'Daily Schedule': 'தினசரி அட்டவணை',
    'Manage': 'நிர்வகி',
    'Teacher Tasks for Today': 'இன்றைய ஆசிரியர் பணிகள்',
    'Pending': 'நிலுவையில்',
    'Nursery Overview': 'முன்பள்ளி கண்ணோட்டம்',
    'Real-time indicators across classrooms, staff, and finances': 'வகுப்பறைகள், ஊழியர்கள் மற்றும் நிதி குறிகாட்டிகள்',
    'Pending Fees': 'நிலுவைக் கட்டணங்கள்',
    'Collected Fees': 'வசூலிக்கப்பட்ட கட்டணங்கள்',
    'Quick Management Actions': 'விரைவு நிர்வாக நடவடிக்கைகள்',
    'Immediate access to core administrative functions': 'முக்கிய நிர்வாக செயல்பாடுகளுக்கான விரைவு அணுகல்',
    'Enrollment Overview': 'சேர்க்கை கண்ணோட்டம்',
    'Classroom Capacity Overview': 'வகுப்பறை கொள்ளளவு',
    'Financial Snapshot (LKR)': 'நிதி சுருக்கம் (LKR)',
    'Recent Administrative Activity': 'சமீபத்திய நிர்வாக நடவடிக்கைகள்',
    'Recent Activities': 'சமீபத்திய செயல்பாடுகள்',
    'Administrative Notifications': 'நிர்வாக அறிவிப்புகள்',

    // Chatbot Screen
    'SmartNest AI Chatbot': 'ஸ்மார்ட்நெஸ்ட் AI சாட்பாட்',
    'What would you like help with?': 'உங்களுக்கு எதில் உதவி வேண்டும்?',
    'Ask about nursery learning, classroom ideas or everyday routines. Keep names and private records out of your messages.':
        'முன்பள்ளி கற்றல், வகுப்பறை யோசனைகள் பற்றி கேளுங்கள். தனிப்பட்ட பெயர்களைத் தவிர்க்கவும்.',
    'Ask SmartNest…': 'ஸ்மார்ட்நெஸ்ட்டிடம் கேளுங்கள்…',
    'Send message': 'செய்தி அனுப்புக',
    'Clear conversation': 'உரையாடலை அழிக்கவும்',
    'Waiting for the AI response…': 'AI பதிலுக்காக காத்திருக்கிறது…',
    'AI Chat': 'AI உரையாடல்',

    // Days & Months
    'Monday': 'திங்கள்',
    'Tuesday': 'செவ்வாய்',
    'Wednesday': 'புதன்',
    'Thursday': 'வியாழன்',
    'Friday': 'வெள்ளி',
    'Saturday': 'சனி',
    'Sunday': 'ஞாயிறு',
    'January': 'ஜனவரி',
    'February': 'பிப்ரவரி',
    'March': 'மார்ச்',
    'April': 'ஏப்ரல்',
    'May': 'மே',
    'June': 'ஜூன்',
    'July': 'ஜூலை',
    'August': 'ஆகஸ்ட்',
    'September': 'செப்டம்பர்',
    'October': 'அக்டோபர்',
    'November': 'நவம்பர்',
    'December': 'டிசம்பர்',
  };
}

extension LocalizedStringExtension on String {
  /// Translates this string dynamically to Sinhala or Tamil if active, or returns self.
  String tr([BuildContext? context]) => AppStrings.tr(this, context);
}
