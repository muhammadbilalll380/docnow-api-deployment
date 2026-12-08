# Security Hand-over Report: DocNow API

## 1. Overview
Node.js REST API. The Docker image is built by GitHub Actions and published to GitHub Packages, and runs on Railway (free trial) over HTTPS. Secrets are environment variables.

Live URL: see README.

## 2. Threat model
Data flow: Client -> (HTTPS) Railway edge -> API service -> data store (demo, in memory).

| Surface | Main threats | Control in place |
|---|---|---|
| Authentication | Token theft, forged or expired JWT, brute force | JWT HS256 with 1h expiry, algorithm pinned, rate limit on all routes |
| Authorization | Access without a token | `requireAuth` on every non-public route |
| Input handling | Malformed JSON, extra fields, injection payloads | zod strict schemas, 10 kb body limit, 400 on bad input |
| Abuse / DoS | Request flooding | Token bucket, 20 requests/minute per IP, 429 |
| Secrets | Hard-coded keys | `JWT_SECRET` from environment or Docker secret, never committed |
| Configuration | Missing security headers, stack traces | Generic error handler (see ZAP findings for header gaps) |

Diagram: https://github.com/muhammadbilalll380/docnow-api-threat-model

## 3. Test plan and results
- 14 automated Jest/Supertest unit tests (login, JWT validation, expired and forged tokens, input validation, malformed JSON, rate limiting) run in CI on every push with coverage reported.
- ESLint with the security plugin runs in CI and fails on any finding.
- OWASP ZAP baseline scan runs in CI against the Docker lab and fails the build on High alerts.
- Test cases planned but not automated: BOLA, mass assignment, admin-endpoint access (no such endpoints in this demo).

## 4. ZAP findings
Source: latest CI run, ZAP baseline job summary (XML report artifact `zap-report`).

- **CSP: Failure to Define Directive with No Fallback** — Risk: Medium (Confidence: High)
- **Permissions Policy Header Not Set** — Risk: Low (Confidence: Medium)
- **Server Leaks Information via "X-Powered-By" HTTP Response Header Field(s)** — Risk: Low (Confidence: Medium)
- **Storable and Cacheable Content** — Risk: Informational (Confidence: Medium)

High severity alerts: none (the build fails if any appear).

## 5. Remediation summary
Done:
- JWT authentication, strict validation and rate limiting added
- Secrets moved to environment variables and Docker secrets
- Trust-proxy setting so rate limiting uses the real client IP behind the host proxy

Open items:
- **CSP: Failure to Define Directive with No Fallback:** Configure strict `Content-Security-Policy` fallback directives (`default-src 'none'`, `frame-ancestors 'none'`) via Helmet or custom response headers.
- **Permissions Policy Header Not Set:** Add a restrictive `Permissions-Policy` header disabling unused browser features.
- **Server Leaks Information via "X-Powered-By" HTTP Response Header Field(s):** Disable Express `x-powered-by` header (`app.disable('x-powered-by')` or Helmet).
- **Storable and Cacheable Content:** Set `Cache-Control: no-store` on sensitive API responses.

Known limitations: demo user is hard-coded, rate-limit state is in memory (single instance), no refresh tokens, ZAP scan covers unauthenticated paths only.

## 6. Incident response run-book
1. **Detect:** CI live health check fails, Railway shows a crashed deployment (email alert), or users report errors or abuse.
2. **Triage:** Railway dashboard -> service -> **Deployments** -> **View logs**. Look for 5xx, repeated 401 or 429 from one source, unusual traffic.
3. **Contain:**
   - Suspected token or secret leak: change `JWT_SECRET` under **Variables** and deploy. All existing tokens become invalid.
   - Active abuse or breach: remove the public domain (**Settings** -> **Networking**) or stop the service so it stops serving traffic.
4. **Recover:** Roll back (README -> Roll back, Option A or the commit-SHA image tag in Option B). Verify with `/health`.
5. **Fix:** Reproduce locally, add a unit test, push to `main`, let CI publish a new image, then redeploy.
6. **Review:** Write a short post-incident note: what happened, timeline, root cause, fix, follow-ups. Update this report.
