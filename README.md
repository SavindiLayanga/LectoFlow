# LectoFlow 📚

**LectoFlow** is a mobile application designed to help individual private tuition tutors manage their classes, students, class sessions, attendance, and daily fee payments efficiently.

The application is developed using Flutter and follows an offline-first approach for class and student management. Data is stored locally using SQLite and synchronized with the online backend when internet connectivity becomes available.

## ✨ Features

### 📊 Dashboard
- View total classes and students.
- View today's class sessions.
- Check today's attendance.
- Access important application features through quick actions.

### 📚 Class Management
- Add new classes.
- View class details.
- Edit existing class information.
- Delete classes.
- Manage class information separately from class sessions.
- Support online and offline class management.
- Automatically synchronize pending class changes when internet connectivity is restored.

### 👨‍🎓 Student Management
- Add new students.
- View student details.
- Update student information.
- Delete student records.
- Enroll students in multiple classes.
- Support online and offline student management.
- Automatically synchronize pending student changes when internet connectivity is restored.

### 🗓️ Session Management
- Create and manage class sessions.
- View sessions by class.
- View today's sessions.
- Manage session dates and times.
- Track session statuses, including Upcoming, Ongoing, Completed, and Cancelled.

### ✅ Attendance Management
- Mark students as Present or Absent.
- View attendance records.
- Manage attendance for individual class sessions.
- View attendance information.

### 💰 Daily Fee Management
- Configure daily fees for each class.
- Track student payment status.
- Mark payments as Paid or Unpaid.
- Attendance-based fee handling:
  - Present students are charged the daily class fee.
  - Absent students are not charged.
- Prevent fee payments from being recorded for absent students.

### 📅 Timetable
- View scheduled class sessions.
- Organize class sessions by date.
- Access class session information.

### 👤 Profile
- View and manage tutor profile information.

### 🔄 Offline-First Functionality
- Store class and student data locally using SQLite.
- Continue managing classes and students without an internet connection.
- Synchronize pending class and student changes with the backend when internet connectivity is restored.
- Track synchronization status.
- Maintain local data availability.

## 🛠️ Technologies Used

### Frontend
- Flutter
- Dart
- Provider (State Management)
- SQLite
- HTTP

### Backend
- Node.js
- Express.js
- MongoDB
- Mongoose

### Development Tools
- Visual Studio Code
- Android Studio
- Postman
- Git & GitHub

## 🚀 Getting Started

### Prerequisites

Make sure you have installed:

- Flutter SDK
- Dart SDK
- Node.js
- MongoDB
- Git

### 1. Clone the Repository

```bash
git clone https://github.com/SavindiLayanga/LectoFlow.git
```

### 2. Navigate to the Project

```bash
cd LectoFlow
```

### 3. Install Flutter Dependencies

```bash
flutter pub get
```

### 4. Configure the Backend

Navigate to the backend folder:

```bash
cd lectoflow_backend
```

Install dependencies:

```bash
npm install
```

Create a `.env` file and configure your MongoDB connection:

```env
MONGO_URI=your_mongodb_connection_string
PORT=3000
```

### 5. Start the Backend Server

```bash
npm start
```

### 6. Run the Flutter Application

Open a new terminal in the Flutter project root:

```bash
flutter run
```

**Note:** Configure the API base URL in the Flutter application to match your backend server address.

## 📱 Build APK

To generate a release APK:

```bash
flutter build apk --release
```

The generated APK can be found at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 👩‍💻 Author

**Savindi Layanga**

GitHub: [Savindi Layanga](https://github.com/SavindiLayanga)

## 📄 License

This project was developed for academic purposes.
