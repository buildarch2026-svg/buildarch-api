<p align="center"><a href="https://laravel.com" target="_blank"><img src="https://raw.githubusercontent.com/laravel/art/master/logo-lockup/5%20SVG/2%20CMYK/1%20Full%20Color/laravel-logolockup-cmyk-red.svg" width="400" alt="Laravel Logo"></a></p>

<p align="center">
<a href="https://github.com/laravel/framework/actions"><img src="https://github.com/laravel/framework/workflows/tests/badge.svg" alt="Build Status"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/dt/laravel/framework" alt="Total Downloads"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/v/laravel/framework" alt="Latest Stable Version"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/l/laravel/framework" alt="License"></a>
</p>

## About Laravel

Laravel is a web application framework with expressive, elegant syntax. We believe development must be an enjoyable and creative experience to be truly fulfilling. Laravel takes the pain out of development by easing common tasks used in many web projects, such as:

- [Simple, fast routing engine](https://laravel.com/docs/routing).
- [Powerful dependency injection container](https://laravel.com/docs/container).
- Multiple back-ends for [session](https://laravel.com/docs/session) and [cache](https://laravel.com/docs/cache) storage.
- Expressive, intuitive [database ORM](https://laravel.com/docs/eloquent).
- Database agnostic [schema migrations](https://laravel.com/docs/migrations).
- [Robust background job processing](https://laravel.com/docs/queues).
- [Real-time event broadcasting](https://laravel.com/docs/broadcasting).

Laravel is accessible, powerful, and provides tools required for large, robust applications.

## Flutter web CORS

Set `CORS_ALLOWED_ORIGINS` to a comma-separated list of exact Flutter web
origins. The local defaults permit `localhost:5173` and `127.0.0.1:5173`;
production deployments must set the deployed app origin. This allows API and
middleware-served storage requests without enabling cross-origin access from
arbitrary websites. If the web server serves files in `public/storage`
directly, configure the same origin allowlist in that server as well; those
responses bypass Laravel middleware.

## Build Arch account capabilities

`GET /api/public/ping` is a public connectivity endpoint and does not require
authentication. It returns the plain text `Hi` and is limited to 60 requests
per minute.

The authenticated `GET /api/me` and `GET /api/account/access` endpoints report
the current account and its Main App capability. `POST /api/account/upgrade`
accepts a validated `role` (`homeOwner`, `contractor`, or `designer`) plus the
existing profile's `name` and `location`; it updates the same user in a
database transaction. Community posts and profiles remain attached to that
user. Project-management routes reject accounts without a Main App role.
Apply pending schema changes with `php artisan migrate` after reviewing and
backing up the target database; do not reset existing user data.

Community-only registration uses the existing OTP/Google authentication and
the same users table. `POST /api/community/register` is an alias for the
authenticated Community-profile registration endpoint. Profession is optional
and does not determine project authorization. The Community display name and
selected location are also synchronized to the account's `users.name` and
`users.location` fields on registration and profile edits. Apply the
`2026_11_15_000001_sync_community_identity_to_users.php` migration to
backfill existing Community profiles without replacing an account location
when the Community location is unset.

## Community phone contacts

Community member profiles never expose phone numbers to the public. A member
must send a phone contact request and the receiver must accept before either
member can access the other's number. Requests are listed through the
authenticated `/api/community/contact-requests` endpoints; accepted contacts
are listed at `/api/community/contacts`. Either member can revoke the shared
permission. Blocking a Community member also revokes accepted access and
prevents new requests while the block remains. Apply the additive contact
migration with `php artisan migrate`.

## Construction Job Portal

Apply the additive job-portal migration with `php artisan migrate`. It adds
seeker preferences, job details, notification history, and construction
categories without recreating existing tables. Keep a queue worker running
(`php artisan queue:work --queue=notifications,default --tries=3`) to deliver
application and nearby-job notifications. The nearby matcher queues pushes
through Firebase Cloud Messaging, so configure the API's Firebase credentials
and device tokens. Run Laravel's scheduler (`php artisan schedule:work`, or
configure the production scheduler to run `php artisan schedule:run` each
minute) to expire jobs past their application deadline.

Job portal endpoints are authenticated under `/api/jobs`. Only authenticated
Community members can create employer or seeker profiles and post jobs.
Matching uses stored coordinates, category and radius preferences; it does not
compare location-name strings. Phone numbers in employer and applicant
responses honor the Community profile's phone-visibility setting.

## Learning Laravel

Laravel has the most extensive and thorough [documentation](https://laravel.com/docs) and video tutorial library of all modern web application frameworks, making it a breeze to get started with the framework.

You may also try the [Laravel Bootcamp](https://bootcamp.laravel.com), where you will be guided through building a modern Laravel application from scratch.

If you don't feel like reading, [Laracasts](https://laracasts.com) can help. Laracasts contains thousands of video tutorials on a range of topics including Laravel, modern PHP, unit testing, and JavaScript. Boost your skills by digging into our comprehensive video library.

## Laravel Sponsors

We would like to extend our thanks to the following sponsors for funding Laravel development. If you are interested in becoming a sponsor, please visit the [Laravel Partners program](https://partners.laravel.com).

### Premium Partners

- **[Vehikl](https://vehikl.com/)**
- **[Tighten Co.](https://tighten.co)**
- **[WebReinvent](https://webreinvent.com/)**
- **[Kirschbaum Development Group](https://kirschbaumdevelopment.com)**
- **[64 Robots](https://64robots.com)**
- **[Curotec](https://www.curotec.com/services/technologies/laravel/)**
- **[Cyber-Duck](https://cyber-duck.co.uk)**
- **[DevSquad](https://devsquad.com/hire-laravel-developers)**
- **[Jump24](https://jump24.co.uk)**
- **[Redberry](https://redberry.international/laravel/)**
- **[Active Logic](https://activelogic.com)**
- **[byte5](https://byte5.de)**
- **[OP.GG](https://op.gg)**

## Contributing

Thank you for considering contributing to the Laravel framework! The contribution guide can be found in the [Laravel documentation](https://laravel.com/docs/contributions).

## Code of Conduct

In order to ensure that the Laravel community is welcoming to all, please review and abide by the [Code of Conduct](https://laravel.com/docs/contributions#code-of-conduct).

## Security Vulnerabilities

If you discover a security vulnerability within Laravel, please send an e-mail to Taylor Otwell via [taylor@laravel.com](mailto:taylor@laravel.com). All security vulnerabilities will be promptly addressed.

## License

## Google sign-in configuration

Set `GOOGLE_WEB_CLIENT_ID` in the API environment to the Google Web OAuth
client ID used by the Flutter app. Pass that same client ID to Flutter with
`--dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>`. The API requires a Google
ID token and verifies its signature, audience, issuer, and expiration before
using its identity claims.

## Mobile sign-out

Authenticated mobile clients can `POST /api/auth/logout` with their bearer
token to revoke that token without signing out the user's other devices.

## Project invitations

Run `php artisan migrate --force` after deploying invitation code to add the
project-membership and invitation tables. The migrations preserve existing
users and projects. Project owners can create/list/revoke Contractor or
Designer invitations; authenticated matching-role users can view, accept, or
decline them. Invitation tokens are hashed for lookup and encrypted for owner
QR re-display. Invitations expire after seven days. The invitee name and
designation are saved on the project membership when accepted, so a member can
have different project-specific details in each team. Older memberships
without those values fall back to the user's profile name and account role.
The owner invitation list returns only pending invitations that have not
expired. Accepted invitations are retained as history and marked removed when
their member is removed from the project.

The authenticated endpoints are `POST/GET /api/projects/{project}/invitations`,
`POST /api/projects/{project}/invitations/{invitation}/revoke`,
`GET /api/invitations/{token}`, and `POST /api/invitations/{token}/accept` or
`decline`. Accepted members can list only projects they own or belong to and
read the authorized project's member names and project-scoped roles.

## Profile phone verification

Authenticated clients request a profile phone verification code with
`POST /api/user/profile/phone/request`, then submit it to
`POST /api/user/profile/phone/verify`. Profile verification requests have a
per-account rate limit separate from the unauthenticated phone sign-in OTP
limit. A phone number already assigned to another account cannot be attached.

## WhatsApp OTP delivery

The Laravel backend selects OTP delivery with `OTP_DELIVERY_DRIVER`. The
development environment example sets it to `log`; if unset, `local` and
`development` default to `log`, while other environments default to
`whatsapp`. Only `log` and `whatsapp` are supported. Selecting `whatsapp`
requires `WHATSAPP_OTP_ENABLED=true` and valid Cloud API configuration; API
failures return a generic HTTP 503 and never fall back to logging.

### Development OTP testing

Set `APP_ENV=local` and `OTP_DELIVERY_DRIVER=log`. Request a code through the
existing app flow, then read the configured Laravel log (usually
`storage/logs/laravel.log`; deployments may use a different `LOG_CHANNEL`).
The log contains the OTP and only the phone number's last four digits. Enter
the OTP in the existing verification screen. No WhatsApp request is made.

### Temporary production log delivery

For controlled testing only, explicitly set `OTP_DELIVERY_DRIVER=log` in the
production API environment. WhatsApp credentials are not required in this
mode. OTPs will be written to the Laravel application log, but never returned
by the API or sent to Flutter logs/UI.

**This is temporary and exposes login codes to anyone who can read the
application logs. Do not use this mode for real customer authentication.**
Restrict log access to authorized server administrators, avoid copying codes
into tickets or chat, and switch to WhatsApp as soon as the client configuration
is ready. On the documented EC2 deployment, the usual log file is
`/var/www/buildarch/buid_arch_api/storage/logs/laravel.log`.

### Switch production to WhatsApp

After Meta setup and template approval, set `OTP_DELIVERY_DRIVER=whatsapp` and
`WHATSAPP_OTP_ENABLED=true` in the production API environment. Provide these
server-side variables; never add credentials to Flutter or source control:

- `WHATSAPP_ACCESS_TOKEN`
- `WHATSAPP_PHONE_NUMBER_ID`
- `WHATSAPP_BUSINESS_ACCOUNT_ID`
- `WHATSAPP_GRAPH_API_VERSION`
- `WHATSAPP_OTP_TEMPLATE`
- `WHATSAPP_OTP_TEMPLATE_LANGUAGE`

The template must be an approved **Authentication** template with a copy-code
OTP button. The API sends the six-digit OTP in the template body and button
parameters to the recipient's E.164 number without the leading `+`, as
required by Meta's [copy-code authentication template guide](https://developers.facebook.com/documentation/business-messaging/whatsapp/templates/authentication-templates/copy-code-button-authentication-templates).
Errors and timeouts are logged without the OTP, token, or provider response.
Test with an authorized WhatsApp recipient and complete OTP verification
before treating delivery as ready; API acceptance alone does not confirm
message receipt.

OTP requests for the same phone number are serialized with a Laravel atomic
cache lock. Multi-instance deployments must use a shared lock-capable cache
store (for example database, Redis, or DynamoDB) and have its lock table
configured; `array` is process-local and `file` locks are suitable only for a
single host. The five-minute expiry, five verification attempts, three
requests per ten minutes, E.164 validation, and single-use verification remain
in effect.

To configure Meta:

1. Set up a Meta Business Portfolio and a WhatsApp Business Account (WABA).
2. Add/verify the business phone number and enable it for the WhatsApp Cloud
   API. Copy its **Phone Number ID** (not the displayed phone number).
3. Create a server-side system-user access token with the required WhatsApp
   messaging permissions (including `whatsapp_business_messaging`); never put
   this token in Flutter or source control.
4. Create an **Authentication** message template with a copy-code OTP button,
   submit it for approval, and wait until Meta marks it approved. Record its
   exact template name and language/locale. The message's code placeholder and
   copy-code button must match Meta's authentication-template format.
5. Provide the API deployment with the environment variables below. The WABA
   ID is retained as configuration for account identification; sending uses
   the phone number ID.

Set the following variable names (values must be supplied by the deployment
owner). When selecting WhatsApp, the access token, phone number ID, enable
flag, Graph API version, template name, and template language are required;
the WABA ID is useful account metadata and is not part of the send request:

- `WHATSAPP_OTP_ENABLED` (`true` when selecting WhatsApp)
- `WHATSAPP_ACCESS_TOKEN`
- `WHATSAPP_PHONE_NUMBER_ID`
- `WHATSAPP_BUSINESS_ACCOUNT_ID`
- `WHATSAPP_GRAPH_API_VERSION`
- `WHATSAPP_OTP_TEMPLATE`
- `WHATSAPP_OTP_TEMPLATE_LANGUAGE`

The API sends the OTP in the authentication template body and button
parameters using the recipient's E.164 number without the leading `+`, as
required by the Cloud API. API failures and timeouts are logged without the
code, token, or provider response; clients receive only a safe retry message.
See Meta's [copy-code authentication template guide](https://developers.facebook.com/documentation/business-messaging/whatsapp/templates/authentication-templates/copy-code-button-authentication-templates).

## Shared project files

Authenticated project owners and accepted members can list and download files:

- `GET /api/projects/{project}/documents`
- `GET /api/projects/{project}/documents/{document}`

The owner or an accepted member can upload a photo or PDF with a multipart
`file` field:

- `POST /api/projects/{project}/documents`

Project-file uploads are limited to 100 MB. Uploads by a member whose project
role is `designer` are categorized as `drawings`; other uploads are categorized
as `general`. Documents are stored on the configured private `local` disk and
download access is checked against project membership. Configure a durable
private storage disk and matching upload limits before production deployment.

## Owner/member chat

The owner and each accepted project member have a private direct conversation.
Only those two participants can list messages, send messages, or download
attachments:

- `GET /api/projects/{project}/members/{memberUserId}/messages?after_id=0`
- `POST /api/projects/{project}/members/{memberUserId}/messages` with JSON
  `{ "body": "Message text" }` (up to 4,000 characters)
- `POST /api/projects/{project}/members/{memberUserId}/messages/attachments`
  with multipart `file` and `message_type` (`image`, `file`, or `voice`)
- `GET /api/projects/{project}/members/{memberUserId}/messages/{message}/attachment`

Chat attachments are limited to 25 MB and are stored on the private `local`
disk. Images, PDFs, and supported audio formats are checked against their
content signature. The current five-minute voice-note duration limit is
enforced by the Flutter recorder UI; the API currently validates file type and
size, not audio duration.

## Project notifications

Authenticated project participants can list their latest notifications and mark
individual notifications as read:

- `GET /api/notifications`
- `POST /api/notifications/{notificationId}/read`

Project file uploads notify every other project participant. Direct chat
messages and chat attachments notify the other conversation participant.
Notifications are stored per recipient and include unread state; run
`php artisan migrate --force` after deploying this feature. The Flutter app
shows them from the notification bell on the Projects and Project Dashboard
screens.

## Firebase chat push notifications

Authenticated devices register their FCM token with `POST /api/push-tokens`
and remove it with `DELETE /api/push-tokens`. Tokens are encrypted at rest and
uniquely associated with one account; sign-out removes the current device
token. Chat notifications are queued on the `notifications` queue and sent
through Firebase Cloud Messaging HTTP v1. Configure `FIREBASE_PROJECT_ID` and
`FIREBASE_CREDENTIALS` in the API environment, where the latter is an absolute
path to a server-only service-account JSON file. Keep that file outside source
control. Run `php artisan migrate --force` and a queue worker listening on
`notifications,default`. If Firebase credentials are unavailable, chat and
database notifications continue to work and the API logs the push
configuration/delivery failure.

## Project lifecycle and team access

After deploying the project lifecycle API, run
`php artisan migrate --path=database/migrations/2026_10_28_000005_add_project_lifecycle_state.php --force`
to add the nullable archive and soft-delete timestamps. Existing projects are
preserved. Project owners can update project name, location, coordinates, and
type with `PATCH /api/projects/{project}`, archive with
`POST /api/projects/{project}/archive`, and restore an archived or deleted
project with `POST /api/projects/{project}/restore`. `DELETE
/api/projects/{project}` is recoverable: it hides the project from members and
marks it deleted without cascading into its files, messages, memberships, or
transactions. Soft-deleted projects are excluded from `GET /api/projects`;
the owner can restore a deleted project by ID later.

Only the project owner can remove an accepted member with
`DELETE /api/projects/{project}/members/{memberUserId}`. The removed user loses
access to project APIs immediately; historical messages and transactions are
retained for the project. Archived and deleted projects reject project-scoped
requests and do not accept invitations until the owner restores them.

## Project payment transaction retries

`POST /api/projects/{project}/transactions` accepts an optional `attempt_id`.
Callers should reuse the same ID when retrying a request whose outcome is
unknown. Replaying an ID for the same payer, project, and transaction details
returns the existing transaction with HTTP 200 instead of creating a duplicate;
the original current status and provider reference are preserved. Reusing an ID
with different transaction details, payer, or project returns HTTP 409. The
first successful request returns HTTP 201. Requests without an `attempt_id`
are not idempotent.

## Community

Run `php artisan migrate --force` to add the Community profile, category, post,
comment, like, and report tables. The migration seeds the standard discussion
categories. Community profiles reference the existing `users` table; Community
professions do not modify account or project roles.

All Community routes require the existing authenticated bearer token. The API
supports profile registration and editing (`GET/POST/PATCH
/api/community/profile`), profile image upload/removal, categorized and
paginated feeds (`GET /api/community/feed`), recent previews, member profiles
and posts, post creation/edit/deletion, likes, comments and one-level replies,
and post/comment reports. New posts accept up to five images in the `images[]`
multipart field. Post updates accept `POST` (multipart upload) and `PATCH`
(JSON). Uploaded profile and post images use the private `local` disk and are
served through authenticated media routes; configure durable private storage
before production deployment.

Community phone visibility is opt-in and defaults to disabled. The
`is_phone_visible` profile setting controls whether `phone_number` is returned
by `GET /api/community/profiles/{profile}` to authenticated Community members;
phone numbers are not included in feed, post, or comment author responses.
Applying the standard migrations adds this setting without changing the
authentication phone number used for login and verification.

Set `COMMUNITY_MODERATOR_USER_IDS` to a comma-separated list of existing user
IDs to enable report review and content hiding, for example
`COMMUNITY_MODERATOR_USER_IDS=12,34`. Leave it unset to disable moderator
actions. The module does not add a role or private messaging system.

The Laravel framework is open-sourced software licensed under the [MIT license](https://opensource.org/licenses/MIT).

## Construction Job Portal

Run `php artisan migrate --force` to add construction job categories and
postings, applications, saved jobs, and job reports, and to extend existing
Community profiles with shared trade and notification preferences. The
ownership migration backfills user IDs from legacy employer/seeker records and
keeps those tables and their data intact. New job posts and applications use
the authenticated user directly; separate employer/seeker profile routes are
disabled.

All `/api/jobs` routes require Sanctum authentication. They provide category,
search/feed/detail APIs, job creation and status management, saved jobs,
applications and applicant review, protected resume downloads, reporting, and
pagination. Community profile updates manage nearby-job preferences.
Nearby searches use an indexed coordinate bounding box and Haversine distance
ordering. Resume files are stored privately and exposed only to the applicant
and the job poster for that application.

Set `JOB_PORTAL_MODERATOR_USER_IDS` to a comma-separated list of existing user
IDs to enable reported-job review and resolution. Job-post and application notifications use the existing database/Firebase
notification pipeline; keep the configured queue worker running in production.
