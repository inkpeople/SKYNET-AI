# Supabase API key migration audit — 2026-12-13

## Scope and evidence

Audited the linked Supabase project `inkpeople's Project` (ref `jgzzdsittnzomedvsspj`) and all 28 active Edge Functions returned by the Supabase management API. Function source was fetched read-only. No production function was redeployed or changed during this audit.

Supabase's current migration guide says legacy `anon` and `service_role` keys continue working **until the end of 2026**, not indefinitely. It maps:
- `anon` → `sb_publishable_...`
- `service_role` → `sb_secret_...`

For Edge Functions, the modern environment variables are JSON dictionaries:
- `SUPABASE_PUBLISHABLE_KEYS`
- `SUPABASE_SECRET_KEYS`

Read the key by name (normally `default`) after parsing JSON. New keys are opaque, not JWTs. For requests using the new key, send it in `apikey`, not as a fabricated `Authorization: Bearer sb_...` JWT. See the official migration guide:
https://supabase.com/docs/guides/getting-started/migrating-to-new-api-keys

## Project key state

- Project status: ACTIVE_HEALTHY.
- A modern publishable key exists and is enabled.
- The legacy anon key is still enabled.
- This audit did not retrieve or expose a secret key value.
- Do not disable either legacy key until every caller and deployed version has been migrated and verified.

## Edge Function inventory

The source scan below flags references to legacy environment variable names. A function can contain fallback logic for modern keys; a positive legacy flag means the old variable is still referenced in source and needs review, not necessarily that the function currently fails.

| Function | Version | verify_jwt | Legacy anon ref | Legacy service-role ref |
|---|---:|---:|---:|---:|
| inkos-send-care-vk | 27 | false | no | yes |
| ramzes-content-engine | 12 | false | no | yes |
| tattoo-calendar-yandex-callback | 13 | false | no | yes |
| tattoo-manager-bot | 75 | false | no | yes |
| telegram-publisher | 39 | true | no | no |
| social-data | 18 | false | no | no |
| inkos-vk-callback | 27 | false | no | yes |
| tattoo-manager-ai | 28 | false | no | yes |
| fittrack-ai | 20 | true | no | no |
| smm-agent | 50 | false | no | yes |
| tattoo-calendar-yandex | 13 | false | no | yes |
| inkos-vk-avatar | 18 | false | no | no |
| inkos-telegram-bot | 35 | false | no | yes |
| inkos-ai-assistant | 43 | true | no | no |
| tattoo-task-reminders | 29 | false | no | yes |
| instagram-oauth | 19 | false | no | yes |
| upload-media | 40 | false | no | no |
| inkos-telegram-link | 27 | false | no | yes |
| smm-ai-chat | 18 | false | no | no |
| inkos-vk-link | 27 | false | no | yes |
| musicband-ai | 43 | true | no | no |
| tattoo-calendar-apple | 13 | false | no | yes |
| inkos-send-care | 28 | false | no | yes |
| inkos-session-reminders | 35 | false | no | yes |
| inkos-vk-existing-dialog | 27 | false | no | yes |
| fittrack-push | 19 | true | no | yes |
| tattoo-manager-api | 106 | false | no | yes |
| music-team-chat | 12 | true | yes | yes |

Summary:
- 28 active functions inspected.
- 19 still reference `SUPABASE_SERVICE_ROLE_KEY`.
- 1 still references `SUPABASE_ANON_KEY` (`music-team-chat`).
- 8 of the 19 service-role functions have an additional fallback to a custom singular `SUPABASE_SECRET_KEY` variable. This is not the platform-provided `SUPABASE_SECRET_KEYS` JSON dictionary; its presence/value must be verified in the function secrets configuration. The other service-role functions have no equivalent new-key fallback in the inspected source.
- `smm-agent` also accepts an incoming `apikey` header as a candidate service key; this needs a dedicated caller/authentication review and must not be assumed to be safe modern-key support.
- 6 have platform `verify_jwt=true`; these require caller-by-caller auth review before changing the setting.
- Many functions have `verify_jwt=false`; this is not automatically a vulnerability, but their own request authentication and authorization must be checked.

## Safe migration order

1. Confirm modern secret key dictionary is available in Edge Function runtime (`SUPABASE_SECRET_KEYS`) and publishable dictionary (`SUPABASE_PUBLISHABLE_KEYS`). Do not print their values in logs or source.
2. Migrate one low-risk function in a non-production duplicate/staging project first. Parse the JSON dictionary and select the named key; do not treat an `sb_secret` key as a JWT.
3. For each function, inspect whether it uses Supabase JS, raw fetch, Authorization headers, user JWT forwarding, Storage, or service-role bypass. A blind global replacement is unsafe.
4. Migrate user-scoped calls to publishable key + the real user session JWT; keep RLS active.
5. Migrate privileged server calls to secret key only on the server. Keep secret-key operations isolated and narrowly authorized.
6. Review every caller and `verify_jwt` setting. If a function accepts new API keys as its request credential, platform JWT verification cannot validate that opaque key; validate the key deliberately in code or use the recommended Supabase server SDK. If the function authenticates callers using user session JWTs, preserve and test that flow.
7. Test each function's real workflow, including Telegram/VK callbacks, calendar sync, reminders, media uploads, Storage, Music Team chat, and SMM. Check logs and RLS behavior.
8. Only after all callers are migrated and tested, disable legacy keys. Keep a rollback window.

## Production changes deliberately not made

No Edge Function was redeployed, no secret was rotated, no legacy key was disabled, and no cron/webhook/client configuration was changed. Those are live changes to Tattoo Manager and Music Team and must follow per-function tests; a blind mass replacement could break both products or accidentally widen access by bypassing RLS.

## Database-side callers and Vault metadata

A read-only SQL inventory also found:
- 4 active `pg_cron` jobs. Three call Edge Functions every minute: `smm-agent`, `inkos-session-reminders`, and `fittrack-push`. The fourth runs daily at 02:15 and does not directly reference API key variables or literal legacy/new key prefixes.
- The cron command text contains no direct legacy key environment-variable names, no JWT-looking key literal, and no literal `sb_secret_`/`sb_publishable_` prefix.
- Database triggers inspected do not directly reference legacy or modern API key names.
- Vault contains entries named `ramzes_project_url`, `ramzes_publishable_key`, and `ramzes_secret_key`. The `ramzes_secret_key` value has the `sb_secret_...` format. Values were not printed. The `ramzes_publishable_key` entry did not match the modern `sb_publishable_...` prefix in this metadata check and needs a separate safe format/ownership check before use.
- Because the cron jobs call functions that still reference legacy service-role variables, their schedules are indirect dependencies and must be retested after each function migration.
