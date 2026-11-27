#!/usr/bin/env python3
"""
Generate a secure cookie secret for OAuth2 Proxy

The cookie secret must be 16, 24, or 32 bytes (base64-encoded).
We use 32 bytes for maximum security.

Usage:
    python generate-cookie-secret.py
"""

import os
import base64

def generate_cookie_secret():
    """Generate a 32-byte random secret, base64-encoded"""
    random_bytes = os.urandom(32)
    secret = base64.urlsafe_b64encode(random_bytes).decode('utf-8')
    return secret

if __name__ == "__main__":
    secret = generate_cookie_secret()

    print("=" * 80)
    print("OAuth2 Proxy Cookie Secret Generator")
    print("=" * 80)
    print()
    print("Generated cookie secret (32 bytes, base64-encoded):")
    print()
    print(f"  {secret}")
    print()
    print("📋 Copy this value to oauth2-proxy.cfg:")
    print()
    print(f"  cookie_secret = \"{secret}\"")
    print()
    print("=" * 80)
    print()
    print("⚠️  Keep this secret secure! Do not commit it to git.")
    print("   Add it to .gitignore or use environment variables in production.")
    print()
