# LectoFlow 📚

**LectoFlow** is a mobile application designed to help individual private tuition tutors manage their classes, students, class sessions, attendance, and daily fee payments efficiently.

The application is developed using Flutter and follows an offline-first approach, allowing tutors to manage important information even without an internet connection. Data is stored locally using SQLite and synchronized with the online backend when connectivity becomes available.

## ✨ Features

### 📊 Dashboard
- View total classes and students.
- View today's sessions.
- Check today's attendance.
- Quick access to important application features.

### 📚 Class Management
- Add new classes.
- View class details.
- Edit existing class information.
- Delete classes.
- Manage class information separately from class sessions.

### 👨‍🎓 Student Management
- Add new students.
- View student details.
- Update student information.
- Delete student records.
- Enroll students in multiple classes.

### 🗓️ Session Management
- Create class sessions.
- View sessions by class.
- View today's sessions.
- Manage session dates and times.
- Track session status.

### ✅ Attendance Management
- Mark students as Present or Absent.
- View attendance records.
- Manage attendance for individual class sessions.

### 💰 Daily Fee Management
- Configure daily fees for each class.
- Track student payment status.
- Mark payments as Paid or Unpaid.
- Attendance-based fee handling:
  - Present students are charged the daily class fee.
  - Absent students are not charged.

### 🔄 Offline-First Functionality
- Save and manage data locally using SQLite.
- Continue working without an internet connection.
- Synchronize pending changes with the backend when the internet connection is restored.
- Track synchronization status.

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

## 🏗️ System Architecture

LectoFlow uses a Flutter frontend connected to a Node.js and Express.js backend.

MongoDB is used for online data storage, while SQLite provides local storage for offline functionality.

```text
          Flutter Mobile Application
                    |
              Provider
                    |
               Services
                    |
          -------------------
          |                 |
       SQLite          REST API
     Local Storage         |
                       Express.js
                           |
                        Mongoose
                           |
                        MongoDB
```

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
git clone <your-repository-url>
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

## 🎨 UI Theme

LectoFlow uses a clean and modern interface with an Indigo-based colour scheme.

| Colour | Hex Code |
|---|---|
| Primary | `#4F46E5` |
| Secondary | `#818CF8` |
| Background | `#F8FAFC` |
| Text | `#1E293B` |
| Success | `#10B981` |
| Warning | `#F59E0B` |
| Danger | `#EF4444` |

## 👩‍💻 Author

**Savindi Layanga**

GitHub: [Your GitHub Profile](https://github.com/your-username)

## 📄 License

This project was developed for academic purposes.
