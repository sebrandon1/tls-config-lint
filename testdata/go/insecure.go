package main

import (
	"crypto/tls"
	"net/http"
)

func createInsecureClient() *http.Client {
	// CRITICAL: Disables certificate verification
	tr := &http.Transport{
		TLSClientConfig: &tls.Config{
			InsecureSkipVerify: true,
		},
	}
	return &http.Client{Transport: tr}
}

func weakTLSConfig() *tls.Config {
	// HIGH: Using TLS 1.0
	return &tls.Config{
		MinVersion: tls.VersionTLS10,
		MaxVersion: tls.VersionTLS11,
	}
}

func cappedTLS() *tls.Config {
	// MEDIUM: Prevents TLS 1.3
	return &tls.Config{
		MaxVersion: tls.VersionTLS12,
	}
}

func strictTLS() *tls.Config {
	// INFO: Forces TLS 1.3
	return &tls.Config{
		MinVersion:               tls.VersionTLS13,
		PreferServerCipherSuites: true,
		CurvePreferences:         []tls.CurveID{tls.X25519},
	}
}

func hardcodedConfig() *tls.Config {
	// INFO: Hardcoded tls.Config
	return &tls.Config{
		MinVersion: tls.VersionTLS12,
	}
}

func weakCiphers() *tls.Config {
	// HIGH: 3DES cipher suite
	// CRITICAL: RC4 cipher suite
	// CRITICAL: NULL cipher suite
	return &tls.Config{
		CipherSuites: []uint16{
			tls.TLS_RSA_WITH_3DES_EDE_CBC_SHA,
			tls.TLS_RSA_WITH_RC4_128_SHA,
			tls.TLS_RSA_WITH_NULL_SHA,
		},
	}
}

func insecureGRPC() {
	// CRITICAL: gRPC without TLS
	conn, _ := grpc.Dial("localhost:50051", grpc.WithInsecure())
	_ = conn

	// CRITICAL: gRPC with insecure.NewCredentials()
	conn2, _ := grpc.Dial("localhost:50051", grpc.WithTransportCredentials(insecure.NewCredentials()))
	_ = conn2
}

func oldTLSProfile() {
	// HIGH: Old TLS profile allows TLS 1.0/1.1
	profileType := configv1.OldType
	_ = profileType

	// MEDIUM: Custom profile needs review
	customType := configv1.CustomType
	_ = customType
}

func suppressedFindings() {
	// These lines have inline suppression and should NOT produce findings
	tr := &http.Transport{TLSClientConfig: &tls.Config{InsecureSkipVerify: true}} // tls-lint:ignore
	_ = tr

	cfg := &tls.Config{MinVersion: tls.VersionTLS10} // tls-lint:ignore:min-version-tls10
	_ = cfg
}

func postQuantumSetup() {
	pqcConfig := &tls.Config{CurvePreferences: []tls.CurveID{tls.X25519MLKEM768, tls.SecP384r1MLKEM1024, tls.MLKEM1024}}
	_ = pqcConfig
	kemKey, _ := mlkem.GenerateKey1024()
	_ = kemKey
	mldsaKey, _ := mldsa.GenerateKey(mldsa.MLDSA65)
	_ = mldsaKey
}

func rc4CipherSuitesSingleLine() *tls.Config {
	// CRITICAL: RC4 assigned to CipherSuites on one line
	return &tls.Config{CipherSuites: []uint16{tls.TLS_RSA_WITH_RC4_128_SHA}}
}

func rc4CipherSuitesMultiLine() *tls.Config {
	// CRITICAL: RC4 constant alone on a line inside a slice literal
	return &tls.Config{
		CipherSuites: []uint16{
			tls.TLS_RSA_WITH_RC4_128_SHA,
		},
	}
}

func rc4CipherNamesMultiLine() *tls.Config {
	// CRITICAL: RC4 suite name string alone on a line inside a slice literal
	return &tls.Config{
		CipherSuites: []string{
			"TLS_ECDHE_RSA_WITH_RC4_128_SHA",
		},
	}
}

func cbcCipherSuites() *tls.Config {
	// HIGH: CBC suite assigned to CipherSuites
	return &tls.Config{
		CipherSuites: []uint16{
			tls.TLS_RSA_WITH_AES_128_CBC_SHA,
		},
	}
}

func inlineCipherSuiteAssignments() {
	suites := []uint16{tls.TLS_RSA_WITH_RC4_128_SHA, tls.TLS_RSA_WITH_AES_128_GCM_SHA256, tls.TLS_RSA_WITH_NULL_SHA, tls.TLS_RSA_WITH_3DES_EDE_CBC_SHA}
	suiteNames := []string{"TLS_RSA_WITH_RC4_128_SHA", "TLS_RSA_WITH_AES_128_GCM_SHA256", "TLS_RSA_WITH_NULL_SHA", "TLS_RSA_WITH_3DES_EDE_CBC_SHA"}
	_, _ = suites, suiteNames
}

func varCipherSuiteDeclarations() {
	var suites = []uint16{tls.TLS_RSA_WITH_RC4_128_SHA, tls.TLS_RSA_WITH_AES_128_GCM_SHA256, tls.TLS_RSA_WITH_NULL_SHA, tls.TLS_RSA_WITH_3DES_EDE_CBC_SHA}
	var suiteNames = []string{"TLS_RSA_WITH_RC4_128_SHA", "TLS_RSA_WITH_AES_128_GCM_SHA256", "TLS_RSA_WITH_NULL_SHA", "TLS_RSA_WITH_3DES_EDE_CBC_SHA"}
	_, _ = suites, suiteNames
}

func rc4CipherSuitesMultipleMembers() *tls.Config {
	preferredSuite := uint16(tls.TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256)
	return &tls.Config{
		CipherSuites: []uint16{
			tls.TLS_RSA_WITH_RC4_128_SHA, preferredSuite, // legacy
		},
	}
}
