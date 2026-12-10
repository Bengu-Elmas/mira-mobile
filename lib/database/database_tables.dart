class DatabaseTables {
  
  static const String createUsers = '''
    CREATE TABLE Users (
      Id INTEGER PRIMARY KEY AUTOINCREMENT,
      FullName TEXT NOT NULL,
      Gender TEXT NOT NULL
        CHECK (Gender IN ('Female', 'Male', 'Other')),
      BirthDate TEXT NOT NULL,
      PhoneNumber TEXT NOT NULL UNIQUE,
      Address TEXT,
      CreatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
    )
  ''';

  
  static const String createCategories = '''
    CREATE TABLE Categories (
      Id INTEGER PRIMARY KEY,
      Name TEXT NOT NULL UNIQUE
    )
  ''';

    // 3. Reminders Table
  static const String createReminders = '''
    CREATE TABLE Reminders (
      Id INTEGER PRIMARY KEY AUTOINCREMENT,
      UserId INTEGER NOT NULL,
      CategoryId INTEGER NOT NULL,
      Name TEXT NOT NULL,
      ReminderTime TEXT NOT NULL,
      Description TEXT,
      CreatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      UpdatedAt TEXT,
      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE,
      FOREIGN KEY (CategoryId) REFERENCES Categories(Id)
        ON DELETE RESTRICT
    )
  ''';

    // 4. ReminderDays Table
  static const String createReminderDays = '''
    CREATE TABLE ReminderDays (
      ReminderId INTEGER NOT NULL,
      DayOfWeek INTEGER NOT NULL
        CHECK (DayOfWeek BETWEEN 1 AND 7),
      PRIMARY KEY (ReminderId, DayOfWeek),
      FOREIGN KEY (ReminderId) REFERENCES Reminders(Id)
        ON DELETE CASCADE
    )
  ''';

    // 5. ReminderCompletions Table
  static const String createReminderCompletions = '''
    CREATE TABLE ReminderCompletions (
      ReminderId INTEGER NOT NULL,
      CompletionDate TEXT NOT NULL,
      CompletedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (ReminderId, CompletionDate),
      FOREIGN KEY (ReminderId) REFERENCES Reminders(Id)
        ON DELETE CASCADE
    )
  ''';

    // 6. EmergencyContacts Table
  static const String createEmergencyContacts = '''
    CREATE TABLE EmergencyContacts (
      Id INTEGER PRIMARY KEY AUTOINCREMENT,
      UserId INTEGER NOT NULL,
      FullName TEXT NOT NULL,
      Relationship TEXT NOT NULL,
      PhoneNumber TEXT NOT NULL,
      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE
    )
  ''';

    // 7. MedicalConditions Table
  static const String createMedicalConditions = '''
    CREATE TABLE MedicalConditions (
      Id INTEGER PRIMARY KEY AUTOINCREMENT,
      UserId INTEGER NOT NULL,
      ConditionName TEXT NOT NULL,
      Notes TEXT,
      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE
    )
  ''';

    // 8. Allergies Table
  static const String createAllergies = '''
    CREATE TABLE Allergies (
      Id INTEGER PRIMARY KEY AUTOINCREMENT,
      UserId INTEGER NOT NULL,
      AllergyType TEXT NOT NULL
        CHECK (AllergyType IN ('Drug', 'Food')),
      AllergenName TEXT NOT NULL,
      Notes TEXT,
      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE
    )
  ''';

    // 9. MedicalDetails Table
  static const String createMedicalDetails = '''
    CREATE TABLE MedicalDetails (
      UserId INTEGER PRIMARY KEY,
      HearingDetails TEXT,
      EyesightDetails TEXT,
      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE
    )
  ''';

    // 10. Medications Table
  static const String createMedications = '''
    CREATE TABLE Medications (
      Id INTEGER PRIMARY KEY AUTOINCREMENT,
      UserId INTEGER NOT NULL,
      MedicationName TEXT NOT NULL,
      Dosage TEXT NOT NULL,
      Schedule TEXT NOT NULL,
      Notes TEXT,
      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE
    )
  ''';

    // 11. UserSettings Table
  static const String createUserSettings = '''
    CREATE TABLE UserSettings (
      UserId INTEGER PRIMARY KEY,

      FontSize TEXT NOT NULL DEFAULT 'Medium'
        CHECK (FontSize IN ('Small', 'Medium', 'Large')),

      HighContrast INTEGER NOT NULL DEFAULT 0
        CHECK (HighContrast IN (0, 1)),

      Appearance TEXT NOT NULL DEFAULT 'Light'
        CHECK (Appearance IN ('Light', 'Dark')),

      AlarmSound TEXT NOT NULL DEFAULT 'Gentle Bell',

      AlarmDuration INTEGER NOT NULL DEFAULT 30
        CHECK (AlarmDuration > 0),

      KeepReminderVisible INTEGER NOT NULL DEFAULT 0
        CHECK (KeepReminderVisible IN (0, 1)),

      TimeFormat TEXT NOT NULL DEFAULT '24h'
        CHECK (TimeFormat IN ('12h', '24h')),

      FOREIGN KEY (UserId) REFERENCES Users(Id)
        ON DELETE CASCADE
    )
  ''';

  
}
