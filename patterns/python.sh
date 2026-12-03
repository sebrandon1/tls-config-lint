#!/usr/bin/env bash
# python.sh - Python TLS pattern definitions
# Format: "id|severity|name|description|regex"

# shellcheck disable=SC2034  # Array is used by scanner.sh via eval
PYTHON_PATTERNS=(
	"verify-false|CRITICAL|verify=False|Disables TLS certificate verification (MITM vulnerability)|verify[[:space:]]*=[[:space:]]*False"
	"httpx-client-verify-false|CRITICAL|httpx Client verify=False|Disables certificate verification in an httpx client|httpx[.]Client[[:space:]]*[(].*verify[[:space:]]*=[[:space:]]*False"
	"httpx-async-client-verify-false|CRITICAL|httpx AsyncClient verify=False|Disables certificate verification in an async httpx client|httpx[.]AsyncClient[[:space:]]*[(].*verify[[:space:]]*=[[:space:]]*False"
	"httpx-request-verify-false|CRITICAL|httpx request verify=False|Disables certificate verification in an httpx request helper|httpx[.](get|post|put|patch|delete|head|request)[[:space:]]*[(].*verify[[:space:]]*=[[:space:]]*False"
	"cert-none|CRITICAL|ssl.CERT_NONE|Disables certificate verification via ssl module|CERT_NONE"
	"create-unverified-context|CRITICAL|_create_unverified_context|Creates SSL context without certificate verification|_create_unverified_context"
	"check-hostname-false|CRITICAL|check_hostname = False|Disables hostname verification|check_hostname[[:space:]]*=[[:space:]]*False"
	"protocol-tlsv1|HIGH|PROTOCOL_TLSv1 (1.0)|TLS 1.0 has known vulnerabilities (POODLE, BEAST)|PROTOCOL_TLSv1[^_]"
	"protocol-tlsv11|HIGH|PROTOCOL_TLSv1_1|TLS 1.1 has known vulnerabilities|PROTOCOL_TLSv1_1"
	"max-version-tlsv12|MEDIUM|maximum_version TLSv1_2|Caps maximum TLS version at 1.2, preventing TLS 1.3|maximum_version.*TLSv1_2"
	"min-version-tlsv13|INFO|minimum_version TLSv1_3|Forces TLS 1.3 (may break older clients)|minimum_version.*TLSv1_3"
	"weak-cipher-config|HIGH|Weak cipher configuration|Weak or insecure ciphers configured in SSL context|set_ciphers.*(DES|RC4|NULL|EXPORT|eNULL|aNULL)"
	"no-default-ciphers|MEDIUM|Custom cipher configuration|Custom cipher string overrides defaults (review needed)|set_ciphers\("
	"urllib3-disable-warnings|HIGH|urllib3 disable_warnings|Hides TLS verification warnings (masks verify=False issues)|urllib3\.disable_warnings\|disable_warnings.*InsecureRequestWarning"
	"urllib3-default-ciphers|HIGH|urllib3 DEFAULT_CIPHERS override|Overrides global urllib3 cipher configuration|util\.ssl_\.DEFAULT_CIPHERS[[:space:]]*="
	"aiohttp-ssl-false|CRITICAL|aiohttp ssl=False|Disables TLS certificate verification in aiohttp|TCPConnector.*ssl[[:space:]]*=[[:space:]]*False\|ClientSession.*ssl[[:space:]]*=[[:space:]]*False"
	"pqc-ml-kem|INFO|PQC/ML-KEM patterns|Post-Quantum Cryptography adoption (ML-KEM and hybrid key exchange)|(MLKEM|mlkem|ML-KEM|ml_kem|pqcrypto|liboqs|post_quantum|postquantum|post-quantum)"
	"pqc-signatures|INFO|PQC signature patterns|Post-Quantum Cryptography adoption (ML-DSA/SLH-DSA signatures)|(MLDSA|mldsa|ML-DSA|ml_dsa|SLHDSA|slhdsa|SLH-DSA|slh_dsa|dilithium)"
	"grpc-insecure-channel|CRITICAL|gRPC insecure channel|gRPC connection without TLS (plaintext)|grpc\.insecure_channel("
)
