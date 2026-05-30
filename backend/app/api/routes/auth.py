"""
Authentication Routes: Register, Login, Token Refresh
"""
from fastapi import APIRouter, HTTPException, status, Depends
from datetime import datetime, timezone

from app.db.database import get_database
from app.core.security import hash_password, verify_password, create_access_token
from app.schemas.schemas import RegisterRequest, LoginRequest, TokenResponse

router = APIRouter()


@router.post("/register", response_model=dict, status_code=status.HTTP_201_CREATED)
async def register(payload: RegisterRequest, db=Depends(get_database)):
    """Register a new user (Passenger, Provider, or Both)."""
    existing = await db.users.find_one({"email": payload.email})
    if existing:
        raise HTTPException(status_code=400, detail="Email already registered")

    user_doc = {
        "full_name":    payload.full_name,
        "email":        payload.email,
        "password":     hash_password(payload.password),
        "phone_number": payload.phone_number,
        "role":         payload.role.value,
        "trust_score":  0.0,
        "is_active":    True,
        "created_at":   datetime.now(timezone.utc),
        "updated_at":   datetime.now(timezone.utc),
    }

    result = await db.users.insert_one(user_doc)
    return {
        "message": "User registered successfully",
        "user_id": str(result.inserted_id),
        "role":    payload.role.value,
    }


@router.post("/login", response_model=TokenResponse)
async def login(payload: LoginRequest, db=Depends(get_database)):
    """Authenticate user and return JWT access token."""
    user = await db.users.find_one({"email": payload.email})
    if not user or not verify_password(payload.password, user["password"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )

    if not user.get("is_active", True):
        raise HTTPException(status_code=403, detail="Account suspended. Contact admin.")

    token = create_access_token(
        data={"sub": str(user["_id"]), "role": user["role"]}
    )
    return TokenResponse(
        access_token=token,
        token_type="bearer",
        user_id=str(user["_id"]),
        role=user["role"],
    )
