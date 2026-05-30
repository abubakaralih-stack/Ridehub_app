# 🚀 RideHub — Multi-Modal Land & Water Transport Booking System

> **Team:** Abubakar Alih · Mark-Ben Jamasali · Busrin Abdulnajril  
> **Stack:** Flutter · FastAPI (Python) · MongoDB Atlas  
> **Date:** April 1, 2026

---

## 📁 Project Structure

```
ridehub/
├── backend/                        # FastAPI Python Backend
│   ├── main.py                     # App entry point
│   ├── requirements.txt
│   └── app/
│       ├── core/
│       │   ├── config.py           # Settings (env vars)
│       │   └── security.py         # JWT + password hashing
│       ├── db/
│       │   └── database.py         # MongoDB Atlas (Motor async)
│       ├── schemas/
│       │   └── schemas.py          # Pydantic models (all schemas)
│       └── api/routes/
│           ├── auth.py             # Register, Login, JWT
│           ├── users.py            # Profile management
│           ├── transports.py       # Vehicle/boat CRUD + eligibility
│           ├── bookings.py         # Full booking lifecycle
│           ├── reviews.py          # Rating + trust score
│           └── admin.py            # Admin dashboard & verification
│
└── flutter_app/                    # Flutter Mobile App
    ├── pubspec.yaml
    └── lib/
        ├── main.dart
        ├── core/
        │   ├── api_service.dart    # Dio HTTP client
        │   ├── router/app_router.dart
        │   ├── theme/app_theme.dart
        │   └── di/service_locator.dart
        └── features/
            ├── auth/screens/login_screen.dart
            └── home_screen.dart    # Dashboard (all tabs)
```

---

## ⚙️ Backend Setup (FastAPI)

### 1. Prerequisites
- Python 3.11+
- MongoDB Atlas account (free tier works)

### 2. Install dependencies
```bash
cd backend
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### 3. Configure environment
Create `.env` in `backend/`:
```env
MONGODB_URL=mongodb+srv://<user>:<password>@cluster0.mongodb.net/ridehub?retryWrites=true&w=majority
DATABASE_NAME=ridehub
SECRET_KEY=your-very-long-random-secret-key
ACCESS_TOKEN_EXPIRE_MINUTES=1440
```

### 4. Run the server
```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### 5. API Documentation
- Swagger UI: http://localhost:8000/docs
- ReDoc:       http://localhost:8000/redoc

---

## 📱 Flutter Setup

### 1. Prerequisites
- Flutter SDK 3.22+
- Android Studio / VS Code

### 2. Install packages
```bash
cd flutter_app
flutter pub get
```

### 3. Configure API URL
In `lib/core/api_service.dart`, update:
```dart
static const String baseUrl = 'http://YOUR_SERVER_IP:8000/api/v1';
```

### 4. Run the app
```bash
flutter run
```

---

## 🗄️ MongoDB Atlas Collections

| Collection     | Purpose                              |
|---------------|--------------------------------------|
| `users`        | All registered accounts              |
| `drivers`      | Driver eligibility & license data    |
| `transports`   | Vehicles and boats                   |
| `bookings`     | All trip bookings + status           |
| `reviews`      | Ratings and comments                 |
| `transactions` | Completed trip fare records          |

---

## 🔑 API Endpoints Summary

### Auth
| Method | Endpoint            | Description         |
|--------|---------------------|---------------------|
| POST   | /api/v1/auth/register | Register user      |
| POST   | /api/v1/auth/login    | Login → JWT token  |

### Transports
| Method | Endpoint                    | Description              |
|--------|-----------------------------|--------------------------|
| GET    | /api/v1/transports/search   | Search available rides   |
| POST   | /api/v1/transports/          | Register vehicle/boat    |
| GET    | /api/v1/transports/my        | My registered fleet      |
| PATCH  | /api/v1/transports/{id}      | Update availability/fare |
| POST   | /api/v1/transports/driver-profile | Submit driver eligibility |

### Bookings
| Method | Endpoint                        | Description            |
|--------|---------------------------------|------------------------|
| POST   | /api/v1/bookings/               | Create booking         |
| GET    | /api/v1/bookings/my/passenger   | My bookings (passenger)|
| GET    | /api/v1/bookings/my/provider    | My requests (provider) |
| PATCH  | /api/v1/bookings/{id}/status    | Update status          |

### Reviews
| Method | Endpoint                        | Description            |
|--------|---------------------------------|------------------------|
| POST   | /api/v1/reviews/                | Submit review          |
| GET    | /api/v1/reviews/provider/{id}   | Get provider reviews   |

### Admin
| Method | Endpoint                            | Description               |
|--------|-------------------------------------|---------------------------|
| GET    | /api/v1/admin/stats                 | System statistics         |
| GET    | /api/v1/admin/users                 | List all users            |
| PATCH  | /api/v1/admin/users/{id}            | Suspend/activate user     |
| GET    | /api/v1/admin/drivers/pending       | Pending driver verifications |
| PATCH  | /api/v1/admin/drivers/{id}/verify   | Approve/reject driver     |

---

## 🔒 Driver Eligibility Rules
- Age must be **≥ 18 years old**
- Must have a **valid driver's license**
- Admin must **verify** profile before provider can register vehicles

---

## 📊 Booking Status Flow
```
PENDING → ACCEPTED  → IN_PROGRESS → COMPLETED
        ↘ REJECTED
PENDING/ACCEPTED → CANCELLED (by passenger)
```

---

## ⭐ Trust Score Formula
```
Trust Score = (Average Rating × 0.6) + (Completion Rate × 5 × 0.4)
Range: 0.0 – 5.0
```

---

## 🚀 Future Enhancements
- [ ] GCash / Maya payment integration
- [ ] Real-time GPS tracking (WebSocket)
- [ ] In-app chat (Provider ↔ Passenger)
- [ ] AI fare estimation
- [ ] Emergency ride request
- [ ] Push notifications (FCM)
