"""
Minimal SMTP email sender, used for the forgot-password flow.

Configured entirely via environment variables so credentials never live in
source control. On Render, set these under your service's Environment tab:

    SMTP_HOST       e.g. "smtp.gmail.com" or your provider's SMTP host
    SMTP_PORT       e.g. "587" (STARTTLS) — defaults to 587 if unset
    SMTP_USERNAME   the SMTP account login (often your full email address)
    SMTP_PASSWORD   the SMTP account password / app password
    SMTP_FROM       address that shows up in "From:" — defaults to SMTP_USERNAME

If you're using Gmail: you can't use your normal account password with
smtplib — Google requires a 16-character "App Password" (Google Account ->
Security -> 2-Step Verification -> App passwords). Any transactional-email
provider (SendGrid, Mailgun, Postmark, Amazon SES, etc.) also exposes plain
SMTP credentials that work the same way here.

If SMTP isn't configured yet, send_email() logs the message instead of
raising, so the app keeps working in development.
"""

import logging
import os
import smtplib
from email.message import EmailMessage

logger = logging.getLogger("agriai.email")

SMTP_HOST = os.environ.get("SMTP_HOST")
SMTP_PORT = int(os.environ.get("SMTP_PORT", "587"))
SMTP_USERNAME = os.environ.get("SMTP_USERNAME")
SMTP_PASSWORD = os.environ.get("SMTP_PASSWORD")
SMTP_FROM = os.environ.get("SMTP_FROM", SMTP_USERNAME)


def send_email(to_email: str, subject: str, body: str) -> None:
    """
    Sends a plain-text email. Never raises on failure — a farmer's password
    reset flow shouldn't 500 just because an email provider hiccupped, and
    we don't want to leak SMTP errors back to the client either.
    """
    if not (SMTP_HOST and SMTP_USERNAME and SMTP_PASSWORD and SMTP_FROM):
        logger.warning(
            "[email] SMTP not configured (SMTP_HOST/SMTP_USERNAME/SMTP_PASSWORD/"
            "SMTP_FROM) — logging email instead of sending.\nTo: %s\nSubject: %s\n%s",
            to_email, subject, body,
        )
        return

    message = EmailMessage()
    message["From"] = SMTP_FROM
    message["To"] = to_email
    message["Subject"] = subject
    message.set_content(body)

    try:
        with smtplib.SMTP(SMTP_HOST, SMTP_PORT, timeout=10) as server:
            server.starttls()
            server.login(SMTP_USERNAME, SMTP_PASSWORD)
            server.send_message(message)
        logger.info("[email] Sent '%s' to %s", subject, to_email)
    except Exception:
        # Log and swallow — see docstring. The caller (auth.py) always
        # returns the same generic success message regardless.
        logger.exception("[email] Failed to send '%s' to %s", subject, to_email)


def send_password_reset_code(to_email: str, code: str) -> None:
    send_email(
        to_email=to_email,
        subject="Your KISANAI password reset code",
        body=(
            f"Your password reset code is: {code}\n\n"
            "This code expires in 15 minutes. If you didn't request a "
            "password reset, you can safely ignore this email."
        ),
    )
