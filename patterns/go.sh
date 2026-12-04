#!/usr/bin/env bash
# go.sh - Go TLS pattern definitions
# Format: "id|severity|name|description|regex"

# shellcheck disable=SC2034  # Array is used by scanner.sh via eval
GO_PATTERNS=(
	"insecure-skip-verify|CRITICAL|InsecureSkipVerify: true|Disables TLS certificate verification (MITM vulnerability)|InsecureSkipVerify[[:space:]]*:[[:space:]]*true"
	"min-version-tls10|HIGH|MinVersion TLS 1.0|TLS 1.0 has known vulnerabilities (POODLE, BEAST)|MinVersion[[:space:]]*[:=][[:space:]]*.*VersionTLS10"
	"min-version-tls11|HIGH|MinVersion TLS 1.1|TLS 1.1 has known vulnerabilities|MinVersion[[:space:]]*[:=][[:space:]]*.*VersionTLS11"
	"max-version-tls10|HIGH|MaxVersion TLS 1.0|Limits connections to weak TLS 1.0|MaxVersion[[:space:]]*[:=][[:space:]]*.*VersionTLS10"
	"max-version-tls11|HIGH|MaxVersion TLS 1.1|Limits connections to weak TLS 1.1|MaxVersion[[:space:]]*[:=][[:space:]]*.*VersionTLS11"
	"max-version-tls12|MEDIUM|MaxVersion TLS 1.2|Prevents TLS 1.3 negotiation|MaxVersion[[:space:]]*[:=][[:space:]]*.*VersionTLS12"
	"min-version-tls13|INFO|MinVersion TLS 1.3|Forces TLS 1.3 (may break older clients)|MinVersion[[:space:]]*[:=][[:space:]]*.*VersionTLS13"
	"prefer-server-cipher-suites|INFO|PreferServerCipherSuites|Deprecated in Go 1.17+ (ignored)|PreferServerCipherSuites[[:space:]]*:[[:space:]]*true"
	"curve-preferences|INFO|CurvePreferences|Explicit curve configuration (PQC readiness indicator)|CurvePreferences[[:space:]]*[:=]"
	"hardcoded-tls-config|INFO|Hardcoded tls.Config|Hardcoded TLS config (review for API server TLS profile adherence)|tls\.Config[[:space:]]*\{"
	"pqc-ml-kem|INFO|PQC/ML-KEM patterns|Post-Quantum Cryptography adoption (ML-KEM and hybrid key exchange)|(X25519MLKEM|SecP256r1MLKEM|SecP384r1MLKEM|MLKEM768|MLKEM1024|crypto/mlkem|NewEncapsulationKey|NewDecapsulationKey|GenerateKey768|GenerateKey1024)"
	"pqc-signatures|INFO|PQC signature patterns|Post-Quantum Cryptography adoption (ML-DSA/SLH-DSA signatures)|(crypto/mldsa|MLDSA|mldsa|SLHDSA|slhdsa)"
	"weak-cipher-3des|HIGH|3DES/CBC cipher suite|3DES and CBC cipher suites have known vulnerabilities|CipherSuites[[:space:]]*(:[[:space:]]*|=[[:space:]]*[^=]).*TLS_.*(3DES|CBC)|^[[:space:]]*(var[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*[[:space:]]*(:=|=)[[:space:]]*\[\][[:space:]]*(uint16|string)[[:space:]]*\{.*TLS_.*(3DES|CBC).*$|^[[:space:]]*(([A-Za-z_][A-Za-z0-9_]*|tls\.TLS_[A-Z0-9_]*|\"TLS_[A-Z0-9_]*\")[[:space:]]*,[[:space:]]*)*(tls\.TLS_[A-Z0-9_]*(3DES|CBC)[A-Z0-9_]*|\"TLS_[A-Z0-9_]*(3DES|CBC)[A-Z0-9_]*\")([[:space:]]*,[[:space:]]*([A-Za-z_][A-Za-z0-9_]*|tls\.TLS_[A-Z0-9_]*|\"TLS_[A-Z0-9_]*\"))*[[:space:]]*,?[[:space:]]*(//.*)?$"
	"weak-cipher-rc4|CRITICAL|RC4 cipher suite|RC4 cipher is completely broken and must not be used|CipherSuites[[:space:]]*(:[[:space:]]*|=[[:space:]]*[^=]).*TLS_.*RC4|^[[:space:]]*(var[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*[[:space:]]*(:=|=)[[:space:]]*\[\][[:space:]]*(uint16|string)[[:space:]]*\{.*TLS_.*RC4.*$|^[[:space:]]*(([A-Za-z_][A-Za-z0-9_]*|tls\.TLS_[A-Z0-9_]*|\"TLS_[A-Z0-9_]*\")[[:space:]]*,[[:space:]]*)*(tls\.TLS_[A-Z0-9_]*RC4[A-Z0-9_]*|\"TLS_[A-Z0-9_]*RC4[A-Z0-9_]*\")([[:space:]]*,[[:space:]]*([A-Za-z_][A-Za-z0-9_]*|tls\.TLS_[A-Z0-9_]*|\"TLS_[A-Z0-9_]*\"))*[[:space:]]*,?[[:space:]]*(//.*)?$"
	"null-cipher|CRITICAL|NULL cipher suite|NULL ciphers provide no encryption|CipherSuites[[:space:]]*(:[[:space:]]*|=[[:space:]]*[^=]).*TLS_.*NULL|^[[:space:]]*(var[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*[[:space:]]*(:=|=)[[:space:]]*\[\][[:space:]]*(uint16|string)[[:space:]]*\{.*TLS_.*NULL.*$|^[[:space:]]*(([A-Za-z_][A-Za-z0-9_]*|tls\.TLS_[A-Z0-9_]*|\"TLS_[A-Z0-9_]*\")[[:space:]]*,[[:space:]]*)*(tls\.TLS_[A-Z0-9_]*NULL[A-Z0-9_]*|\"TLS_[A-Z0-9_]*NULL[A-Z0-9_]*\")([[:space:]]*,[[:space:]]*([A-Za-z_][A-Za-z0-9_]*|tls\.TLS_[A-Z0-9_]*|\"TLS_[A-Z0-9_]*\"))*[[:space:]]*,?[[:space:]]*(//.*)?$"
	"tls-profile-old|HIGH|Old TLS security profile|Old TLS profile allows insecure TLS 1.0 and 1.1|OldType|TLSProfileOldType"
	"tls-profile-custom|MEDIUM|Custom TLS security profile|Custom TLS profile needs manual review for compliance|CustomType|TLSProfileCustomType"
	"grpc-insecure|CRITICAL|gRPC insecure connection|gRPC connection without TLS (plaintext)|grpc\.WithInsecure()\|grpc\.Dial.*insecure\.NewCredentials()\|grpc\.NewClient.*insecure\.NewCredentials()"
)
