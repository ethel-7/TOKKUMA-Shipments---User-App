# 🚀 TOKKUMA Shipments - User App

## 🔍 Project Overview
This project is the user-side application for **TOKKUMA Shipments**. It allows customers to easily track their shipments, view shipment details, and confirm when they have received their packages. The app provides a seamless and user-friendly experience for managing and monitoring shipments.

---

## ⚙️ System Architecture & Flow
The application follows a simple yet effective architecture, leveraging Supabase for backend services. The user flow is as follows:

1.  **Splash Screen**: The app starts with an animated splash screen to provide a professional and engaging loading experience.
2.  **Track Order**: Users can track their shipments by entering their assigned **car plate number** and **phone number**.
3.  **Shipment Details**: Once a shipment is found, the app displays detailed information, including:
    *   Shipment ID, Item, Amount
    *   Recipient Name, Address
    *   Estimated Delivery Date
    *   Vehicle and Driver Details
4.  **Confirm Delivery**: Users can confirm that they have received their shipment, which updates the status in the backend.
5.  **Recent Orders**: The app keeps a history of the user's recent orders, which can be viewed in the "Recent Orders" tab.
6.  **Submit Complaint**: If there are any issues with a shipment, users can submit a complaint directly through the app.

### Data Flow
The app communicates with a **Supabase backend** to manage all data. The data flow is as follows:

- **Tracking**: The app queries the `shipments` and `cars` tables in Supabase to fetch shipment and vehicle information.
- **Confirmation**: When a user confirms a delivery, the app updates the `shipments` table and adds a record to the `delivered` table.
- **Complaints**: User complaints are stored in the `complaints` table for further processing.

---

## 🧱 Tech Stack
- **Programming Language**: [Dart](https://dart.dev/)
- **Framework**: [Flutter](https://flutter.dev/)
- **Backend**: [Supabase](https://supabase.io/)
- **State Management**: `setState` (vanilla Flutter state management)
- **UI Framework**: Material Design
- **Dependency Manager**: [Pub](https://pub.dev/)

---

## 📦 Packages Used
Here are the core packages used in this project:

| Package | Description |
| --- | --- |
| `flutter` | The main framework for building the app. |
| `supabase_flutter` | Integrates Supabase for backend services, including database and authentication. |
| `flutter_lints` | Provides recommended lints to encourage good coding practices. |

---

## 🗂️ Directory Structure
Here is an overview of the project's directory structure:

```
├── lib/
│   ├── main.dart           # App entry point, initializes Supabase and theme
│   ├── splash.dart         # Animated splash screen
│   └── user.dart           # Main screen with tracking and recent orders
├── android/                # Android-specific files
├── ios/                    # iOS-specific files
├── test/                   # Unit and widget tests
└── pubspec.yaml            # Project dependencies and configuration
```

- **/lib/**: Contains the main source code for the Flutter application.
- **/lib/main.dart**: The entry point of the application.
- **/lib/splash.dart**: The splash screen that is displayed when the app is launched.
- **/lib/user.dart**: The main screen of the app, containing the logic for tracking shipments and viewing recent orders.

---

## 🖼️ Screenshots
![App Screenshot](assets/1.jpg)
![App Screenshot](assets/2.jpg)
![App Screenshot](assets/3.jpg)
## 🔗 Connect with Developer

We are passionate about technology and innovation. Follow our journey and explore more of our work through our social channels. For business inquiries or collaborations, don't hesitate to reach out!

<div align="center">

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=for-the-badge&logo=linkedin&logoColor=white)](https://linkedin.com/in/natnael-sintayehu-84b669254)
[![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)](https://github.com/ethel-7)
[![Telegram](https://img.shields.io/badge/Telegram-2CA5E0?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/natnael_sintayehu)
[![Instagram](https://img.shields.io/badge/Instagram-E4405F?style=for-the-badge&logo=instagram&logoColor=white)](https://www.instagram.com/ethel.tech)
[![Facebook](https://img.shields.io/badge/Facebook-1877F2?style=for-the-badge&logo=facebook&logoColor=white)](https://web.facebook.com/profile.php?id=615673207906