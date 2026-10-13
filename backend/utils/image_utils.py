"""
Image validation/decoding helpers used by the /predict endpoint.
"""

import io

from fastapi import HTTPException, UploadFile
from PIL import Image, UnidentifiedImageError

ALLOWED_CONTENT_TYPES = ("image/jpeg", "image/png", "image/webp", "image/jpg")
# PIL's Image.format values for the same set of allowed types.
ALLOWED_PIL_FORMATS = ("JPEG", "PNG", "WEBP")
MAX_UPLOAD_SIZE_MB = 10


def validate_upload(file: UploadFile, contents: bytes) -> None:
    """Raise HTTPException if the uploaded file isn't a usable image.

    Some HTTP clients (notably `package:http` on Flutter/mobile, when the
    picked file's cache path has no recognizable extension) send a generic
    'application/octet-stream' Content-Type even for a perfectly valid
    JPEG/PNG/WEBP. Rather than reject those outright based on a header the
    client got wrong, we fall back to sniffing the actual image bytes with
    PIL and only reject if the content genuinely isn't a supported image.
    """
    if file.content_type not in ALLOWED_CONTENT_TYPES:
        if not _looks_like_allowed_image(contents):
            raise HTTPException(
                status_code=415,
                detail="Please upload a valid image file (JPEG, PNG, or WebP). "
                       "Make sure the file is not corrupted or in an unsupported format.",
            )

    size_mb = len(contents) / (1024 * 1024)
    if size_mb > MAX_UPLOAD_SIZE_MB:
        raise HTTPException(
            status_code=413,
            detail=f"Image too large ({size_mb:.1f}MB). "
                   f"Max size is {MAX_UPLOAD_SIZE_MB}MB.",
        )


def _looks_like_allowed_image(contents: bytes) -> bool:
    """Sniff the actual bytes to see if they're a JPEG/PNG/WEBP, regardless
    of what Content-Type header the client sent."""
    try:
        with Image.open(io.BytesIO(contents)) as img:
            return img.format in ALLOWED_PIL_FORMATS
    except (UnidentifiedImageError, OSError):
        return False


def bytes_to_image(contents: bytes) -> Image.Image:
    """Decode raw bytes into a PIL Image, raising a clean 400 on failure."""
    try:
        return Image.open(io.BytesIO(contents))
    except UnidentifiedImageError:
        raise HTTPException(status_code=400, detail="Could not read image file.")
