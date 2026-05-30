"""
RideHub Pydantic Schemas — Request & Response Models
"""
from pydantic import BaseModel, EmailStr, Field, field_validator
from typing import Optional, List
from enum import Enum
from datetime import datetime


# ─────────────────────────────────────────
# ENUMS
# ─────────────────────────────────────────
class UserRole(str, Enum):
    passenger = "passenger"
    provider  = "provider"
    both      = "both"
    admin     = "admin"


class TransportType(str, Enum):
    land  = "land"
    water = "water"


class VehicleCategory(str, Enum):
    motorcycle    = "motorcycle"
    jeepney       = "jeepney"
    tricycle      = "tricycle"
    private_car   = "private_car"
    boat          = "boat"
    ferry         = "ferry"


class BookingStatus(str, Enum):
    pending    = "pending"
    accepted   = "accepted"
    in_progress = "in_progress"
    completed  = "completed"
    cancelled  = "cancelled"
    rejected   = "rejected"


# ─────────────────────────────────────────
# AUTH SCHEMAS
# ─────────────────────────────────────────
class RegisterRequest(BaseModel):
    full_name:    str      = Field(..., min_length=2, max_length=100)
    email:        EmailStr
    password:     str      = Field(..., min_length=8)
    phone_number: str      = Field(..., min_length=10, max_length=15)
    role:         UserRole = UserRole.passenger

    @field_validator("password")
    @classmethod
    def password_strength(cls, v):
        if not any(c.isdigit() for c in v):
            raise ValueError("Password must contain at least one digit")
        return v


class LoginRequest(BaseModel):
    email:    EmailStr
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type:   str = "bearer"
    user_id:      str
    role:         str


# ─────────────────────────────────────────
# USER SCHEMAS
# ─────────────────────────────────────────
class UserResponse(BaseModel):
    id:           str
    full_name:    str
    email:        str
    phone_number: str
    role:         UserRole
    trust_score:  float = 0.0
    is_active:    bool  = True
    created_at:   datetime


class UpdateProfileRequest(BaseModel):
    full_name:    Optional[str] = None
    phone_number: Optional[str] = None


# ─────────────────────────────────────────
# DRIVER ELIGIBILITY SCHEMAS
# ─────────────────────────────────────────
class DriverProfileCreate(BaseModel):
    age:            int    = Field(..., ge=18, description="Must be at least 18 years old")
    license_number: str    = Field(..., min_length=5)
    license_expiry: str    = Field(..., description="License expiry date YYYY-MM-DD")

    @field_validator("age")
    @classmethod
    def validate_age(cls, v):
        if v < 18:
            raise ValueError("Driver must be at least 18 years old")
        return v


class DriverProfileResponse(BaseModel):
    id:              str
    user_id:         str
    age:             int
    license_number:  str
    license_expiry:  str
    is_verified:     bool
    completed_trips: int
    created_at:      datetime


# ─────────────────────────────────────────
# TRANSPORT SCHEMAS
# ─────────────────────────────────────────
class TransportCreate(BaseModel):
    vehicle_name:    str             = Field(..., min_length=2, max_length=100)
    category:        VehicleCategory
    transport_type:  TransportType
    plate_number:    Optional[str]   = None
    capacity:        int             = Field(..., ge=1, le=50)
    base_fare:       float           = Field(..., gt=0)
    description:     Optional[str]  = None
    service_area:    str             = Field(..., description="Area where service is offered")


class TransportResponse(BaseModel):
    id:             str
    provider_id:    str
    vehicle_name:   str
    category:       VehicleCategory
    transport_type: TransportType
    plate_number:   Optional[str]
    capacity:       int
    base_fare:      float
    service_area:   str
    is_available:   bool
    created_at:     datetime


class TransportUpdate(BaseModel):
    is_available: Optional[bool]  = None
    base_fare:    Optional[float] = None
    description:  Optional[str]  = None


# ─────────────────────────────────────────
# BOOKING SCHEMAS
# ─────────────────────────────────────────
class BookingCreate(BaseModel):
    transport_id:  str
    provider_id:   str
    pickup_location:   str = Field(..., min_length=2)
    dropoff_location:  str = Field(..., min_length=2)
    scheduled_time:    Optional[datetime] = None
    notes:             Optional[str]      = None


class BookingResponse(BaseModel):
    id:               str
    passenger_id:     str
    provider_id:      str
    transport_id:     str
    pickup_location:  str
    dropoff_location: str
    status:           BookingStatus
    fare:             Optional[float]
    scheduled_time:   Optional[datetime]
    notes:            Optional[str]
    created_at:       datetime
    updated_at:       datetime


class BookingStatusUpdate(BaseModel):
    status: BookingStatus
    fare:   Optional[float] = None


# ─────────────────────────────────────────
# REVIEW SCHEMAS
# ─────────────────────────────────────────
class ReviewCreate(BaseModel):
    booking_id:  str
    provider_id: str
    rating:      int     = Field(..., ge=1, le=5)
    comment:     Optional[str] = None


class ReviewResponse(BaseModel):
    id:          str
    booking_id:  str
    passenger_id: str
    provider_id: str
    rating:      int
    comment:     Optional[str]
    created_at:  datetime


# ─────────────────────────────────────────
# SEARCH SCHEMA
# ─────────────────────────────────────────
class TransportSearchParams(BaseModel):
    transport_type: Optional[TransportType]    = None
    category:       Optional[VehicleCategory]  = None
    service_area:   Optional[str]              = None
    max_fare:       Optional[float]            = None


# ─────────────────────────────────────────
# ADMIN SCHEMAS
# ─────────────────────────────────────────
class AdminUserUpdate(BaseModel):
    is_active: Optional[bool]    = None
    role:      Optional[UserRole] = None


class SystemStats(BaseModel):
    total_users:      int
    total_providers:  int
    total_bookings:   int
    completed_trips:  int
    pending_bookings: int
    total_transports: int
