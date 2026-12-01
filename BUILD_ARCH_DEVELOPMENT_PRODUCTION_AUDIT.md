# Build Arch - Development and Production Audit

**Audit date:** 2026-11-30  
**Scope:** Read-only inspection of the Flutter app, Laravel API, Android configuration, Git state, and repository documentation.  
**Repository root:** `D:\BUILD_ARCH`

## 1. Executive Summary

Development is **Mostly Complete, but not fully verified end-to-end**. The Flutter dependency set is present, 72 Flutter tests passed, Laravel currently has 129 registered API routes and all 38 migrations marked ran in the configured local database, and the Development signing keystore matches the supplied SHA-1. Static analysis found four issues and the local launcher, Firebase, Google, Reverb, push, and device workflows still require live device verification.

Production is **Partially Configured and not release-ready**. The Production Firebase JSON, Android application ID, AAB flavor build, and extensive build validation are present. However, `android/release-key.properties` is missing, the Production signing properties and Android OAuth registrations cannot be established from the repository, and live AWS/DNS/Reverb/API health remains external verification rather than this audit.

There is also a Gradle separation defect: the Production release signing configuration is attached to the generic `release` build type, so a `developmentRelease` variant could use Production signing when release properties exist. The Development launcher does not explicitly pass `--flavor development`, while the project now has two product flavors.

## 2. Application Architecture

| Layer | Evidence | Assessment |
|---|---|---|
| Flutter client | `buid_arch/lib/`, Flutter 3.47.6 / Dart 3.13.5 | Implemented |
| State/navigation | `lib/main.dart`, `lib/navigation/`, `lib/screens/` | Implemented |
| API client | `lib/services/auth_api_service.dart`, `lib/services/api_configuration.dart` | Implemented |
| Laravel API | `buid_arch_api/app/`, Laravel 12.69.3, PHP 8.2.30 locally | Implemented |
| Authentication | Laravel Sanctum personal access tokens, Google ID-token verification | Implemented |
| Database | 38 Laravel migrations; configured local database status read successfully | Implemented, migration status verified locally |
| Firebase push | Flutter FCM plus Laravel Firebase HTTP v1 push service | Implemented, live delivery not verified |
| Realtime chat | Laravel Reverb over WebSocket | Implemented, local production live status not verified |
| Android | Gradle Kotlin DSL, Java 17, two environment flavors | Partially complete due to signing separation |

Communication flow:

1. Flutter resolves API and Reverb values from `--dart-define` or environment-provided build values.
2. Protected Flutter requests send a Sanctum bearer token.
3. Google Sign-In sends the Google ID token to `POST /api/auth/google`.
4. Laravel verifies the token audience/issuer/expiry and creates or links a user, then returns a Sanctum plain-text token.
5. Realtime chat opens a Reverb WSS/WS connection, obtains the socket ID, authenticates the private channel through Laravel, and subscribes.
6. Firebase Messaging obtains a device token and Flutter registers it through `POST /api/push-tokens`; Laravel sends notifications through Firebase HTTP v1.

## 3. Development Environment Configuration

| Setting | Configured value/status | Evidence |
|---|---|---|
| API | `http://127.0.0.1:8000/api` | `buid_arch/run_on_phone.ps1` |
| Reverb | `127.0.0.1:8080`, HTTP/WS | `run_on_phone.ps1` |
| Firebase project | `build-arch-development` | Development `google-services.json` |
| Android package | `com.buildarchsolutions.buildarch` | Development `google-services.json`, Gradle |
| Firebase Android App ID | Registered in Development JSON | `android/app/src/development/google-services.json` |
| Firebase sender ID | Registered as project number | Development JSON |
| Storage bucket | Registered in Development JSON | Development JSON |
| Google OAuth | Development Web client read from Laravel `.env`; Android client registered in Firebase JSON | `run_on_phone.ps1`, Development JSON |
| Development signer | `buildarch-development-v2.jks` | `android/key.properties`, keystore inventory |
| Git checkpoint | `d0e4193`, `develop` | Git log |

The Development launcher reads `buid_arch_api/.env`, performs local ADB port forwarding, starts PHP/Reverb/queue processes as needed, and passes Dart defines. It does not read the Production build script or Production environment variables.

The main launcher risk is that it does not specify `--flavor development`. Since Gradle now declares `development` and `production` product flavors, launch behavior should be explicitly scoped to Development.

## 4. Development Functionality Audit

| Feature | Status | Evidence |
|---|---|---|
| Google sign-in | Implemented, live device verification not performed | Flutter service, Laravel controller/verifier |
| OTP authentication | Implemented; production delivery may be provider-dependent | OTP routes/controller/tests |
| Saved session and app lock | Implemented | `auth_session_service.dart`, `app_lock_service.dart`, startup gate |
| Account type/profile | Implemented | Account API, Flutter screens |
| Projects and lifecycle | Implemented and unit/API test coverage present | Projects routes/controllers/tests |
| Project invitations | Implemented and test coverage present | Invitations routes/tests |
| Direct/group chat | Implemented | Chat routes/controllers/Reverb events |
| Attachments, voice and location | Implemented | Chat routes/controllers and Flutter services/screens |
| Documents | Implemented | Document routes/tests |
| Transactions | Implemented | Transaction routes/tests |
| Push notifications | Implemented, live delivery not verified | FCM service, Laravel push service/routes |
| Community profiles/posts/comments/reports | Implemented | Community routes/controllers/tests |
| Job portal | Implemented | Job portal routes/controllers/tests |
| Pending phone verification delivery | Partially implemented; external provider required | Repository audit and existing OTP implementation |

`php artisan route:list` registered 129 API routes. `php artisan migrate:status --no-interaction` showed all 38 migration files ran in the configured local database.

## 5. Development Google Sign-In Audit

The Flutter implementation:

- Reads `GOOGLE_WEB_CLIENT_ID` only from a build-time Dart define.
- Calls `GoogleSignIn.instance.initialize(serverClientId: ...)`.
- Retrieves `account.authentication.idToken`.
- Submits it to `POST /api/auth/google`.
- Handles cancellation, client/provider configuration, reauthentication, missing tokens, and API errors.
- Does not use Firebase Authentication for sign-in.

The Laravel implementation:

- Uses `Google\Auth\AccessToken::verify`.
- Requires `GOOGLE_WEB_CLIENT_ID`.
- Validates audience, issuer, subject, verified email, and expiry.
- Creates or links the user and returns a Sanctum token.
- Returns explicit 500/503/401 errors for configuration, verification service, or invalid-token failures.

Logout revokes the current Sanctum token and clears local secure storage/session state.

**Status:** Implemented and previously reported successful in Development, but this audit did not perform a live Google Sign-In call.

## 6. Development Firebase Audit

The Development JSON matches the stated project number, project ID, Android package, and storage bucket. It contains a Development Android OAuth client with the Development SHA-1 certificate hash and a Web OAuth client entry.

No accidental Production Firebase configuration was found in the Development flavor directory. The tracked legacy root `android/app/google-services.json` is present and matches the Development project, so Development builds can be configured through Gradle flavor source directories.

**Status:** Verified from files; runtime FCM initialization and delivery were not executed.

## 7. Development Signing Audit

`android/key.properties` is present and references a valid Development signing configuration. The configured keystore was readable and matched the supplied certificate:

- SHA-1: `21:C1:D0:EF:38:FF:CA:65:8C:9C:32:70:B7:EB:12:E4:56:29:3F:02`
- SHA-256: `58:EC:05:B1:3F:D2:6D:C6:46:DF:B9:CA:EC:A8:4A:32:1A:BC:F8:BE:44:F5:B1:EA:42:9E:5A:DA:61:88:0E:96`

The matching `buildarch-development-v2.jks` exists. The repository also has a separate legacy `buildarch-development.jks`, but `key.properties` selects the v2 keystore.

**Status:** Development signing verified from the keystore metadata.

## 8. Development Completion Verdict

**Verdict: Development Mostly Complete**

Evidence supporting the verdict:

- Flutter 72-test suite passed.
- `flutter analyze` ran and found no errors, but reported one warning and three deprecation/quality infos.
- Laravel 12.69.3/PHP 8.2.30 runtime was read successfully.
- Laravel route registration and local migration status passed read-only checks.
- Development Firebase and signing metadata match the supplied configuration.
- Google, Reverb, API, FCM, and device workflows are coded.

Required remaining verification:

- Live Android launch with `--flavor development`.
- Live local API and Reverb startup through the launcher.
- Live Google Sign-In and Laravel token exchange.
- Live FCM device registration and delivery.
- Live Reverb private-channel subscription.
- End-to-end core workflows on a device.

## 9. Production Firebase Configuration

The Production Firebase JSON at `android/app/src/production/google-services.json` contains:

- Project ID: `build-arch-production-17864`
- Project number: `256914809014`
- Android package: `com.buildarchsolutions.buildarch`
- Android App ID: `1:256914809014:android:635bbee10794462d29c617`
- Storage bucket: `build-arch-production-17864.firebasestorage.app`
- Android API key and application client entries

The Production build script validates project ID, application ID, namespace, package, sender ID, storage bucket, API key, and App ID. Production credentials are not copied into Development.

The untracked file `android/app/google-services-production.json` is an extra copy and should not be relied on; Gradle and the build script use the flavor directory.

**Status:** Production Firebase file verified; external Google Console registration and live FCM delivery are not verified.

## 10. Production Google OAuth Status

Production Flutter Google configuration is supplied through `BUILDARCH_PROD_GOOGLE_WEB_CLIENT_ID` and passed to Laravel and Flutter in the build script. No Production client ID is hardcoded in the script or Flutter source. Development client IDs are not supplied by the Production build script.

The production Firebase JSON currently contains no OAuth client entries. Laravel server configuration, Android SHA-1/SHA-256 registration, and Google Cloud console registration cannot be verified from repository files.

**Status:** NOT VERIFIED externally. The Production Web OAuth client ID is an environment prerequisite, and Android package/signing fingerprints must be registered.

## 11. Production Android Signing Status

- `android/release-key.properties`: missing.
- Production keystore `android/app/keystores-new/buildarch-production.jks`: present.
- A second copy `android/buildarch-production.jks`: present.
- A Development keystore exists separately.
- Gradle can load a Production signing config only if `release-key.properties` is present.
- The build script requires the properties file and referenced keystore.

Production signing fingerprints and the alias used by the release keystore cannot be verified externally or safely reported until the properties and keystore are read with the signing secret. The repository does not print passwords.

**Status:** Signing is not configured for a releasable build because `release-key.properties` is missing.

## 12. Production Build Script Audit

The script:

- Uses `android/app/src/production/google-services.json`.
- Requires Production Firebase project ID, Reverb key, and Google Web OAuth client ID environment variables.
- Rejects a mismatched Firebase project or application ID.
- Dynamically reads Firebase sender ID, App ID, API key, and storage bucket.
- Sets Production API to `https://api.buildarchsolutions.com/api/`.
- Sets Reverb host `ws.buildarchsolutions.com`, port `443`, and HTTPS/WSS scheme.
- Requires `android/release-key.properties`, validates all required fields, validates the keystore exists, and rejects the Development keystore.
- Runs `flutter pub get` and `flutter build appbundle --flavor production --release --no-pub`.
- Verifies `build/app/outputs/bundle/productionRelease/app-production-release.aab`.
- Uses `$ErrorActionPreference = 'Stop'` and checks Flutter exit codes.

Secrets are not printed by normal script output, but Dart defines pass secrets to the build process in the command environment rather than to source files.

**Not executed:** the Production build was not run, per the read-only audit requirement.

## 13. Android Gradle Flavor and Signing Audit

Gradle declares `development` and `production` dimensions and a common application ID/namespace.

Firebase plugin behavior is dependent on flavor source-set placement. The Development and Production JSON files are in the correct flavor directories.

Signing defect: `buildTypes.release` always assigns `productionRelease` when release properties exist. It is not specifically conditioned on the `production` flavor. Therefore `developmentRelease` can inherit Production signing.

Also:

- The Development launch command lacks `--flavor development`.
- Production launch/build explicitly uses `--flavor production`.
- Development debug signing uses `android/key.properties`.
- Production release signing is not yet enabled due to missing `release-key.properties`.

## 14. Development vs Production Comparison

| Setting | Development | Production |
|---|---|---|
| Firebase JSON | `app/src/development/google-services.json` | `app/src/production/google-services.json` |
| API | Loopback `127.0.0.1:8000/api` | `https://api.buildarchsolutions.com/api/` |
| Reverb | `127.0.0.1:8080`, HTTP/WS | `ws.buildarchsolutions.com:443`, HTTPS/WSS |
| OAuth client | Laravel `.env` supplied Web client | Required process environment variable |
| Flutter launch | Local launcher, missing explicit flavor | Explicit `production` flavor |
| Signing | `key.properties` + Development v2 keystore | Missing release properties; keystore exists |
| Gradle build | Debug | Release App Bundle |

## 15. AWS Production Backend Summary

Repository/document evidence:

- AWS deployment documentation records Ubuntu, Nginx, PHP-FPM 8.3, Laravel 12, MySQL, and a historical HTTP/IP Nginx setup.
- A historical public ping through localhost with the correct Host header returned HTTP 200.
- A protected endpoint was historically observed to return HTTP 401.
- The production migration document recorded `api.buildarchsolutions.com/api/public/ping` as HTTP 200.
- The migration document recorded DNS for `ws.buildarchsolutions.com` and a successful TLS/Reverb report.

This audit did **not** connect to AWS, and no live server state is claimed. Current server health, certificates, Nginx routing, Supervisor/systemd, queues, scheduler, database migration state, DNS ownership, and Reverb process state require live verification.

## 16. Git and Security Audit

- Git branch: `develop`.
- HEAD and origin: `d0e4193`, commit `Configure Development Google Sign-In`.
- Modified: `buid_arch/README.md`, `buid_arch/android/app/build.gradle.kts`, `buid_arch/build_production.ps1`.
- Untracked: legacy/duplicate Firebase JSON copy and Development/Production flavor directories.
- Tracked Firebase JSON: `buid_arch/android/app/google-services.json`.
- Firebase flavor JSON files are present but not tracked at the time of audit.
- `.env.example` is tracked; the actual `buid_arch_api/.env` exists and is not tracked.
- No `.jks`, keystore, `key.properties`, or `release-key.properties` were found in `git ls-files`.
- Git contains no tracked Production OAuth secret or private signing property file.

This is a favorable repository separation baseline, but local untracked signing/Firebase/configuration files must remain excluded and should be verified against `.gitignore` before sharing commits.

## 17. Issues and Risks

| Severity | Issue | Evidence |
|---|---|---|
| Critical | `release-key.properties` missing | `android/release-key.properties` absent |
| Critical | Production OAuth Android registration is unverified | Production JSON has no OAuth client entries |
| High | `developmentRelease` can inherit Production signing | Release build type always assigns Production signing config |
| High | Development launcher does not pass `--flavor development` | `run_on_phone.ps1` `flutter run` command |
| High | Live Google/FCM/Reverb flows not verified | No live phone or external production test performed |
| Medium | Analyzer has 1 warning and 3 deprecation/quality findings | Executed `flutter analyze` |
| Medium | One separate legacy Firebase copy is untracked | `android/app/google-services-production.json` |
| Medium | Production phone delivery/provider remains external | OTP implementation and prior audit findings |
| Medium | iOS permission and platform configuration require separate verification | No iOS runtime audit/build performed |
| Medium | Laravel full suite and database-mutating tests were not run | Read-only audit constraints |
| Low | Git working tree is dirty | Three modified, one/two untracked groups |

## 18. Pending Tasks

1. Create `android/release-key.properties` without committing it.
2. Confirm the Production keystore, alias, and signing fingerprints.
3. Register the Production OAuth web/Android clients and SHA-1/SHA-256.
4. Fix flavor-specific signing so only Production release variants use Production signing.
5. Add `--flavor development` to the Development launcher.
6. Verify live Development launch and Google Sign-In.
7. Verify live FCM registration and notification delivery.
8. Verify live Reverb private-channel authentication.
9. Clear or document Flutter analyzer findings.
10. Live-verify AWS HTTPS, DNS, Nginx, queues, scheduler, database, and Reverb process.
11. Decide on and configure the Production OTP/WhatsApp/SMS delivery provider.
12. Run a complete Laravel test suite in an isolated test database when the database policy permits.

## 19. Recommended Next Steps

1. Correct Gradle flavor/signing isolation first.
2. Update the Development launcher to select Development explicitly.
3. Prepare and protect Production signing properties and the production keystore.
4. Configure Production Google OAuth using the final signing fingerprints.
5. Set the required Production build environment variables and Reverb key.
6. Run static Flutter and Laravel tests again after environment isolation fixes.
7. Perform live Development phone testing.
8. Perform live Production API/DNS/TLS/Reverb verification.
9. Execute the Production AAB build only after all blockers are verified.

## 20. Final Readiness Assessment

| Environment | Verdict | Rationale |
|---|---|---|
| Development | Mostly Complete | Strong code/test/signing evidence, but one launch-flavor issue and live device checks remain |
| Production | Not Ready | Firebase file exists, but signing properties, OAuth finalization, live verification, and signing isolation remain |

### Validation commands executed

- `flutter --version`
- `flutter analyze`
- `flutter test` - 72 tests passed
- `php -v`
- `php artisan --version`
- `php artisan about --only=environment`
- `php artisan route:list` - 129 routes registered
- `php artisan migrate:status --no-interaction` - all 38 migrations ran
- Git status, tracked-sensitive-file checks, and local keystore verification

No Production build, database migration/reset, AWS change, DNS change, Git history change, source edit, or credential-modifying operation was performed.
