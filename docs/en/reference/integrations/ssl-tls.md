[Back to section](README.md) · [Home](../../README.md)

# SSL/TLS

Protecting client-server connections in DBVM with TLS: server properties,
certificates, authentication modes, and connection verification.

## Contents

- [1. Overview](#1-overview)
- [2. Server properties](#2-server-properties)
- [3. Certificates](#3-certificates)
- [4. Enabling SSL on the server](#4-enabling-ssl-on-the-server)
- [5. Client connection](#5-client-connection)
- [6. Mutual authentication](#6-mutual-authentication)
- [7. Verifying the connection](#7-verifying-the-connection)
- [8. Errors](#8-errors)
- [9. Limitations](#9-limitations)
- [10. Unresolved issues](#10-unresolved-issues)
- [11. Related documents](#11-related-documents)

## 1. Overview

DBVM supports TLS for the client-server protocol. Secure connections are served
by a separate listener on `SSL_PORT_NO`; the regular TCP port keeps working. The
server and client exchange X.509 certificates in PEM format, and the TLS version
and cipher suite are negotiated by the OpenSSL library shipped with the server.

Two modes are supported:

- only the server presents a certificate (default);
- mutual authentication: the server requires a client certificate and aborts
  the handshake if the client does not present one.

Server certificate verification on the client is disabled by default; it is
enabled by `SSL_VERIFY` or the isql `-ssl_verify` option.

## 2. Server properties

The properties are set in `altibase.properties`. All of them are read at
startup: `ALTER SYSTEM` cannot change them, and a restart is required.

| Property | Purpose | Type | Default | Range |
|---|---|---|---|---|
| `SSL_ENABLE` | Enables the SSL listener. | `UInt` | `0` | `0…1` |
| `SSL_PORT_NO` | SSL listener port. | `UInt` | `20443` | `1024…65535` |
| `SSL_MAX_LISTEN` | Maximum number of pending SSL connections. | `UInt` | `128` | `0…16384` |
| `SSL_CLIENT_AUTHENTICATION` | Requires a client certificate. | `UInt` | `0` | `0…1` |
| `SSL_CIPHER_LIST` | OpenSSL cipher list. | `String` | empty | — |
| `SSL_CA` | CA file trusted by the side. | `String` | empty | — |
| `SSL_CAPATH` | Directory with CA certificates. | `String` | empty | — |
| `SSL_CERT` | Server certificate. | `String` | empty | — |
| `SSL_KEY` | Server private key. | `String` | empty | — |

`SSL_CLIENT_AUTHENTICATION=1` requires `SSL_CA` to point to a CA file: the
server loads the list of CA names from it and sends that list to the client
when requesting a certificate. Trust in a client certificate is determined by
the CAs in `SSL_CA`/`SSL_CAPATH`. Paths may start with `?`, which expands to
`$ALTIBASE_HOME`.

## 3. Certificates

To start the SSL listener, the server needs a certificate and its matching
private key in PEM format. The private key must not be password-protected: no
password is requested when it is loaded.

Minimum file set:

| File | Content |
|---|---|
| `server-cert.pem` | Server certificate signed by the CA. |
| `server-key.pem` | Server private key. |
| `ca-cert.pem` | CA certificate that issued the server certificate. |
| `client-cert.pem` | Client certificate for mutual authentication. |
| `client-key.pem` | Client private key. |

Example of creating a private CA and a server certificate:

```bash
openssl genrsa -out ca-key.pem 2048
openssl req -x509 -new -key ca-key.pem -out ca-cert.pem \
    -days 3650 -subj "/CN=DBVM Test CA"

openssl genrsa -out server-key.pem 2048
openssl req -new -key server-key.pem -out server.csr -subj "/CN=localhost"

cat > san.ext <<'EOF'
subjectAltName = DNS:localhost, IP:127.0.0.1
EOF

openssl x509 -req -in server.csr -CA ca-cert.pem -CAkey ca-key.pem \
    -CAcreateserial -out server-cert.pem -days 825 -sha256 \
    -extfile san.ext
```

The `san.ext` file sets the `subjectAltName` extension — the names and IP
addresses for which the certificate is valid. The extension is useful for
external TLS clients. The DBVM client library with `SSL_VERIFY=1` verifies only
the certificate chain, while the connection address is checked against `CN`
(`localhost` in the example).

## 4. Enabling SSL on the server

1. Stop the server.
2. Place the certificates and keys, for example in `$ALTIBASE_HOME/cert`.
3. Set the properties in `altibase.properties`:

   ```ini
   SSL_ENABLE = 1
   SSL_PORT_NO = 20443
   SSL_MAX_LISTEN = 128
   SSL_CLIENT_AUTHENTICATION = 0
   SSL_CA   = ?/cert/ca-cert.pem
   SSL_CERT = ?/cert/server-cert.pem
   SSL_KEY  = ?/cert/server-key.pem
   ```

4. Start the server and check the startup log. A successfully registered
   listener produces a line like:

   ```text
   [CM] Listener started :
   SSL on port 20443 [IPV4]
   ```

If a certificate or key cannot be read, or they do not match each other, the
listener is not created and the server reports an error from section 8.

## 5. Client connection

For isql, a secure connection is selected by `ISQL_CONNECTION=SSL`. Without
`ISQL_CONNECTION`, TCP is used (`ALTIBASE_PORT_NO`); with `ISQL_CONNECTION=SSL`
and `localhost` without `-port`, the port comes from `ALTIBASE_SSL_PORT_NO`. A
UNIX socket is chosen only with `ISQL_CONNECTION=UNIX` or in `-sysdba` mode on
`localhost`.

```bash
export ISQL_CONNECTION=SSL
isql -s localhost -port 20443 \
    -ssl_ca /path/to/ca-cert.pem -ssl_verify \
    -ssl_cert /path/to/client-cert.pem \
    -ssl_key  /path/to/client-key.pem \
    -u sys -p manager
```

isql options:

| Option | Purpose |
|---|---|
| `-ssl_ca` | CA file for verifying the server certificate. |
| `-ssl_capath` | Directory with CA certificates. |
| `-ssl_cert` | Client certificate. |
| `-ssl_key` | Client private key. |
| `-ssl_verify` | Enable server certificate verification. |
| `-ssl_cipher` | Cipher list. |

The client library connection string uses the keywords `CONNTYPE=SSL`,
`PORT_NO`, `SSL_CA`, `SSL_CAPATH`, `SSL_CERT`, `SSL_KEY`, `SSL_VERIFY`, and
`SSL_CIPHER`. `SSL_VERIFY=1` enables server certificate verification; it is
disabled by default.

## 6. Mutual authentication

To require a client certificate, set `SSL_CLIENT_AUTHENTICATION=1` and specify
`SSL_CA`. The server requests the certificate during the handshake and aborts
the connection if the client does not present one.

In this mode the client passes `-ssl_cert` and `-ssl_key` (or the corresponding
connection-string keywords). The client certificate must be signed by the same
CA that is specified in `SSL_CA`.

## 7. Verifying the connection

An established SSL connection is visible in `V$SESSION`: `COMM_NAME` starts
with `SSL`, and `SSL_CIPHER` contains the negotiated cipher suite.

```sql
SELECT ID, DB_USERNAME, COMM_NAME, SSL_CIPHER
FROM V$SESSION
WHERE COMM_NAME LIKE 'SSL%';
```

An empty `SSL_CIPHER` means the session was established without TLS.

## 8. Errors

| Code | Cause |
|---|---|
| `ERR-710A0` | Failed to load a certificate. |
| `ERR-710A1` | Failed to load a private key. |
| `ERR-710A2` | The private key does not match the certificate. |
| `ERR-710A3` | TLS handshake failed. |
| `ERR-710A4` / `ERR-710A5` | TLS read or write failed. |
| `ERR-710A6` | TLS shutdown failed. |
| `ERR-710A7` | Failed to load trusted CA certificates from the specified location. |
| `ERR-710A8` | Failed to load the client CA list. |
| `ERR-710A9` | Failed to establish a TLS connection. |
| `ERR-710AA` | Failed to verify the peer certificate. |
| `ERR-710AB` | General TLS operation error. |
| `ERR-91015` | Communication failure with the server, including an SSL connection. |

## 9. Limitations

- The `SSL_*` properties cannot be changed on a running server: a restart is
  required.
- The private key is loaded without a password prompt, so a password-protected
  key is not suitable.
- `SSL_CIPHER_LIST` is passed to `SSL_CTX_set_cipher_list` and restricts TLS 1.2
  and earlier cipher suites; it does not affect TLS 1.3 ciphers.
- The TLS session cache is disabled: sessions are not resumed.
- Server certificate verification on the client is disabled by default; enable
  `SSL_VERIFY`/`-ssl_verify` to protect against impersonation.
- The client library in the driver package does not support SSL in the current
  build; secure connections are available through isql and the client shipped
  with the server.

## 10. Unresolved issues

- The DBVM client library does not check the host name against the SAN: with
  `SSL_VERIFY=1` it verifies only the certificate chain, while the connection
  address is checked against `CN`. External TLS clients use the SAN.

## 11. Related documents

- [Configuration](../configuration.md) — `SSL_*` properties.
- [isql](../utilities/isql.md) — `-ssl_*` options.
- [Data dictionary](../data-dictionary.md) — `V$SESSION`, `SSL_CIPHER`.
- [Error codes](../error-codes.md) — `ERR-710A0…710AB`.

[Back to section](README.md) · [Home](../../README.md)
