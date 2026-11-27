import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_si.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('si'),
    Locale('ta'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'SmartNest'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Early Childhood Education & Care Platform'**
  String get appTagline;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get noData;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get navAttendance;

  /// No description provided for @navActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get navActivities;

  /// No description provided for @navMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get navAdmin;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Smart Nursery Management'**
  String get onboardingTitle1;

  /// No description provided for @onboardingSubtitle1.
  ///
  /// In en, this message translates to:
  /// **'Real-time communication and updates between preschool teachers and parents.'**
  String get onboardingSubtitle1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Child Growth & Milestones'**
  String get onboardingTitle2;

  /// No description provided for @onboardingSubtitle2.
  ///
  /// In en, this message translates to:
  /// **'Track daily attendance, learning progress, meals, and developmental steps.'**
  String get onboardingSubtitle2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Safe & Secure Preschool'**
  String get onboardingTitle3;

  /// No description provided for @onboardingSubtitle3.
  ///
  /// In en, this message translates to:
  /// **'Verified preschool security, incident alerts, and reliable caregiver authorization.'**
  String get onboardingSubtitle3;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to SmartNest'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage and view your child\'s preschool journey'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'example@domain.com'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordHint;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInButton;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @signUpPrompt.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUpPrompt;

  /// No description provided for @demoLogin.
  ///
  /// In en, this message translates to:
  /// **'Try Demo Login'**
  String get demoLogin;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get invalidEmail;

  /// No description provided for @invalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get invalidPassword;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Join SmartNest'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s begin a wonderful learning journey together!'**
  String get registerSubtitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'John Doe'**
  String get fullNameHint;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordLabel;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get confirmPasswordHint;

  /// No description provided for @selectRole.
  ///
  /// In en, this message translates to:
  /// **'Requested User Role *'**
  String get selectRole;

  /// No description provided for @roleParent.
  ///
  /// In en, this message translates to:
  /// **'Parent / Guardian'**
  String get roleParent;

  /// No description provided for @roleTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher / Educator'**
  String get roleTeacher;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Nursery Administrator'**
  String get roleAdmin;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Register Account'**
  String get registerButton;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @agreeTerms.
  ///
  /// In en, this message translates to:
  /// **'By registering, you agree to our Terms and Privacy Policy'**
  String get agreeTerms;

  /// No description provided for @roleSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Your Role'**
  String get roleSelectionTitle;

  /// No description provided for @roleSelectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please select how you will be using SmartNest'**
  String get roleSelectionSubtitle;

  /// No description provided for @roleParentDesc.
  ///
  /// In en, this message translates to:
  /// **'Stay connected with your child\'s daily preschool routine, attendance, and growth.'**
  String get roleParentDesc;

  /// No description provided for @roleTeacherDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage classrooms, record attendance, track activities, and communicate with families.'**
  String get roleTeacherDesc;

  /// No description provided for @roleAdminDesc.
  ///
  /// In en, this message translates to:
  /// **'Administer nursery operations, staff assignments, fee invoicing, and admissions.'**
  String get roleAdminDesc;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email address and we will send you a reset link.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent. Please check your email inbox.'**
  String get resetLinkSent;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get backToLogin;

  /// No description provided for @pendingApprovalTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Verification Pending'**
  String get pendingApprovalTitle;

  /// No description provided for @pendingApprovalMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account has been registered and is awaiting verification by the preschool administration. You will receive access once approved.'**
  String get pendingApprovalMessage;

  /// No description provided for @checkApprovalStatus.
  ///
  /// In en, this message translates to:
  /// **'Check Approval Status'**
  String get checkApprovalStatus;

  /// No description provided for @contactAdministration.
  ///
  /// In en, this message translates to:
  /// **'Contact Nursery Office'**
  String get contactAdministration;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get profileTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @personalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumber;

  /// No description provided for @emergencyContact.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contact'**
  String get emergencyContact;

  /// No description provided for @assignedClassroom.
  ///
  /// In en, this message translates to:
  /// **'Assigned Classroom'**
  String get assignedClassroom;

  /// No description provided for @nurseryName.
  ///
  /// In en, this message translates to:
  /// **'Preschool / Nursery'**
  String get nurseryName;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appTheme.
  ///
  /// In en, this message translates to:
  /// **'App Theme'**
  String get appTheme;

  /// No description provided for @helpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupport;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @logoutConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get logoutConfirmation;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get settingsTitle;

  /// No description provided for @themePreference.
  ///
  /// In en, this message translates to:
  /// **'Theme Preference'**
  String get themePreference;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light Theme'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get themeDark;

  /// No description provided for @languagePreference.
  ///
  /// In en, this message translates to:
  /// **'Language / Locale'**
  String get languagePreference;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @sinhala.
  ///
  /// In en, this message translates to:
  /// **'Sinhala (සිංහල)'**
  String get sinhala;

  /// No description provided for @tamil.
  ///
  /// In en, this message translates to:
  /// **'Tamil (தமிழ்)'**
  String get tamil;

  /// No description provided for @notificationsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Notification Preferences'**
  String get notificationsPreferences;

  /// No description provided for @teacherMessagesNotif.
  ///
  /// In en, this message translates to:
  /// **'Teacher Messages'**
  String get teacherMessagesNotif;

  /// No description provided for @nurseryAnnouncementsNotif.
  ///
  /// In en, this message translates to:
  /// **'Nursery Announcements'**
  String get nurseryAnnouncementsNotif;

  /// No description provided for @classroomActivitiesNotif.
  ///
  /// In en, this message translates to:
  /// **'Classroom Activities'**
  String get classroomActivitiesNotif;

  /// No description provided for @eventsNotif.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Events'**
  String get eventsNotif;

  /// No description provided for @feeRemindersNotif.
  ///
  /// In en, this message translates to:
  /// **'Fee Reminders'**
  String get feeRemindersNotif;

  /// No description provided for @noncriticalUpdatesNotif.
  ///
  /// In en, this message translates to:
  /// **'General Updates'**
  String get noncriticalUpdatesNotif;

  /// No description provided for @accessibilitySettings.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessibilitySettings;

  /// No description provided for @textScale.
  ///
  /// In en, this message translates to:
  /// **'Text Scaling'**
  String get textScale;

  /// No description provided for @saveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save Settings'**
  String get saveSettings;

  /// No description provided for @resetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset Defaults'**
  String get resetDefaults;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get settingsSaved;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Settings reset to defaults'**
  String get settingsReset;

  /// No description provided for @parentDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Parent Dashboard'**
  String get parentDashboardTitle;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @childOverview.
  ///
  /// In en, this message translates to:
  /// **'Child Overview'**
  String get childOverview;

  /// No description provided for @selectChild.
  ///
  /// In en, this message translates to:
  /// **'Select Child'**
  String get selectChild;

  /// No description provided for @todayStatus.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Status'**
  String get todayStatus;

  /// No description provided for @presentToday.
  ///
  /// In en, this message translates to:
  /// **'Present Today'**
  String get presentToday;

  /// No description provided for @absentToday.
  ///
  /// In en, this message translates to:
  /// **'Absent Today'**
  String get absentToday;

  /// No description provided for @checkedInAt.
  ///
  /// In en, this message translates to:
  /// **'Checked in at'**
  String get checkedInAt;

  /// No description provided for @checkedOutAt.
  ///
  /// In en, this message translates to:
  /// **'Checked out at'**
  String get checkedOutAt;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// No description provided for @dailySchedule.
  ///
  /// In en, this message translates to:
  /// **'Daily Schedule'**
  String get dailySchedule;

  /// No description provided for @recentActivities.
  ///
  /// In en, this message translates to:
  /// **'Recent Activities'**
  String get recentActivities;

  /// No description provided for @upcomingEvents.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Events'**
  String get upcomingEvents;

  /// No description provided for @latestAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Latest Announcements'**
  String get latestAnnouncements;

  /// No description provided for @announcementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcementsTitle;

  /// No description provided for @announcementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Published notices for this classroom'**
  String get announcementsSubtitle;

  /// No description provided for @noAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'No published announcements.'**
  String get noAnnouncements;

  /// No description provided for @attendanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendanceTitle;

  /// No description provided for @attendanceHistory.
  ///
  /// In en, this message translates to:
  /// **'Attendance History'**
  String get attendanceHistory;

  /// No description provided for @monthlySummary.
  ///
  /// In en, this message translates to:
  /// **'Monthly Summary'**
  String get monthlySummary;

  /// No description provided for @totalPresentDays.
  ///
  /// In en, this message translates to:
  /// **'Present Days'**
  String get totalPresentDays;

  /// No description provided for @totalAbsentDays.
  ///
  /// In en, this message translates to:
  /// **'Absent Days'**
  String get totalAbsentDays;

  /// No description provided for @attendancePercentage.
  ///
  /// In en, this message translates to:
  /// **'Attendance Rate'**
  String get attendancePercentage;

  /// No description provided for @statusPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get statusPresent;

  /// No description provided for @statusAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get statusAbsent;

  /// No description provided for @statusLate.
  ///
  /// In en, this message translates to:
  /// **'Late Arrival'**
  String get statusLate;

  /// No description provided for @statusExcused.
  ///
  /// In en, this message translates to:
  /// **'Excused Leave'**
  String get statusExcused;

  /// No description provided for @activitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Activities'**
  String get activitiesTitle;

  /// No description provided for @activitiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Learning, play, and daily preschool routines'**
  String get activitiesSubtitle;

  /// No description provided for @activityLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning & Discovery'**
  String get activityLearning;

  /// No description provided for @activityOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor Play'**
  String get activityOutdoor;

  /// No description provided for @activityCreative.
  ///
  /// In en, this message translates to:
  /// **'Creative Arts & Crafts'**
  String get activityCreative;

  /// No description provided for @activityMusic.
  ///
  /// In en, this message translates to:
  /// **'Music & Movement'**
  String get activityMusic;

  /// No description provided for @activityNap.
  ///
  /// In en, this message translates to:
  /// **'Nap & Rest'**
  String get activityNap;

  /// No description provided for @activityMeal.
  ///
  /// In en, this message translates to:
  /// **'Meal & Snack Time'**
  String get activityMeal;

  /// No description provided for @activitySensory.
  ///
  /// In en, this message translates to:
  /// **'Sensory Play'**
  String get activitySensory;

  /// No description provided for @activityPhysical.
  ///
  /// In en, this message translates to:
  /// **'Physical Development'**
  String get activityPhysical;

  /// No description provided for @teacherNotes.
  ///
  /// In en, this message translates to:
  /// **'Teacher\'s Observations'**
  String get teacherNotes;

  /// No description provided for @mealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Meals & Nutrition'**
  String get mealsTitle;

  /// No description provided for @mealsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Daily nutrition and meal tracking'**
  String get mealsSubtitle;

  /// No description provided for @breakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get breakfast;

  /// No description provided for @morningSnack.
  ///
  /// In en, this message translates to:
  /// **'Morning Snack'**
  String get morningSnack;

  /// No description provided for @lunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get lunch;

  /// No description provided for @afternoonSnack.
  ///
  /// In en, this message translates to:
  /// **'Afternoon Snack'**
  String get afternoonSnack;

  /// No description provided for @waterIntake.
  ///
  /// In en, this message translates to:
  /// **'Water Hydration'**
  String get waterIntake;

  /// No description provided for @portionFinished.
  ///
  /// In en, this message translates to:
  /// **'Portion Finished'**
  String get portionFinished;

  /// No description provided for @portionAll.
  ///
  /// In en, this message translates to:
  /// **'Finished All'**
  String get portionAll;

  /// No description provided for @portionMost.
  ///
  /// In en, this message translates to:
  /// **'Ate Most'**
  String get portionMost;

  /// No description provided for @portionHalf.
  ///
  /// In en, this message translates to:
  /// **'Ate Half'**
  String get portionHalf;

  /// No description provided for @portionLittle.
  ///
  /// In en, this message translates to:
  /// **'Ate a Little'**
  String get portionLittle;

  /// No description provided for @portionNone.
  ///
  /// In en, this message translates to:
  /// **'Did Not Eat'**
  String get portionNone;

  /// No description provided for @dietaryNotes.
  ///
  /// In en, this message translates to:
  /// **'Dietary Remarks & Allergies'**
  String get dietaryNotes;

  /// No description provided for @feesTitle.
  ///
  /// In en, this message translates to:
  /// **'Fees & Payments'**
  String get feesTitle;

  /// No description provided for @feesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preschool tuition and billing overview'**
  String get feesSubtitle;

  /// No description provided for @outstandingBalance.
  ///
  /// In en, this message translates to:
  /// **'Outstanding Balance'**
  String get outstandingBalance;

  /// No description provided for @totalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total Paid'**
  String get totalPaid;

  /// No description provided for @tuitionFee.
  ///
  /// In en, this message translates to:
  /// **'Preschool Tuition Fee'**
  String get tuitionFee;

  /// No description provided for @activityFee.
  ///
  /// In en, this message translates to:
  /// **'Activity & Material Fee'**
  String get activityFee;

  /// No description provided for @termFee.
  ///
  /// In en, this message translates to:
  /// **'Term Fee'**
  String get termFee;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get dueDate;

  /// No description provided for @invoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice Number'**
  String get invoiceNumber;

  /// No description provided for @receiptNumber.
  ///
  /// In en, this message translates to:
  /// **'Receipt Number'**
  String get receiptNumber;

  /// No description provided for @payNow.
  ///
  /// In en, this message translates to:
  /// **'Pay Now'**
  String get payNow;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment History'**
  String get paymentHistory;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get statusOverdue;

  /// No description provided for @downloadReceipt.
  ///
  /// In en, this message translates to:
  /// **'Download Receipt'**
  String get downloadReceipt;

  /// No description provided for @eventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Events & Calendar'**
  String get eventsTitle;

  /// No description provided for @eventsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preschool calendar and upcoming dates'**
  String get eventsSubtitle;

  /// No description provided for @eventParentTeacherMeeting.
  ///
  /// In en, this message translates to:
  /// **'Parent-Teacher Meeting'**
  String get eventParentTeacherMeeting;

  /// No description provided for @eventFieldTrip.
  ///
  /// In en, this message translates to:
  /// **'Preschool Field Trip'**
  String get eventFieldTrip;

  /// No description provided for @eventSportsDay.
  ///
  /// In en, this message translates to:
  /// **'Annual Sports Day'**
  String get eventSportsDay;

  /// No description provided for @eventConcert.
  ///
  /// In en, this message translates to:
  /// **'End-of-Year Concert'**
  String get eventConcert;

  /// No description provided for @eventHoliday.
  ///
  /// In en, this message translates to:
  /// **'Public & School Holiday'**
  String get eventHoliday;

  /// No description provided for @eventLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get eventLocation;

  /// No description provided for @developmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Child Development'**
  String get developmentTitle;

  /// No description provided for @developmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preschool milestones and growth journey'**
  String get developmentSubtitle;

  /// No description provided for @growthPassport.
  ///
  /// In en, this message translates to:
  /// **'Growth Passport'**
  String get growthPassport;

  /// No description provided for @cognitiveSkills.
  ///
  /// In en, this message translates to:
  /// **'Cognitive Development'**
  String get cognitiveSkills;

  /// No description provided for @motorSkills.
  ///
  /// In en, this message translates to:
  /// **'Motor Skills & Coordination'**
  String get motorSkills;

  /// No description provided for @socialEmotionalSkills.
  ///
  /// In en, this message translates to:
  /// **'Social & Emotional Growth'**
  String get socialEmotionalSkills;

  /// No description provided for @languageCommunicationSkills.
  ///
  /// In en, this message translates to:
  /// **'Language & Communication'**
  String get languageCommunicationSkills;

  /// No description provided for @milestoneAchieved.
  ///
  /// In en, this message translates to:
  /// **'Milestone Achieved'**
  String get milestoneAchieved;

  /// No description provided for @milestoneInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get milestoneInProgress;

  /// No description provided for @developmentRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Recommended Home Activities'**
  String get developmentRecommendations;

  /// No description provided for @teacherDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Teacher Dashboard'**
  String get teacherDashboardTitle;

  /// No description provided for @classroomOverview.
  ///
  /// In en, this message translates to:
  /// **'Classroom Overview'**
  String get classroomOverview;

  /// No description provided for @enrolledStudents.
  ///
  /// In en, this message translates to:
  /// **'Enrolled Students'**
  String get enrolledStudents;

  /// No description provided for @presentCount.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get presentCount;

  /// No description provided for @absentCount.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absentCount;

  /// No description provided for @markAttendance.
  ///
  /// In en, this message translates to:
  /// **'Take Attendance'**
  String get markAttendance;

  /// No description provided for @logDailyActivity.
  ///
  /// In en, this message translates to:
  /// **'Log Activity'**
  String get logDailyActivity;

  /// No description provided for @addLessonPlan.
  ///
  /// In en, this message translates to:
  /// **'Lesson Plan'**
  String get addLessonPlan;

  /// No description provided for @studentDirectory.
  ///
  /// In en, this message translates to:
  /// **'Student Directory'**
  String get studentDirectory;

  /// No description provided for @markAllPresent.
  ///
  /// In en, this message translates to:
  /// **'Mark All Present'**
  String get markAllPresent;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check In'**
  String get checkIn;

  /// No description provided for @checkOut.
  ///
  /// In en, this message translates to:
  /// **'Check Out'**
  String get checkOut;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature (°C)'**
  String get temperature;

  /// No description provided for @dailyLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Preschool Daily Log'**
  String get dailyLogTitle;

  /// No description provided for @dailyLogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record activities, meals, and observations'**
  String get dailyLogSubtitle;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select Activity Category'**
  String get selectCategory;

  /// No description provided for @studentMood.
  ///
  /// In en, this message translates to:
  /// **'Student Mood / Behavior'**
  String get studentMood;

  /// No description provided for @moodHappy.
  ///
  /// In en, this message translates to:
  /// **'Happy & Cheerful'**
  String get moodHappy;

  /// No description provided for @moodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm & Focused'**
  String get moodCalm;

  /// No description provided for @moodEnergetic.
  ///
  /// In en, this message translates to:
  /// **'Energetic & Playful'**
  String get moodEnergetic;

  /// No description provided for @moodTired.
  ///
  /// In en, this message translates to:
  /// **'Tired / Restless'**
  String get moodTired;

  /// No description provided for @moodUpset.
  ///
  /// In en, this message translates to:
  /// **'Upset / Needs Comfort'**
  String get moodUpset;

  /// No description provided for @publishToParents.
  ///
  /// In en, this message translates to:
  /// **'Publish to Parents'**
  String get publishToParents;

  /// No description provided for @lessonPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Lesson Plans'**
  String get lessonPlansTitle;

  /// No description provided for @weeklyPlan.
  ///
  /// In en, this message translates to:
  /// **'Weekly Curriculum Plan'**
  String get weeklyPlan;

  /// No description provided for @learningObjectives.
  ///
  /// In en, this message translates to:
  /// **'Learning Objectives'**
  String get learningObjectives;

  /// No description provided for @materialsNeeded.
  ///
  /// In en, this message translates to:
  /// **'Materials & Resources'**
  String get materialsNeeded;

  /// No description provided for @stepByStep.
  ///
  /// In en, this message translates to:
  /// **'Step-by-Step Activities'**
  String get stepByStep;

  /// No description provided for @adminDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Nursery Administration'**
  String get adminDashboardTitle;

  /// No description provided for @adminOverview.
  ///
  /// In en, this message translates to:
  /// **'Nursery Overview & Operations'**
  String get adminOverview;

  /// No description provided for @totalStudents.
  ///
  /// In en, this message translates to:
  /// **'Total Students'**
  String get totalStudents;

  /// No description provided for @totalStaff.
  ///
  /// In en, this message translates to:
  /// **'Total Teachers & Staff'**
  String get totalStaff;

  /// No description provided for @totalClassrooms.
  ///
  /// In en, this message translates to:
  /// **'Active Classrooms'**
  String get totalClassrooms;

  /// No description provided for @collectionRate.
  ///
  /// In en, this message translates to:
  /// **'Fee Collection Rate'**
  String get collectionRate;

  /// No description provided for @studentManagement.
  ///
  /// In en, this message translates to:
  /// **'Student Management'**
  String get studentManagement;

  /// No description provided for @staffManagement.
  ///
  /// In en, this message translates to:
  /// **'Staff Management'**
  String get staffManagement;

  /// No description provided for @classroomManagement.
  ///
  /// In en, this message translates to:
  /// **'Classroom Management'**
  String get classroomManagement;

  /// No description provided for @feeManagement.
  ///
  /// In en, this message translates to:
  /// **'Fee Management'**
  String get feeManagement;

  /// No description provided for @adminReports.
  ///
  /// In en, this message translates to:
  /// **'Nursery Reports'**
  String get adminReports;

  /// No description provided for @enrollStudent.
  ///
  /// In en, this message translates to:
  /// **'Enrol New Student'**
  String get enrollStudent;

  /// No description provided for @addStaff.
  ///
  /// In en, this message translates to:
  /// **'Add Staff Member'**
  String get addStaff;

  /// No description provided for @addClassroom.
  ///
  /// In en, this message translates to:
  /// **'Create Classroom'**
  String get addClassroom;

  /// No description provided for @broadcastAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Broadcast Announcement'**
  String get broadcastAnnouncement;

  /// No description provided for @announcementTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcement Title'**
  String get announcementTitle;

  /// No description provided for @announcementBody.
  ///
  /// In en, this message translates to:
  /// **'Announcement Content'**
  String get announcementBody;

  /// No description provided for @targetAudience.
  ///
  /// In en, this message translates to:
  /// **'Target Audience'**
  String get targetAudience;

  /// No description provided for @audienceAll.
  ///
  /// In en, this message translates to:
  /// **'All Parents & Staff'**
  String get audienceAll;

  /// No description provided for @audienceParents.
  ///
  /// In en, this message translates to:
  /// **'Parents Only'**
  String get audienceParents;

  /// No description provided for @audienceTeachers.
  ///
  /// In en, this message translates to:
  /// **'Teachers Only'**
  String get audienceTeachers;

  /// No description provided for @sendAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Send Announcement'**
  String get sendAnnouncement;

  /// No description provided for @generateInvoice.
  ///
  /// In en, this message translates to:
  /// **'Generate Fee Invoices'**
  String get generateInvoice;

  /// No description provided for @financialSummary.
  ///
  /// In en, this message translates to:
  /// **'Financial Overview'**
  String get financialSummary;

  /// No description provided for @aiAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Preschool Assistant'**
  String get aiAssistantTitle;

  /// No description provided for @aiAssistantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Intelligent support for parents and educators'**
  String get aiAssistantSubtitle;

  /// No description provided for @aiParentCoachTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Parent Coach'**
  String get aiParentCoachTitle;

  /// No description provided for @aiParentCoachSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Expert guidance on toddler sleep, nutrition, and milestones'**
  String get aiParentCoachSubtitle;

  /// No description provided for @aiTeacherCopilotTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Teacher Copilot'**
  String get aiTeacherCopilotTitle;

  /// No description provided for @aiTeacherCopilotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Interactive preschool lesson plans and observation summaries'**
  String get aiTeacherCopilotSubtitle;

  /// No description provided for @aiStoryGeneratorTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Story Generator'**
  String get aiStoryGeneratorTitle;

  /// No description provided for @aiStoryGeneratorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Custom bedtime and moral stories tailored for your child'**
  String get aiStoryGeneratorSubtitle;

  /// No description provided for @aiActivityGeneratorTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Activity Generator'**
  String get aiActivityGeneratorTitle;

  /// No description provided for @aiActivityGeneratorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Creative indoor and outdoor activities for early development'**
  String get aiActivityGeneratorSubtitle;

  /// No description provided for @aiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'SmartNest AI suggestions are provided for educational and developmental guidance. Always consult healthcare professionals or school administrators for medical or official matters.'**
  String get aiDisclaimer;

  /// No description provided for @askAi.
  ///
  /// In en, this message translates to:
  /// **'Ask SmartNest AI...'**
  String get askAi;

  /// No description provided for @generate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get generate;

  /// No description provided for @regenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get regenerate;

  /// No description provided for @storyTopic.
  ///
  /// In en, this message translates to:
  /// **'Story Theme or Moral'**
  String get storyTopic;

  /// No description provided for @storyLength.
  ///
  /// In en, this message translates to:
  /// **'Story Length'**
  String get storyLength;

  /// No description provided for @childAge.
  ///
  /// In en, this message translates to:
  /// **'Child\'s Age (Years)'**
  String get childAge;

  /// No description provided for @activityType.
  ///
  /// In en, this message translates to:
  /// **'Activity Type'**
  String get activityType;

  /// No description provided for @indoor.
  ///
  /// In en, this message translates to:
  /// **'Indoor Activity'**
  String get indoor;

  /// No description provided for @outdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor Activity'**
  String get outdoor;

  /// No description provided for @materialsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available Materials at Home'**
  String get materialsAvailable;

  /// No description provided for @emergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency Center'**
  String get emergencyTitle;

  /// No description provided for @emergencyCall.
  ///
  /// In en, this message translates to:
  /// **'Call Nursery Office'**
  String get emergencyCall;

  /// No description provided for @incidentReports.
  ///
  /// In en, this message translates to:
  /// **'Incident & Health Reports'**
  String get incidentReports;

  /// No description provided for @reportIncident.
  ///
  /// In en, this message translates to:
  /// **'Report New Incident'**
  String get reportIncident;

  /// No description provided for @pickupTitle.
  ///
  /// In en, this message translates to:
  /// **'Authorized Pickup Center'**
  String get pickupTitle;

  /// No description provided for @authorizedCaregivers.
  ///
  /// In en, this message translates to:
  /// **'Authorized Caregivers'**
  String get authorizedCaregivers;

  /// No description provided for @addCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Add Authorized Caregiver'**
  String get addCaregiver;

  /// No description provided for @pickupStatus.
  ///
  /// In en, this message translates to:
  /// **'Pickup Verification Status'**
  String get pickupStatus;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get welcomeBack;

  /// No description provided for @loginContinueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your SmartNest journey.'**
  String get loginContinueSubtitle;

  /// No description provided for @smartnestPortal.
  ///
  /// In en, this message translates to:
  /// **'SmartNest Portal'**
  String get smartnestPortal;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @revisitTour.
  ///
  /// In en, this message translates to:
  /// **'Revisit Onboarding Tour'**
  String get revisitTour;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @enterEmailError.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address'**
  String get enterEmailError;

  /// No description provided for @students.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get students;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @rooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get rooms;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @activeStaff.
  ///
  /// In en, this message translates to:
  /// **'Active Teachers & Staff'**
  String get activeStaff;

  /// No description provided for @totalInvoiced.
  ///
  /// In en, this message translates to:
  /// **'Total Invoiced'**
  String get totalInvoiced;

  /// No description provided for @totalCollected.
  ///
  /// In en, this message translates to:
  /// **'Total Collected'**
  String get totalCollected;

  /// No description provided for @saveInvoice.
  ///
  /// In en, this message translates to:
  /// **'Save Invoice'**
  String get saveInvoice;

  /// No description provided for @invoiceDetails.
  ///
  /// In en, this message translates to:
  /// **'Invoice Details'**
  String get invoiceDetails;

  /// No description provided for @cannotExceedBalance.
  ///
  /// In en, this message translates to:
  /// **'Cannot exceed the outstanding balance.'**
  String get cannotExceedBalance;

  /// No description provided for @studentEnrollmentReport.
  ///
  /// In en, this message translates to:
  /// **'Student Enrollment Report'**
  String get studentEnrollmentReport;

  /// No description provided for @staffOverviewReport.
  ///
  /// In en, this message translates to:
  /// **'Staff Overview Report'**
  String get staffOverviewReport;

  /// No description provided for @financialReport.
  ///
  /// In en, this message translates to:
  /// **'Financial Report'**
  String get financialReport;

  /// No description provided for @aiAdminInsights.
  ///
  /// In en, this message translates to:
  /// **'SmartNest AI Administrative Insights'**
  String get aiAdminInsights;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @log.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get log;

  /// No description provided for @homePlay.
  ///
  /// In en, this message translates to:
  /// **'Home Play'**
  String get homePlay;

  /// No description provided for @teacherChat.
  ///
  /// In en, this message translates to:
  /// **'Teacher Chat'**
  String get teacherChat;

  /// No description provided for @mealsAndDiet.
  ///
  /// In en, this message translates to:
  /// **'Meals & Diet'**
  String get mealsAndDiet;

  /// No description provided for @captureLearningMoments.
  ///
  /// In en, this message translates to:
  /// **'Capture today\'s learning moments!'**
  String get captureLearningMoments;

  /// No description provided for @quickActivityTemplates.
  ///
  /// In en, this message translates to:
  /// **'Quick Activity Templates'**
  String get quickActivityTemplates;

  /// No description provided for @activityDetails.
  ///
  /// In en, this message translates to:
  /// **'Activity Details'**
  String get activityDetails;

  /// No description provided for @activityTitleReq.
  ///
  /// In en, this message translates to:
  /// **'Activity Title *'**
  String get activityTitleReq;

  /// No description provided for @activityCategoryReq.
  ///
  /// In en, this message translates to:
  /// **'Activity Category *'**
  String get activityCategoryReq;

  /// No description provided for @timeScheduleReq.
  ///
  /// In en, this message translates to:
  /// **'Time Schedule *'**
  String get timeScheduleReq;

  /// No description provided for @creativeArts.
  ///
  /// In en, this message translates to:
  /// **'Creative Arts'**
  String get creativeArts;

  /// No description provided for @learning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get learning;

  /// No description provided for @outdoorPlay.
  ///
  /// In en, this message translates to:
  /// **'Outdoor Play'**
  String get outdoorPlay;

  /// No description provided for @smartnestParentCoach.
  ///
  /// In en, this message translates to:
  /// **'SmartNest Parent Coach'**
  String get smartnestParentCoach;

  /// No description provided for @parentCoachSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Helping little minds grow together!'**
  String get parentCoachSubtitle;

  /// No description provided for @smartnestAiForHome.
  ///
  /// In en, this message translates to:
  /// **'SmartNest AI for Home'**
  String get smartnestAiForHome;

  /// No description provided for @parentAccountNeeded.
  ///
  /// In en, this message translates to:
  /// **'Parent account needed'**
  String get parentAccountNeeded;

  /// No description provided for @teacherAccountNeeded.
  ///
  /// In en, this message translates to:
  /// **'Teacher account needed'**
  String get teacherAccountNeeded;

  /// No description provided for @demonstration.
  ///
  /// In en, this message translates to:
  /// **'Demonstration'**
  String get demonstration;

  /// No description provided for @roleSelectionPrompt.
  ///
  /// In en, this message translates to:
  /// **'How Will You Use SmartNest?'**
  String get roleSelectionPrompt;

  /// No description provided for @roleSelectionSubtitlePrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose your place in our learning community.'**
  String get roleSelectionSubtitlePrompt;

  /// No description provided for @imAParent.
  ///
  /// In en, this message translates to:
  /// **'I\'m a Parent'**
  String get imAParent;

  /// No description provided for @imATeacher.
  ///
  /// In en, this message translates to:
  /// **'I\'m a Teacher'**
  String get imATeacher;

  /// No description provided for @parentCardDesc.
  ///
  /// In en, this message translates to:
  /// **'Stay connected with your child\'s daily nursery experiences.'**
  String get parentCardDesc;

  /// No description provided for @teacherCardDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your classroom and celebrate every child\'s learning journey.'**
  String get teacherCardDesc;

  /// No description provided for @childLearningSummary.
  ///
  /// In en, this message translates to:
  /// **'Child learning summary'**
  String get childLearningSummary;

  /// No description provided for @studentManagementFeature.
  ///
  /// In en, this message translates to:
  /// **'Student management'**
  String get studentManagementFeature;

  /// No description provided for @lessonPlanningFeature.
  ///
  /// In en, this message translates to:
  /// **'Lesson planning'**
  String get lessonPlanningFeature;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'si', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'si':
      return AppLocalizationsSi();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
