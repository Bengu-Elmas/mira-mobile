# MIRA · Mind & Recall Assistant

MIRA is a Flutter app that helps older adults and people with memory difficulties plan daily routines, check what they have already done, and find important personal information. A family member or caregiver can help set up the app on the same device.

Developed for the **Mobile Application Programming** course at **İstanbul Beykent University, Department of Computer Engineering**.

> **Demo access** · Enter a sample mobile number such as `+90 5XX XXX XX XX`, replacing each X with a digit. Use **`123456`** on the verification screen. No SMS is sent. Please use fictional information only.

## What you can do

The Home screen shows the current date and time, a greeting, and today's progress. Three category cards keep related reminders together.

| Category | Example reminder |
| --- | --- |
| Medication & Health | Check tomorrow’s appointment time |
| Daily Routines | Water the plants |
| Activities & Communication | Call a friend |

- **Plan a reminder.** Choose a name, time, repeat days and category. Add an optional description.
- **Track today's tasks.** Mark a reminder complete or undo it. Both the category and Home progress indicators update. Reminders scheduled for other days stay available under **Other days**.
- **Make changes.** Edit a reminder, move it to another category or delete it after confirmation. If you leave a form with unsaved changes, MIRA asks whether to keep editing.
- **Find personal details.** Open **My Info** to copy an address, view contact details, or review allergies, hearing and eyesight information. Choose which health reminders appear under **Medications I take**.
- **Adjust readability.** Choose from three text sizes, enable high contrast, switch between light and dark themes, or select a 12-hour or 24-hour clock. The time picker follows the selected clock format.

## Run locally

Use a Flutter SDK that includes Dart `^3.13.4`, as specified in [pubspec.yaml](pubspec.yaml). Start an Android emulator or connect a device with USB debugging enabled.

From the project root, run

```sh
flutter doctor
flutter pub get
flutter run
```

In Android Studio, open the folder containing `pubspec.yaml`, select **Pub get**, choose a device and run [lib/main.dart](lib/main.dart).

### Try the main flow

1. Open **Log In** and enter a sample Turkish mobile number. Alternatively, choose **Sign Up** to start with a new profile.
2. Enter `123456` and tap **Verify code**.
3. Tap **Add Reminder**. Enter “Call a friend”, select a time and include today in **Repeat**.
4. Choose **Activities & Communication** and tap **Save Reminder**.
5. Open the category and mark the reminder complete. Return to **Home** to check the updated count.
6. In **Settings**, select **24-hour**. Edit the reminder and open its time picker. The hours now run from 00 to 23 without an AM/PM selector.

## Data and demo limits

MIRA is an academic frontend prototype. It does not connect to an account server.

| Feature | Current behavior |
| --- | --- |
| Sign-in | The app validates the phone number format and checks a fixed code locally. It does not verify identity. |
| Profile and reminders | Profile edits, reminders and completion records stay in memory for the current session. Logging out or restarting the app clears those changes. |
| Preferences | The app saves display, time and alarm preferences on the device using `shared_preferences`. |
| Alarms and calls | Alarm options are configurable, but the app does not schedule system notifications or ring alarms. Contact and emergency buttons open previews without placing calls. |
| Delete account | After confirmation, the app resets local preferences and ends the demo session. |

The in-app **Privacy Policy** and **Terms of Service** distinguish the current prototype from a proposed online service. Do not rely on the prototype for medication alerts or emergency assistance.

## Code guide

MIRA uses Flutter Material widgets, Dart, Lexend through `google_fonts`, and `flutter_svg` for the logo. Images and icons are stored in [assets/mira/](assets/mira/).

| Area | Main files |
| --- | --- |
| Startup and navigation | [main.dart](lib/main.dart) |
| Account screens | [login_screen.dart](lib/login_screen.dart), [sign_up_screen.dart](lib/sign_up_screen.dart), [verification_screen.dart](lib/verification_screen.dart) |
| Daily plan and progress | [home_screen.dart](lib/home_screen.dart), [reminder_list_screen.dart](lib/reminder_list_screen.dart) |
| Create and edit reminders | [add_reminder_screen.dart](lib/add_reminder_screen.dart) |
| Personal information | [my_info_screen.dart](lib/my_info_screen.dart) |
| Accessibility and preferences | [settings_screen.dart](lib/settings_screen.dart), [mira_preferences.dart](lib/mira_preferences.dart) |
| Privacy and terms | [policy_screen.dart](lib/policy_screen.dart) |

## Development checks

```sh
flutter analyze
flutter test
```

## Project team

- Hande Kaya
- Bengü Elmas
- Zehra Aslan
