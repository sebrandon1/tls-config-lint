#!/usr/bin/env bash
# cpp.sh - C++ TLS pattern definitions
# Format: "id|severity|name|description|regex"

# shellcheck disable=SC2034  # Array is used by scanner.sh via eval
CPP_PATTERNS=(
	"ssl-ctx-verify-none|CRITICAL|SSL_CTX_set_verify SSL_VERIFY_NONE|Disables TLS certificate verification (MITM vulnerability)|SSL_CTX_set_verify.*SSL_VERIFY_NONE"
	"ssl-set-verify-none|CRITICAL|SSL_set_verify SSL_VERIFY_NONE|Disables TLS certificate verification (MITM vulnerability)|SSL_set_verify.*SSL_VERIFY_NONE"
	"tls1-version|HIGH|TLS1_VERSION|TLS 1.0 has known vulnerabilities (POODLE, BEAST)|TLS1_VERSION[^_]"
	"tls11-version|HIGH|TLS1_1_VERSION|TLS 1.1 has known vulnerabilities|TLS1_1_VERSION"
	"sslv3-method|HIGH|SSLv3_method|SSL 3.0 has known vulnerabilities (POODLE)|SSLv3_method"
	"tlsv1-method|HIGH|TLSv1_method|TLS 1.0 has known vulnerabilities|TLSv1_method[^_]"
	"max-proto-tls12|MEDIUM|SSL_CTX_set_max_proto_version TLS1_2|Caps maximum TLS version at 1.2|SSL_CTX_set_max_proto_version.*TLS1_2_VERSION"
	"min-proto-tls13|INFO|SSL_CTX_set_min_proto_version TLS1_3|Forces TLS 1.3 (may break older clients)|SSL_CTX_set_min_proto_version.*TLS1_3_VERSION"
	"weak-cipher-list|HIGH|Weak OpenSSL cipher list|Weak ciphers configured via SSL_CTX_set_cipher_list|SSL_CTX_set_cipher_list.*(DES|RC4|NULL|EXPORT|eNULL|aNULL)"
	"weak-ciphersuites|HIGH|Weak TLS 1.3 ciphersuites|Weak ciphers configured via SSL_CTX_set_ciphersuites|SSL_CTX_set_ciphersuites.*(DES|RC4|NULL)"
	"curl-ssl-verifypeer-off|CRITICAL|CURLOPT_SSL_VERIFYPEER disabled|Disables libcurl peer certificate verification (MITM vulnerability)|CURLOPT_SSL_VERIFYPEER[[:space:]]*,[[:space:]]*0\|CURLOPT_SSL_VERIFYPEER[[:space:]]*,[[:space:]]*false\|CURLOPT_SSL_VERIFYPEER[[:space:]]*,[[:space:]]*FALSE"
	"curl-ssl-verifyhost-off|CRITICAL|CURLOPT_SSL_VERIFYHOST disabled|Disables libcurl hostname verification (MITM vulnerability)|CURLOPT_SSL_VERIFYHOST[[:space:]]*,[[:space:]]*0\|CURLOPT_SSL_VERIFYHOST[[:space:]]*,[[:space:]]*false\|CURLOPT_SSL_VERIFYHOST[[:space:]]*,[[:space:]]*FALSE"
	"pqc-ml-kem|INFO|PQC/ML-KEM patterns|Post-Quantum Cryptography adoption (ML-KEM and hybrid key exchange)|(X25519MLKEM|SecP256r1MLKEM|SecP384r1MLKEM|ML-KEM|MLKEM|EVP_PKEY_ML_KEM|NID_ML_KEM)"
	"pqc-signatures|INFO|PQC signature patterns|Post-Quantum Cryptography adoption (ML-DSA/SLH-DSA signatures)|(ML-DSA|MLDSA|EVP_PKEY_ML_DSA|NID_ML_DSA|SLH-DSA|SLHDSA|EVP_PKEY_SLH_DSA|NID_SLH_DSA)"
)
