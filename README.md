<p align="center">
  <img src="assets/mira/logo.svg" alt="MIRA logo" width="140">
</p>

<h1 align="center">MIRA · Mind &amp; Recall Assistant</h1>

<p align="center">A daily reminder app for people living with Alzheimer’s disease and others who need support with everyday routines.</p>

MIRA brings today's tasks, personal information and emergency contacts together on one device. Someone checking whether they have already taken their morning medication can open **Medication & Health**, see what they marked as complete and check what comes next. A family member or caregiver can help set up the daily plan on the same device.

We built MIRA for the **Mobile Application Programming** course in the Department of Computer Engineering at Istanbul Beykent University. The app combines a Flutter interface with a local SQLite database and Android alarms.

## Screens and features

| Screen | What you can do |
| --- | --- |
| [Sign Up](lib/sign_up_screen.dart) | Create a profile with a full name, Turkish mobile number, gender and date of birth. Review and accept the terms and privacy policy. |
| [Log In](lib/login_screen.dart) | Enter the phone number of an account already registered on this device. |
| [Verification](lib/verification_screen.dart) | Enter the six-digit demo code to finish registration or sign in. |
| [Home](lib/home_screen.dart) | Check the date, current time and daily progress. Open a category to see its reminders. |
| [Reminder List](lib/reminder_list_screen.dart) | Review today's tasks, mark them complete or undo a checkmark. Find reminders scheduled for other days under **Other days**. |
| [Add and Edit Reminder](lib/add_reminder_screen.dart) | Set a name, time, repeat days and category. Add an optional description, move a reminder to another category or delete it after confirmation. |
| [My Info](lib/my_info_screen.dart) | Copy an address, review emergency contacts, update medical history and select which reminders appear under **Medications I take**. |
| [Settings](lib/settings_screen.dart) | Adjust font size, contrast, theme and clock format. Preview an alarm sound, choose its duration and decide whether reminders stay visible. Log out or delete the local account. |
| [Terms of Service and Privacy Policy](lib/policy_screen.dart) | Read each document from the registration flow. |

### Daily reminders

MIRA groups reminders into three categories. Each reminder can repeat on selected days of the week.

| Category | Example | Schedule |
| --- | --- | --- |
| Medication & Health | Take your vitamins | Monday at 09:00 |
| Daily Routines | Water the plants | Wednesday and Saturday at 10:00 |
| Activities & Communication | Call a friend | Sunday at 16:30 |

Checking off a task updates both the category count and the Home progress indicator. MIRA records completion by date, so finishing a recurring task today leaves its next occurrence on the schedule.

## Run MIRA locally

Use a Flutter SDK with Dart `^3.13.4`, as specified in [pubspec.yaml](pubspec.yaml). Start an Android emulator or connect an Android device with USB debugging enabled. The alarm integration uses native Android code.

```bash
git clone https://github.com/Bengu-Elmas/mira-mobile.git
cd mira-mobile
flutter doctor
flutter pub get
flutter run
```

### First run

1. Select **Sign Up** and enter fictional profile information. Use a sample Turkish mobile number in the format `+90 5XX XXX XX XX`, replacing each X with a digit.
2. Accept the terms and enter **`123456`** on the verification screen. MIRA checks this code locally. No SMS is sent.
3. Allow notifications and exact alarms when Android prompts you. If you skip a permission, check the app's Android settings before testing alarms.
4. Select **Add Reminder**, enter “Water the plants,” choose **Daily Routines** and include today in the repeat days. Set the time a few minutes ahead and save.
5. When the reminder appears, open the category and mark the task complete. Return to **Home** to check the updated count.
6. Close and reopen MIRA to check the saved session and progress. After logging out, use **Log In** with the same number and demo code.

## How the app works

### Frontend

The Flutter screens use Material widgets, Lexend typography through `google_fonts` and SVG artwork through `flutter_svg`. [main.dart](lib/main.dart) loads preferences and checks for a saved user before opening Log In or Home. [mira_preferences.dart](lib/mira_preferences.dart) manages display and alarm preferences across screens.

### Local backend

The backend runs on the device. Screens call Dart services, which use repositories to read and write SQLite records. The app uses `shared_preferences` for the current session identifier and local preferences.

| Component | Responsibility |
| --- | --- |
| [Database](lib/database/) | Opens the SQLite database through `sqflite` and defines the tables. |
| [Models](lib/models/) | Represents application data as Dart objects. |
| [Repositories](lib/repositories/) | Handles database queries and writes for the service layer. |
| [Authentication](lib/services/auth_service.dart) | Validates phone numbers, registers local users, checks the demo code and restores or ends sessions. |
| [Reminders](lib/services/reminder_service.dart) and [completion tracking](lib/services/reminder_completion_service.dart) | Manage schedules, retrieve reminders for a date and record completed tasks for the signed-in user. |
| [Profile](lib/services/my_info_service.dart), [medical information](lib/services/medical_info_service.dart), [medications](lib/services/medication_service.dart) and [contacts](lib/services/emergency_contact_service.dart) | Load and save the sections of My Info. |
| [Settings](lib/services/settings_service.dart) | Loads and saves preferences for each user. |
| [Notifications](lib/services/notification_service.dart) and [alarms](lib/services/alarm_service.dart) | Handle Android permissions, reminder scheduling, cancellation and alarm sound previews. |

### Android alarms

When a user changes a reminder, the reminder service updates its saved schedule and replaces the associated notifications. The notification service communicates with [native Android code](android/app/src/main/) through the `mira/alarm` platform channel. The app uses `flutter_local_notifications`, `timezone` and `flutter_timezone` for notification and local time handling.

## Demo limitations

- Accounts, health information and reminders stay on the device. Signing in with the same phone number on another phone does not synchronize data or provide remote caregiver access.
- The fixed verification code is for classroom demonstrations. It does not verify ownership of a phone number. Use fictional data only.
- Contact buttons show a call preview. They do not place an emergency call.
- Alarm delivery depends on Android permissions and device settings. MIRA is an academic project and should not be relied on for medication safety or emergency assistance.

## Development checks

```bash
flutter analyze
flutter test
```

The [test directory](test/) contains the standard Flutter tests. Additional [service checks](lib/tests/) cover authentication, reminders, completion tracking, medical information, contacts, settings and alarms. Run the first-run walkthrough on Android to check notification delivery and sound on a device.

## Project team and credits

MIRA was developed by **[Hande Kaya](https://github.com/Hande-kaya)**, **[Bengü Elmas](https://github.com/Bengu-Elmas)** and **[Zehra Aslan](https://github.com/zehraas)**.


### Who built what

| Team member | Contributions |
| --- | --- |
| [Bengü Elmas](https://github.com/Bengu-Elmas) | UI/UX design and the Flutter screens |
| [Zehra Aslan](https://github.com/zehraas) | SQLite database, authentication, reminders, completion tracking, notifications and alarms |
| [Hande Kaya](https://github.com/Hande-kaya) | [Emergency contacts](lib/services/emergency_contact_service.dart), [medical information](lib/services/medical_info_service.dart), [medications](lib/services/medication_service.dart) and [settings](lib/services/settings_service.dart): the services, repositories and service checks behind **My Info** and **Settings** |
