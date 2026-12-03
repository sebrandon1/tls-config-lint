import ssl
import requests

# CRITICAL: Disables certificate verification
response = requests.get("https://example.com", verify=False)

# CRITICAL: ssl.CERT_NONE
ctx = ssl.create_default_context()
ctx.verify_mode = ssl.CERT_NONE

# CRITICAL: Creates unverified context
ctx2 = ssl._create_unverified_context()

# CRITICAL: Disables hostname verification
ctx3 = ssl.create_default_context()
ctx3.check_hostname = False

# HIGH: TLS 1.0
ctx4 = ssl.SSLContext(ssl.PROTOCOL_TLSv1)

# HIGH: TLS 1.1
ctx5 = ssl.SSLContext(ssl.PROTOCOL_TLSv1_1)

# MEDIUM: Caps at TLS 1.2
ctx6 = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
ctx6.maximum_version = ssl.TLSVersion.TLSv1_2

# INFO: Forces TLS 1.3
ctx7 = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
ctx7.minimum_version = ssl.TLSVersion.TLSv1_3

# HIGH: Weak cipher configuration
ctx8 = ssl.create_default_context()
ctx8.set_ciphers("DES-CBC3-SHA:RC4-SHA:NULL-SHA")

# MEDIUM: Custom cipher configuration (review needed)
ctx9 = ssl.create_default_context()
ctx9.set_ciphers("ECDHE+AESGCM:ECDHE+CHACHA20")

# HIGH: urllib3 disable_warnings hides verify=False issues
import urllib3
urllib3.disable_warnings()

# HIGH: urllib3 DEFAULT_CIPHERS override
urllib3.util.ssl_.DEFAULT_CIPHERS = "ECDH+AESGCM"

# CRITICAL: aiohttp ssl=False disables verification
import aiohttp
connector = aiohttp.TCPConnector(ssl = False)

# CRITICAL: gRPC insecure channel (plaintext)
import grpc
channel = grpc.insecure_channel("localhost:50051")

# INFO: PQC/ML-KEM adoption
import post_quantum
mlkem_key = post_quantum.generate_mlkem_keypair()

# Inline suppression — these should NOT produce findings
suppressed_response = requests.get("https://example.com", verify=False)  # tls-lint:ignore

# INFO: PQC signatures and larger ML-KEM parameter sets
from cryptography.hazmat.primitives.asymmetric import mlkem, mldsa
pqc_kem_key = mlkem.MLKEM1024PrivateKey.generate()
pqc_sig_key = mldsa.MLDSA65PrivateKey.generate()
