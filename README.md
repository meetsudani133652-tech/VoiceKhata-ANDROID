# Voice Digital Khata

Voice-first, offline-first Android ledger for shopkeepers. Say one sentence in Gujarati, Hindi,
English or a mix ("Ramesh ne 200 rupiya udhar diya") and the credit or payment entry is prepared
for you to confirm. This is the **Must-have MVP (FR-01 to FR-14)** of the Project Document.

## Run it

1. Open this folder in **Android Studio** (Koala or newer, JDK 17). It generates the Gradle wrapper
   and downloads dependencies on first sync.
2. Run on a phone or emulator with Google speech services (API 26+).
3. Sign in with any 10 digit number. **Without Firebase the app runs in demo mode: OTP is `123456`**,
   all data stays on the phone, and cloud sync is switched off.

### Turn on real OTP login and cloud sync (optional)
1. Create a Firebase project, add an Android app with package `com.voicekhata`.
2. Enable **Authentication → Phone** and create a **Firestore** database.
3. Put the downloaded `google-services.json` in `app/` and sync Gradle. Add your debug SHA-1/SHA-256
   in Firebase for phone auth. Nothing else changes: the app detects the file.
4. Suggested Firestore rule: `match /shops/{uid}/{document=**} { allow read, write: if request.auth.uid == uid; }`

### Run the parser tests (no Android needed)
`./gradlew :app:testDebugUnitTest`. The parser package has no Android dependencies, so these tests are
plain JUnit: the five example sentences of section 10.2, Devanagari and Gujarati script, spoken numbers
("dedh sau", "sade teen sau"), due dates, name matching and the trust rules.

## How it maps to the document

| Req | Where |
|---|---|
| FR-01 login + language | `ui/LoginScreen`, `ui/AuthViewModel`, `auth/AuthGateway` |
| FR-02 customers | `ui/CustomersScreen`, `CustomerDialog` |
| FR-03 manual entry | the confirmation card opened empty (`ConfirmScreen`) |
| FR-04 voice entry | `ui/VoiceScreen`, `ui/VoiceViewModel`, `voice/SpeechEngine` |
| FR-05 numbers and scripts | `parser/NumberParser`, `parser/TextNorm` (Translit), `parser/Lex` |
| FR-06 intent, name, amount, due date | `parser/EntryParser` |
| FR-07 fuzzy name + picker | `parser/NameMatcher`, `CustomerChooser` in `ConfirmScreen` |
| FR-08 confirmation card | `ui/ConfirmScreen`, `ui/ConfirmViewModel` (the only writer to the ledger) |
| FR-09 append-only | `data/KhataRepository.reverse` + SQLite triggers in `data/KhataDatabase` |
| FR-10 ledger + running balance | `ui/LedgerScreen`, `ui/LedgerViewModel` |
| FR-11 dashboard | `ui/HomeScreen`, `ui/HomeViewModel` |
| FR-12 offline + sync | Room is the source of truth; `sync/SyncWorker` (WorkManager, idempotent) |
| FR-13 reminders | `util/ReminderSender` (WhatsApp deep link, else SMS app, text prefilled) |
| FR-14 PIN / fingerprint | `ui/LockScreen`, `util/SecureStore` (encrypted, PBKDF2) |
| FR-16, 19, 20 (Should) already in | balance question answered aloud, amount read aloud, push-to-talk, noise warning |

Gujarati fallback: if the phone has no Gujarati recognizer the app retries with Hindi; if the cloud
engine has no connection it retries with the offline engine.

## Added after the first version

| Feature | Where |
|---|---|
| Several entries in one sentence ("Ramesh ne 200 udhar aur Suresh ne 100 jama") | `parser/MultiEntryParser.kt`, queue in `KhataApp.kt`, one confirm card per entry |
| Voice undo ("last entry cancel karo") adds a reversing entry | `Intent.UNDO` in `EntryParser`, `VoiceViewModel`, `KhataRepository.reverse` |
| On-device speech (Vosk, Hindi/Gujarati/English models downloaded from Settings) | `voice/VoskEngine.kt`, `voice/VoskModels.kt`, `voice/SpeechRouter` |
| Day-before and due-day notifications | `reminders/DueReminderWorker.kt`, `logic/DueReminders.kt` |
| Import a customer from Contacts (no contacts permission) and add a photo | `util/ContactImport.kt`, `util/PhotoStore.kt` |
| Staff logins with their own PIN, owner/staff roles, append-only activity log | `data/Staff` + `ActivityLog`, `ui/ActivityScreen.kt` |
| Multiple shops, one database each | `logic/Shops.kt`, `AppContainer.switchShop`, Settings > Shops |
| PDF or image statement shared to WhatsApp | `logic/Statement.kt`, `util/StatementExporter.kt` |
| Reports: credit given vs collected for 7/30/90 days, bar chart, CSV export | `logic/Reports.kt`, `ui/ReportsScreen.kt` |
| Chase list: overdue customers first, with a payer reliability score | `logic/Reliability.kt`, `ui/ChaseScreen.kt` |
| Backup to a JSON file and restore into an empty shop (no PINs or staff inside) | `logic/Backup.kt`, `logic/MiniJson.kt`, Settings > Backup |
| UPI pay link added to reminders (set your UPI id in Settings) | `logic/Upi.kt`, `util/ReminderText.kt` |
| Smart insights on Home: expected collections this week, week-on-week trend, overdue count | `logic/Insights.kt`, `KhataRepository.insights`, `InsightsCard` in `ui/HomeScreen.kt` |
| Credit limits (per customer) with warnings: over limit, near limit, unusually large, slow payer. Warnings never block saving | `logic/CreditRisk.kt`, `Customer.creditLimit` (DB v3), `RiskCard` in `ui/ConfirmScreen.kt` |
| Voice business assistant ("aaj kitna udhar diya", "sabse zyada kiska baaki hai") | `logic/Business.kt`, `VoiceViewModel.process`, `BizCard` in `ui/VoiceScreen.kt` |
| Two ways to add an entry, side by side on Home: Speak or Type (also "Type instead" on the voice screen) | `EntryModeBar` in `ui/HomeScreen.kt`, `ui/VoiceScreen.kt`, `ui/ConfirmScreen.kt` |
| Whole-app language switch (English, Hindi, Gujarati): screens, notifications, dates, spoken answers, reminders | `AppCompatDelegate` locales in `AuthViewModel`/`SettingsViewModel`, `util/LocaleContext.kt`, `res/xml/locales_config.xml` |
| Promise to pay: record "will pay Friday", status shows waiting / due today / partly paid / missed from the payments that follow (database v5) | `logic/MoreFeatures.kt` (Promises), `ui/PromiseUi.kt`, `PayPromise` in `data/Entities.kt` |
| Item-wise credit: notes like "2 kg sugar 90, tea 45" are read, and the ledger shows what each customer usually buys | `logic/MoreFeatures.kt` (ItemCredit), line in `PromiseSection` |
| Today's close: credit given, money received, change in pending dues, biggest dues, shared as text | `logic/MoreFeatures.kt` (DayClose), card at the top of `ui/ReportsScreen.kt` |
| Remind several: one sheet of who is worth a reminder now (big due, quiet 15+ days, not reminded in 3 days) | `logic/MoreFeatures.kt` (BulkReminders), button in `ui/ChaseScreen.kt` |
| Same as last time: say "Ramesh same as last time" / "Ramesh ko pehle jaisa" / "Ramesh aagal jevu" and the newest entry is repeated on the confirm card | `logic/MoreFeatures.kt` (Repeat), `ui/VoiceViewModel.kt` |
| Staff permissions: the owner ticks what each staff member may do (add entries, add or edit customers, cancel entries, reminders and calls, reports, sharing) and sets a largest amount per entry; checked on screens and again in the repository (database v6) | `logic/Permissions.kt`, `data/Session.kt`, `data/KhataRepository.kt`, `ui/AccessUi.kt` (StaffAccessDialog), Settings > Staff > Access |
| Voice lock: the app learns a person's voice from three sentences (Vosk speaker model, on-device) and refuses voice entries and questions from other voices; the owner can require it per staff member; refused attempts appear in the activity log. A safety net, not a guarantee: a recording of the voice could fool it | `logic/VoicePrint.kt`, `voice/VoskEngine.kt`, `voice/VoskModels.kt`, `ui/VoiceLockViewModel.kt`, `ui/AccessUi.kt` (VoiceLockGroup), Settings > Voice lock |
| Shop code and staff sign-in: every shop gets a unique code (VK-XXXX-XXXX, shown and shareable in Settings > Shops); staff sign in with shop code + name + password (6+ characters) and can only open that shop; wrong tries lock the form for longer each time; the owner can reset a staff password | `logic/ShopCode.kt`, `ui/StaffLoginUi.kt`, `ui/StaffLoginViewModel.kt`, `ui/LockScreen.kt` (Staff sign-in link) |
| Call a customer from the app using the number saved in Khata (no phone contact needed); every call is logged | `logic/Calls.kt`, `ui/Caller.kt`, call buttons in `LedgerScreen`, `CustomersScreen`, `ChaseScreen` |
| Voice commands: "Ramesh ko call karo", "Ramesh ko reminder bhejo" (always confirmed with a tap) | `logic/Commands.kt`, `VoiceViewModel.process`, `ActCard` in `ui/VoiceScreen.kt` |
| Smart auto-reminders: a daily notification of who is overdue and due a reminder; slow payers are reminded twice as often | `logic/Nudges.kt`, `reminders/NudgeWorker.kt`, Settings > Smart auto-reminders, "Reminder due" mark in `ui/ChaseScreen.kt` |
| Reminder language per customer (Gujarati, Hindi, English or the app's language) | `Customer.language` (DB v4), `util/ReminderText.kt`, `CustomerDialog` |
| Home-screen widget: total to receive (hidden by default, as a widget is visible without the PIN) and a Speak shortcut | `widget/KhataWidget.kt`, `res/layout/widget_khata.xml`, Settings > Home-screen widget |
| First-run tour (4 pages, reopen from Settings > How it works) | `ui/TourScreen.kt`, route `TOUR` in `ui/KhataNav.kt` |
| Empty states that say what to do next (Customers, Chase, Ledger) | `EmptyState` in `ui/Polish.kt` |
| Plain-language hint under Credit / Payment, time-of-day greeting, "Saved" confirmation on Home | `ui/ConfirmScreen.kt`, `ui/HomeScreen.kt`, `SavedPill` in `ui/Polish.kt` |
| Voice waveform that follows your voice; cards that press in; lists that animate when they change | `Waveform`, `pressClickable` in `ui/Polish.kt`, `animateItem()` in the lists |
| Motion: counting amounts, press-in buttons with haptics, screen transitions | `AnimatedRupees` and `BigButton` in `ui/Components.kt`, `ui/KhataNav.kt` |

The logic parts (`parser/`, `logic/`) are plain Kotlin and covered by 158 JVM unit tests (`scripts/runtests.sh`, no Android SDK needed). The Android parts
(screens, Vosk, notifications, PDF drawing) have not been compiled or run; open the project in Android Studio
and fix any first-build errors before relying on them.

**Look and feel:** "Obsidian & Gold" (dark, the default) and "Ivory & Emerald" (light), switchable in Settings > Theme (Dark / Light / Match phone). Tokens are in `ui/Theme.kt`; the logo is in `res/drawable/ic_launcher_*.xml`. Mock-ups: `docs/ui_mockups.png`.

## Not in this MVP
FR-15 due-date alarms, FR-17 PDF/CSV export, FR-18 restore from cloud (backup upload exists),
FR-21/22 (Could), the Reports screen, and the optional ML tagger / Whisper engine.
`dueDate` is stored and shown, and `reliabilityScore` is a reserved column.

## Known simplifications
- Amounts are whole rupees (as in the existing data model); a spoken decimal is rounded.
- "kal" is read as tomorrow (due date). "aaj" is not treated as a due date.
- Shop names and language live in preferences. Each shop is its own database file (`khata.db`, `khata_s2.db`...) and its own Firestore document (`shops/{uid}` for the first, `shops/{uid}_s2` for the next), so the suggested rule above still works.
- Smart reminders and sync act on the shop that is open when they run.
- Whisper is not included; on-device recognition uses Vosk.
- Cloud document ids are the local row ids, which suits one phone per account.
- Keyword lists in `parser/Lex.kt` are the starting set; tune them on the 200 sentence recording set.
- There is no sign-out (the ledger is append-only and would need a deliberate wipe flow).
