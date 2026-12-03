<?php
// PHP TLS anti-pattern fixtures.
curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
curl_setopt($ch, CURLOPT_SSL_VERIFYHOST, 0);

$context = stream_context_create(['ssl' => [
    'verify_peer' => false,
    'verify_peer_name' => false,
]]);

$client = new GuzzleHttp\Client(['verify' => false]);

// INFO: PQC key exchange and signatures
$pqcKem = openssl_pkey_new(['private_key_type' => 'ML-KEM-1024']);
$pqcSignature = openssl_pkey_new(['private_key_type' => 'ML-DSA-87']);
