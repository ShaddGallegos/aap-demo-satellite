# EDA-to-triage ingress contract

The packaged triage service binds to `127.0.0.1:8182`; do not expose it
directly. Before an EDA execution environment can submit advisory evidence,
the owner must provide a private HTTPS proxy that terminates mutual TLS and
forwards only `/v1/triage` to the loopback service.

Required evidence before an apply action:

- Named AAP/EDA source subnet, reporting-node address, TCP port, and owner.
- Client CA, server certificate, and private-key ownership/rotation record;
  certificate paths and Vault references are allowed, plaintext material is not.
- Nginx or equivalent proxy configuration that requires a verified client
  certificate and denies every route except `POST /v1/triage`.
- Idempotent permanent and runtime firewalld rich rules scoped to that private
  source subnet; no trusted zone and no `0.0.0.0/0` rule.
- Enforcing SELinux evidence, minimal file labels, and a positive and negative
  connectivity test. Never use permissive mode or an unreviewed policy module.
- A rollback command that removes only the owned proxy path/rule after the
  operator verifies no other service depends on it.

This contract intentionally contains no host, subnet, certificate, token, or
credential value. It is not permission to expose the service.
