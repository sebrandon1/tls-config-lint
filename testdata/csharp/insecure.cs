using System.Net;
using System.Net.Http;
using System.Net.Security;
using System.Security.Authentication;

class InsecureTls {
    void Configure() {
        ServicePointManager.ServerCertificateValidationCallback = (sender, cert, chain, errors) => true;
        var handler = new HttpClientHandler {
            ServerCertificateCustomValidationCallback = (request, cert, chain, errors) => true
        };
        var protocols = SslProtocols.Tls11;
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls11;

        // INFO: PQC key exchange and signatures
        using var pqcKem = MLKem.GenerateKey(MLKemAlgorithm.MLKem1024);
        using var pqcSignature = MLDsa.GenerateKey(MLDsaAlgorithm.MLDsa87);
    }
}
