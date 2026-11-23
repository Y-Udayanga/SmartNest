<div align="center">

  <img src="assets/branding/smartnest_app_icon.png" width="128" height="128" alt="SmartNest App Icon" />

  # 🪺 SmartNest

  ### **Next-Generation Preschool Management & AI Growth Companion**

  <p align="center">
    A comprehensive, secure, and trilingual ecosystem connecting <b>Educators</b>, <b>Parents</b>, and <b>Preschool Administrators</b> with real-time updates, developmental milestones, and Google Gemini AI insights.
  </p>

  <!-- Badges -->
  <p align="center">
    <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase" />
    <img src="https://img.shields.io/badge/Cloud_Firestore-FFA000?style=for-the-badge&logo=firebase&logoColor=white" alt="Firestore" />
    <img src="https://img.shields.io/badge/Google_Gemini_AI-8E75B2?style=for-the-badge&logo=googlecloud&logoColor=white" alt="Gemini AI" />
    <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-4CAF50?style=for-the-badge" alt="Platforms" />
    <img src="https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge" alt="License" />
  </p>

  <p align="center">
    <a href="#-key-features"><b>Explore Features</b></a> •
    <a href="#-system-architecture"><b>Architecture</b></a> •
    <a href="#-getting-started"><b>Installation</b></a> •
    <a href="#-ai-assistant-suite"><b>AI Suite</b></a> •
    <a href="#-security--privacy"><b>Security</b></a> •
    <a href="#-localization--theming"><b>Localization</b></a>
  </p>

  <img src="assets/auth/login_treehouse.png" alt="SmartNest Banner" width="85%" style="border-radius: 16px; box-shadow: 0 8px 24px rgba(0,0,0,0.12);" />

</div>

---

## 🌟 Executive Overview

**SmartNest** bridges early childhood education and modern digital connectivity. It replaces fragmented paper records, manual attendance sheets, and disconnected chat groups with a single, highly intuitive digital hub. 

Engineered with **Flutter** and **Google Firebase**, SmartNest offers **Role-Based Access Control (RBAC)** across three specialized dashboards, accompanied by private, real-time messaging, comprehensive child development tracking, automated billing, and an integrated **Google Gemini AI** copilot for tailored lesson planning and parent coaching.

---

## 🚀 Key Modules & Capabilities

<table>
  <tr>
    <td width="33%" align="center">
      <h3>👨‍👩‍👧<br/><b>Parent Portal</b></h3>
    </td>
    <td width="33%" align="center">
      <h3>👩‍🏫<br/><b>Teacher Suite</b></h3>
    </td>
    <td width="33%" align="center">
      <h3>🏛️<br/><b>Admin Command</b></h3>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <ul>
        <li><b>Child Overview & Journey:</b> Track real-time daily activity logs, meals, naps, and participation photos.</li>
        <li><b>Growth Passport:</b> Monitor milestones across 6 cognitive, creative, and physical learning domains.</li>
        <li><b>Attendance Calendar:</b> Detailed historical records, clock-in/out timestamps, and excused absences.</li>
        <li><b>Fees & Invoices:</b> Clear fee statements, payment histories, and instant receipt verification.</li>
        <li><b>Events & RSVPs:</b> Nursery calendar integration, field trip notices, and RSVP management.</li>
        <li><b>Parent Coach AI:</b> Milestone-tailored home play activities and child development suggestions.</li>
      </ul>
    </td>
    <td valign="top">
      <ul>
        <li><b>Attendance Marking:</b> Fast, one-tap morning roll calls with presence, tardiness, and absence reasons.</li>
        <li><b>Daily Activity Logger:</b> Record meals, potty breaks, mood, and educational milestones with photo tags.</li>
        <li><b>Lesson Planning:</b> Weekly interactive schedule builder with standard-aligned learning objectives.</li>
        <li><b>Development Observations:</b> Record qualitative student observations with growth indicators.</li>
        <li><b>Monthly Reports:</b> Automated progress summaries with teacher insights and parent notes.</li>
        <li><b>Teacher Copilot AI:</b> Instant lesson suggestions, circle time themes, and storytelling prompts.</li>
      </ul>
    </td>
    <td valign="top">
      <ul>
        <li><b>Classroom Allocation:</b> Manage classrooms, age groups, capacity limits, and lead teacher assignments.</li>
        <li><b>Staff Directory:</b> Onboard educators, manage qualifications, contact info, and room allocations.</li>
        <li><b>Student Enrollment:</b> Secure child profiles, emergency contacts, medical notes, and guardian links.</li>
        <li><b>Fee Management:</b> Invoice generation, payment tracking, balance reconciliation, and receipts.</li>
        <li><b>Nursery Analytics:</b> Real-time enrollment numbers, student-teacher ratios, and operational summaries.</li>
      </ul>
    </td>
  </tr>
</table>

---

## 🤖 Gemini-Powered AI Assistant Suite

SmartNest features an embedded AI assistant engine powered by the **Google Gemini Live API**, designed specifically for early childhood education:

```
                               ┌─────────────────────────────────┐
                               │     Google Gemini 1.5 Pro       │
                               └────────────────┬────────────────┘
                                                │
                 ┌──────────────────────────────┼──────────────────────────────┐
                 │                              │                              │
                 ▼                              ▼                              ▼
     ┌───────────────────────┐      ┌───────────────────────┐      ┌───────────────────────┐
     │  Activity Generator   │      │    Story Generator    │      │     Parent Coach      │
     ├───────────────────────┤      ├───────────────────────┤      ├───────────────────────┤
     │ Curates play-based    │      │ Interactive bedtime   │      │ Evidence-backed       │
     │ learning exercises    │      │ stories with values,  │      │ developmental answers │
     │ with materials list,  │      │ tailored characters,  │      │ & positive guidance   │
     │ steps, & safety notes │      │ and moral questions   │      │ for toddler hurdles   │
     └───────────────────────┘      └───────────────────────┘      └───────────────────────┘
```

- **✨ Clean UI Guarantee**: Raw markdown markers (`#`, `*`, `_`) are filtered and styled directly into native Flutter chat bubbles and structured cards.
- **🛡️ Guardrails & Child Safety**: Built-in prompts ensure suggestions are non-clinical, encouraging, safe, and aligned with standard preschool learning frameworks.
- **⚡ Offline Graceful Fallbacks**: In the event of network disruption, SmartNest seamlessly shifts to offline demonstration templates without interrupting the educator or parent.

---

## 💬 Real-Time Messaging & Security

<div align="center">
  <img src="assets/auth/register_garden.png" alt="SmartNest Registration & Security" width="70%" style="border-radius: 12px; margin-bottom: 12px;" />
</div>

- **Participant-Scoped Firestore Security Rules**: Only verified participants (guardian or assigned educator) can read or post to a conversation thread.
- **Nursery Isolation**: Data is strictly sandboxed by `nurseryId`. Multi-tenant security prevents cross-nursery leakage.
- **Live Search & Filter**: Real-time filtering across child names, contact names, and recent messages with unread badge counters.
- **Dual Session Verification**: Identity is validated both via Firebase Auth custom claims and Firestore private user profiles (`users/{uid}`).

---

## 🌍 Trilingual Localization & Accessibility

SmartNest is crafted for diverse, multilingual school communities:

| Language | Code | Native Name | Status |
| :--- | :---: | :---: | :---: |
| **English** | `en` | English | Full Coverage (Default) |
| **Sinhala** | `si` | සිංහල | 100% Native Strings |
| **Tamil** | `ta` | தமிழ் | 100% Native Strings |

- **Instant Switching**: Switch language at any moment through the unified header icon without restarting the application.
- **Persistent Preference**: Stored locally in encrypted preferences.
- **High-Contrast Dark & Light Theme**: Custom `SmartNestPalette` ensures WCAG 2.1 AA compliant color contrast across form inputs, modal sheets, and dashboards in both Light and Dark modes.

---

## 📂 Project Structure

```bash
SmartNest/
├── android/                   # Native Android configuration & Gradle build scripts
│   └── app/
│       ├── build.gradle.kts   # Android build setup & SDK versions
│       └── google-services.json # (Local only, GitIgnored)
├── assets/                    # Static branding & illustrations
│   ├── auth/                  # Treehouse & garden login graphics
│   └── branding/              # App icon, badges, & logo assets
├── firestore.rules            # Cloud Firestore security rules (Production-hardened)
├── firestore.indexes.json      # Firestore composite indexes for queries & sorting
├── lib/
│   ├── core/                  # Core infrastructure, themes, & services
│   │   ├── config/            # App Check, Gemini, & Dashboard data policies
│   │   ├── services/          # Firebase, Locale, & Live repository coordinators
│   │   ├── theme/             # Light/Dark palettes, typography, & system overlays
│   │   └── widgets/           # Global App Bar, Footer, & shared UI components
│   ├── data/                  # Shared data models, seeds, & mock repositories
│   ├── features/              # Feature modules (Domain-driven architecture)
│   │   ├── admin/             # Nursery administration, classrooms, staff, & fees
│   │   ├── ai/                # Gemini AI activities, story generator, & parent coach
│   │   ├── auth/              # Role selection, Login, Register, & Password recovery
│   │   ├── communication/     # Messages inbox, realtime chat, & announcements
│   │   ├── development/       # Child growth passport, charts, & observations
│   │   ├── parent/            # Parent dashboard, meals, fees, activities, & timeline
│   │   └── teacher/           # Teacher dashboard, attendance marking, & lesson plans
│   ├── firebase_options.dart  # Platform-specific Firebase credentials (Local, GitIgnored)
│   ├── firebase_options.example.dart # Safe version-controlled credential template
│   └── main.dart              # Application entry point with fallback routing
└── test/                      # Comprehensive unit, widget, & regression test suites
```

---

## 🛠️ Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | [Flutter 3.x](https://flutter.dev) (Dart 3.x) |
| **Backend & Cloud** | [Google Firebase](https://firebase.google.com) |
| **Database** | [Cloud Firestore](https://firebase.google.com/docs/firestore) (NoSQL, Realtime) |
| **Authentication** | [Firebase Auth](https://firebase.google.com/docs/auth) (Email/Password & Role-based claims) |
| **Artificial Intelligence** | [Google Gemini 1.5 Pro / Flash](https://aistudio.google.com) |
| **Security & Guardrails** | Firebase App Check + Scoped Firestore Rules |
| **Localization** | Flutter `flutter_localizations` + ARB (`app_en.arb`, `app_si.arb`, `app_ta.arb`) |
| **Architecture** | Feature-Driven Clean Architecture with Repository Pattern |

---

## 🏁 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.8.0` or higher)
- [Android Studio](https://developer.android.com/studio) or [VS Code](https://code.visualstudio.com/) with Flutter extensions
- A [Firebase Project](https://console.firebase.google.com/) with Firestore and Auth enabled
- [Git](https://git-scm.com/)

### 1. Clone the Repository
```bash
git clone https://github.com/Y-Udayanga/SmartNest.git
cd SmartNest
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Configure Firebase Credentials
1. Download your `google-services.json` from the [Firebase Console](https://console.firebase.google.com/) and place it in:
   ```
   android/app/google-services.json
   ```
2. Set up your local `lib/firebase_options.dart` using the provided template:
   ```powershell
   copy lib/firebase_options.example.dart lib/firebase_options.dart
   ```
   *(Or run `flutterfire configure` to generate it automatically).*

### 4. Configure Environment Secrets
Create a `.env` file in the project root:
```env
# Google Gemini API Key from https://aistudio.google.com/
GEMINI_API_KEY=your_gemini_api_key_here
```
> [!IMPORTANT]
> Both `.env`, `google-services.json`, and `firebase_options.dart` are pre-configured in `.gitignore` to prevent credential exposure.

### 5. Run the Application
```bash
# Run on connected device or emulator
flutter run

# Run with optional custom API key override
flutter run --dart-define=FIREBASE_ANDROID_API_KEY=your_key_here
```

### 6. Build Release APK
```bash
flutter build apk --release
```
The compiled APK will be available at:
`build/app/outputs/flutter-apk/app-release.apk`

---

## 🧪 Testing & Quality Assurance

SmartNest includes extensive test suites covering presentation, repository contracts, and referential integrity:

```bash
# Run static code analysis
dart analyze

# Run all unit and widget tests
flutter test

# Run specific feature tests
flutter test test/communication_repository_test.dart
flutter test test/child_summary_test.dart
flutter test test/dashboard_header_test.dart
flutter test test/admin_module_test.dart
```

---

## 🔒 Security Best Practices

1. **Principle of Least Privilege**: Users can only query documents matching their exact verified `nurseryId` and assigned role (`parent`, `teacher`, `admin`).
2. **Server-Side Secret Isolation**: Cloud Function callables verify requests before generating AI responses or writing sensitive financial/attendance logs.
3. **App Check**: Blocks malicious scrapers or unverified API requests.
4. **GitGuardian-Compliant**: No hardcoded production passwords or private API keys exist in version control.

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. **Fork the Repository**
2. **Create a Feature Branch** (`git checkout -b feature/AmazingFeature`)
3. **Commit Your Changes** (`git commit -m 'feat: add some AmazingFeature'`)
4. **Push to the Branch** (`git push origin feature/AmazingFeature`)
5. **Open a Pull Request** against `main`

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for full details.

---

<div align="center">
  <sub>Built with ❤️ for early childhood educators, parents, and preschool learners everywhere.</sub>
</div>
