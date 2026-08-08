from pydantic import BaseModel, EmailStr, Field


class UserRegister(BaseModel):
    """Body for POST /auth/register."""

    name: str = Field(..., min_length=2, max_length=100, description="Farmer's full name")
    email: EmailStr
    phone: str = Field(..., min_length=7, max_length=15, description="Farmer's phone number")
    password: str = Field(..., min_length=6, max_length=128)


class UserLogin(BaseModel):
    """Body for POST /auth/login."""

    email: EmailStr
    password: str


class UserOut(BaseModel):
    """What we send back — never includes the password or its hash."""

    id: int
    name: str
    email: EmailStr
    phone: str


class ForgotPasswordRequest(BaseModel):
    """Body for POST /auth/forgot-password."""

    email: EmailStr


class ResetPasswordRequest(BaseModel):
    """Body for POST /auth/reset-password."""

    email: EmailStr
    code: str = Field(..., min_length=6, max_length=6, description="6-digit code emailed to the user")
    new_password: str = Field(..., min_length=6, max_length=128)


class MessageResponse(BaseModel):
    """Generic { message } response for endpoints with no other payload."""

    message: str
