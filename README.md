![CI](https://github.com/muhammadbilalll380/docnow-api-deployment/actions/workflows/ci.yml/badge.svg)

# DocNow API: Security Controls, CI and Deployment

Node.js API with JWT authentication, zod input validation and a token-bucket rate limiter (20 requests/minute per IP).

**Live URL (HTTPS):** https://docnow-api-deployment-production.up.railway.app
**Health check:** https://docnow-api-deployment-production.up.railway.app/health (returns HTTP 200 with `{"status":"ok"}`)

## Local setup
```
npm install
export JWT_SECRET="change-me"
npm start
npm test
```

## CI/CD
`.github/workflows/ci.yml` runs on every push and pull request: unit tests with coverage, ESLint security plugin, OWASP ZAP baseline scan.

On a push to `main`, after all checks pass, the workflow builds the Docker image, pushes it to GitHub Packages and then checks the live `/health` endpoint (the `LIVE_URL` repository variable). The step named "Trigger Render deploy" is skipped because the app is hosted on Railway, not Render. New versions are rolled out from the Railway dashboard (see Redeploy).

## Image and tags
Image: `ghcr.io/muhammadbilalll380/docnow-api-deployment`

Every CI run pushes two tags:
- `latest`: the most recent build
- `<commit-sha>`: the full Git commit SHA of that build (for example `38e7f91c67f4c4df1f14523018767e2ec500af97`)

Find tags here: https://github.com/muhammadbilalll380/docnow-api-deployment/pkgs/container/docnow-api-deployment

## Deployment
- Host: Railway (free trial), HTTPS on the generated `up.railway.app` domain, no custom domain
- Source: the image above, pulled from GitHub Packages (package is public)
- Health check path: `/health`
- Secrets are environment variables in Railway, never committed

| Variable | Where | Purpose |
|---|---|---|
| `JWT_SECRET` | Railway service variables | Signs and verifies JWTs |
| `PORT` | Set by Railway | Port the API listens on (defaults to 3000) |
| `LIVE_URL` | GitHub Actions variable | URL checked by CI after publish |

## Redeploy
1. Push to `main`. CI runs the checks and publishes a new `latest` image.
2. Railway dashboard -> project -> service -> **Deployments** -> three dots on the newest deployment -> **Redeploy**. (If you pinned a tag, set the new image tag under **Settings** and save.)
3. Wait for the deployment to show **Active**, then check `https://docnow-api-deployment-production.up.railway.app/health` returns 200.

## Roll back
Option A (fast): Railway dashboard -> service -> **Deployments** -> three dots on the last good deployment -> **Rollback** -> confirm. This restores that deployment's image and variables. Railway keeps old images for a limited time on the free plan, so if the option is missing use Option B.

Option B (always works, uses the SHA tags):
1. Open the package page above and copy the commit-SHA tag of the last good build (match it to the commit in the Actions history).
2. Railway dashboard -> service -> **Settings** -> **Source** -> change the image to `ghcr.io/muhammadbilalll380/docnow-api-deployment:<commit-sha>` and deploy.
3. Confirm the `/health` URL above returns 200.
4. When the fix is ready, set the image back to `:latest`.

If the new version is bad because of a changed variable, restore the old value under **Variables** and deploy again.

## Documentation
- [Security hand-over report](docs/handover-report.md): threat model, test plan, ZAP findings, remediation summary and incident run-book
