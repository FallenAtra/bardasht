"""ساخت کلید امضای ثابت برای APK. یک بار روی کامپیوتر خودت اجراش کن.

    pip install cryptography
    python tool/make_key.py

خروجی بیرون از پوشه پروژه ساخته می‌شه. اون رو هیچ‌وقت توی گیت نذار.
"""
import base64
import datetime as dt
import secrets
import sys
from pathlib import Path

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives.serialization import pkcs12
from cryptography.x509.oid import NameOID


def main(out: Path) -> None:
    keystore = out / "bardasht.p12"
    if keystore.exists():
        sys.exit(f"Key already exists: {keystore}  (not overwriting it)")
    out.mkdir(parents=True, exist_ok=True)

    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "Bardasht")])
    now = dt.datetime.now(dt.timezone.utc)
    cert = (
        x509.CertificateBuilder()
        .subject_name(name)
        .issuer_name(name)
        .public_key(key.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(now)
        .not_valid_after(now + dt.timedelta(days=365 * 30))
        .sign(key, hashes.SHA256())
    )
    password = secrets.token_urlsafe(24)
    keystore.write_bytes(
        pkcs12.serialize_key_and_certificates(
            b"bardasht", key, cert, None,
            serialization.BestAvailableEncryption(password.encode()),
        )
    )
    encoded = base64.b64encode(keystore.read_bytes()).decode()
    (out / "secrets.txt").write_text(
        f"KEYSTORE_PASSWORD\n{password}\n\nKEYSTORE_BASE64\n{encoded}\n", encoding="ascii"
    )
    print(f"Done. Open this file and copy the two values into GitHub Secrets:\n{out / 'secrets.txt'}")
    print("Back up this whole folder somewhere safe. If you lose it, updates need a reinstall.")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "bardasht-key")
