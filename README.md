# cal-diy-build

Builds [Cal.diy](https://github.com/calcom/cal.diy) (MIT) container images from source and pushes them to GHCR:

- `ghcr.io/nimshkedy/cal-diy-web`: the web app (booking pages, settings, embed)
- `ghcr.io/nimshkedy/cal-diy-api-v2`: API v2 (slots and bookings)

The web image is tagged `<upstream commit>-b<this repo's commit>` (the second part pins the branding), plus `latest`. API v2 is tagged with the upstream commit.

**Branding.** The web build swaps in Tipline's icons from `branding/public/` (favicons, touch and tile icons, the in-app icon SVG, the web manifest) and sets the product name with the `app_name` input (default "Tipline Scheduling"). Both are baked in at build time, so changing either means a rebuild. The icons are generated from `tipline.ai/assets/tipline-icon-256.png` and `tipline.ai/favicon.ico`. `public/emails/logo.png` replaces the "Cal.diy" wordmark at the foot of every email; `branding/make_email_logo.py` regenerates it (the Tipline lockup in Plus Jakarta Sans, sized for the email's 89×19 slot). The name setting alone misses the places where upstream hard-codes "Cal.diy", so the build also rewrites those to the app name: the login heading, the logo's alt text, the email-embed "Powered by" line, and every translated string (about 1,160 across 44 languages, used by pages and emails). Each rewrite asserts its count, so the build fails if upstream moves one.

**Google invites.** Upstream creates, updates and deletes Google Calendar events with `sendUpdates: "none"` because Cal.diy emails guests itself. The build flips all three to `"all"`, so guests also get Google's own invite, reschedule and cancellation emails. The step fails if upstream no longer has exactly three such calls.

**HubSpot app.** `hubspot-app/` is the HubSpot developer project behind Cal.diy's HubSpot integration. It's a private OAuth app in the Impact 11 account. Upload it with the HubSpot CLI (`hs project upload`, run from `hubspot-app/`).

Why this exists: Cal.diy publishes no images, and its build needs 6–16 GB of memory, far more than the small server that runs it.

Run it from **Actions → Build Cal.diy images → Run workflow**. Pin `upstream_ref` to a full 40-character commit SHA (a short SHA fails checkout) so a rebuild is reproducible.

The server runs it at `cal.tipline.ai`, from `/opt/cal-diy` on the n8n droplet.

**Encryption key backup.** `tools/store_encryption_key.sh` copies the server's `CALENDSO_ENCRYPTION_KEY` into Infisical ("Impact 11 Private", `CAL_DIY_CALENDSO_ENCRYPTION_KEY`) and checks the two match by hash. Cal.diy encrypts connected-calendar tokens with that key, so a database restore without it leaves every calendar connection unreadable. Run it by hand: `bash tools/store_encryption_key.sh`.
