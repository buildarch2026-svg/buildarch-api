$ErrorActionPreference = 'Stop'

$appPath = $PSScriptRoot
$androidPath = Join-Path $appPath 'android'
$gradlePath = Join-Path $androidPath 'app\build.gradle.kts'
$googleServicesPath = Join-Path $androidPath 'app\src\production\google-services.json'
$releaseSigningPath = Join-Path $androidPath 'release-key.properties'
$expectedApplicationId = 'com.buildarchsolutions.buildarch'
$expectedFirebaseProjectId = 'build-arch-production-17864'

$requiredEnvironment = @(
    'BUILDARCH_PROD_FIREBASE_PROJECT_ID',
    'BUILDARCH_PROD_REVERB_APP_KEY',
    'BUILDARCH_PROD_GOOGLE_WEB_CLIENT_ID'
)
$missingEnvironment = @(
    $requiredEnvironment | Where-Object {
        [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($_))
    }
)
if ($missingEnvironment.Count -gt 0) {
    throw "Set the required production settings before building: $($missingEnvironment -join ', ')."
}

if ($env:BUILDARCH_PROD_FIREBASE_PROJECT_ID -cne $expectedFirebaseProjectId) {
    throw 'BUILDARCH_PROD_FIREBASE_PROJECT_ID must be build-arch-production-17864.'
}

$productionGoogleWebClientId = $env:BUILDARCH_PROD_GOOGLE_WEB_CLIENT_ID
if ($productionGoogleWebClientId -notmatch '^\d+-[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$') {
    throw 'BUILDARCH_PROD_GOOGLE_WEB_CLIENT_ID must be a valid Web OAuth client ID.'
}

if (!(Test-Path $googleServicesPath)) {
    throw 'Production Firebase configuration is missing: android\app\src\production\google-services.json.'
}

$gradle = Get-Content $gradlePath -Raw
$applicationIdMatch = [regex]::Match(
    $gradle,
    'applicationId\s*=\s*"([^"]+)"'
)
if (!$applicationIdMatch.Success) {
    throw 'Could not determine the Android applicationId from app/build.gradle.kts.'
}
$applicationId = $applicationIdMatch.Groups[1].Value
if ($applicationId -ne $expectedApplicationId) {
    throw 'The Android applicationId must be com.buildarchsolutions.buildarch.'
}
$namespaceMatch = [regex]::Match(
    $gradle,
    'namespace\s*=\s*"([^"]+)"'
)
if (!$namespaceMatch.Success -or
    $namespaceMatch.Groups[1].Value -ne $expectedApplicationId) {
    throw 'The Android namespace must match com.buildarchsolutions.buildarch.'
}

try {
    $googleServices = Get-Content $googleServicesPath -Raw | ConvertFrom-Json
} catch {
    throw 'The Production Firebase configuration is not valid JSON.'
}

$firebaseProjectId = [string]$googleServices.project_info.project_id
if ([string]::IsNullOrWhiteSpace($firebaseProjectId) -or
    $firebaseProjectId -cne $expectedFirebaseProjectId -or
    $firebaseProjectId -cne $env:BUILDARCH_PROD_FIREBASE_PROJECT_ID) {
    throw 'The Production Firebase configuration must match BUILDARCH_PROD_FIREBASE_PROJECT_ID.'
}

$firebaseMessagingSenderId = [string]$googleServices.project_info.project_number
$firebaseStorageBucket = [string]$googleServices.project_info.storage_bucket
if ([string]::IsNullOrWhiteSpace($firebaseMessagingSenderId) -or
    [string]::IsNullOrWhiteSpace($firebaseStorageBucket)) {
    throw 'The Production Firebase configuration is missing its sender ID or storage bucket.'
}

$matchingAndroidClients = @($googleServices.client |
    Where-Object {
        $_.client_info.android_client_info.package_name -ceq $applicationId
    })
if ($matchingAndroidClients.Count -eq 0) {
    throw 'google-services.json has no client matching the Android applicationId.'
}
if ($matchingAndroidClients.Count -gt 1) {
    throw 'google-services.json has multiple clients matching the Android applicationId.'
}
$androidClient = $matchingAndroidClients[0]

$apiKeyEntry = $androidClient.api_key |
    Where-Object { ![string]::IsNullOrWhiteSpace($_.current_key) } |
    Select-Object -First 1
$firebaseApiKey = if ($apiKeyEntry) { $apiKeyEntry.current_key } else { '' }
$firebaseAndroidAppId = $androidClient.client_info.mobilesdk_app_id
if ([string]::IsNullOrWhiteSpace([string]$firebaseApiKey) -or
    [string]::IsNullOrWhiteSpace([string]$firebaseAndroidAppId)) {
    throw 'The Production Firebase configuration is missing its API key or Android App ID.'
}

if (!(Test-Path $releaseSigningPath)) {
    throw 'Production signing is not configured. Create android\release-key.properties and its keystore outside source control.'
}

$signingProperties = @{}
foreach ($line in Get-Content $releaseSigningPath) {
    $trimmedLine = $line.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmedLine) -or
        $trimmedLine.StartsWith('#') -or
        $trimmedLine.StartsWith('!')) {
        continue
    }

    $separatorIndex = $trimmedLine.IndexOf('=')
    if ($separatorIndex -lt 0) {
        continue
    }

    $propertyName = $trimmedLine.Substring(0, $separatorIndex).Trim()
    $propertyValue = $trimmedLine.Substring($separatorIndex + 1).Trim()
    if ($propertyName) {
        $signingProperties[$propertyName] = $propertyValue
    }
}

$requiredSigningProperties = @(
    'storeFile',
    'storePassword',
    'keyAlias',
    'keyPassword'
)
$missingSigningProperties = @(
    $requiredSigningProperties | Where-Object {
        !$signingProperties.ContainsKey($_) -or
        [string]::IsNullOrWhiteSpace([string]$signingProperties[$_])
    }
)
if ($missingSigningProperties.Count -gt 0) {
    throw 'Production signing properties are incomplete. Check storeFile, storePassword, keyAlias, and keyPassword in android\release-key.properties.'
}

$configuredStoreFile = [string]$signingProperties['storeFile']
if ([IO.Path]::IsPathRooted($configuredStoreFile)) {
    $productionKeystorePath = [IO.Path]::GetFullPath($configuredStoreFile)
} else {
    $productionKeystorePath = [IO.Path]::GetFullPath(
        (Join-Path $androidPath $configuredStoreFile)
    )
}
if (!(Test-Path $productionKeystorePath -PathType Leaf)) {
    throw 'The Production keystore referenced by android\release-key.properties does not exist.'
}

$productionKeystorePath = [IO.Path]::GetFullPath($productionKeystorePath)
$developmentKeystorePaths = @(
    [IO.Path]::GetFullPath(
        (Join-Path $androidPath 'app\keystores-new\buildarch-development-v2.jks')
    )
    [IO.Path]::GetFullPath(
        (Join-Path $androidPath 'app\keystores-new\buildarch-development.jks')
    )
)
$isDevelopmentKeystore = $false
foreach ($developmentKeystorePath in $developmentKeystorePaths) {
    if ([string]::Equals(
            $productionKeystorePath,
            $developmentKeystorePath,
            [StringComparison]::OrdinalIgnoreCase
        ) -or
        [string]::Equals(
            [IO.Path]::GetFileName($productionKeystorePath),
            [IO.Path]::GetFileName($developmentKeystorePath),
            [StringComparison]::OrdinalIgnoreCase
        )) {
        $isDevelopmentKeystore = $true
        break
    }
}
if ($isDevelopmentKeystore) {
    throw 'Production signing must not use the Development keystore.'
}

$flutter = Get-Command flutter -ErrorAction Stop
$apiBaseUrl = 'https://api.buildarchsolutions.com/api/'
$reverbHost = 'ws.buildarchsolutions.com'

$dartDefines = @(
    "--dart-define=API_BASE_URL=$apiBaseUrl"
    "--dart-define=REVERB_APP_KEY=$env:BUILDARCH_PROD_REVERB_APP_KEY"
    "--dart-define=REVERB_HOST=$reverbHost"
    '--dart-define=REVERB_PORT=443'
    '--dart-define=REVERB_SCHEME=https'
    "--dart-define=GOOGLE_WEB_CLIENT_ID=$productionGoogleWebClientId"
    "--dart-define=FIREBASE_PROJECT_ID=$firebaseProjectId"
    "--dart-define=FIREBASE_API_KEY=$($firebaseApiKey)"
    "--dart-define=FIREBASE_MESSAGING_SENDER_ID=$($firebaseMessagingSenderId)"
    "--dart-define=FIREBASE_ANDROID_APP_ID=$($firebaseAndroidAppId)"
    "--dart-define=FIREBASE_STORAGE_BUCKET=$($firebaseStorageBucket)"
)

Push-Location $appPath
try {
    & $flutter.Source pub get
    if ($LASTEXITCODE -ne 0) {
        throw "flutter pub get failed with exit code $LASTEXITCODE."
    }

    $arguments = @('build', 'appbundle', '--flavor', 'production', '--release') + $dartDefines
    & $flutter.Source @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "The production Android App Bundle build failed with exit code $LASTEXITCODE."
    }

    $bundlePath = Join-Path $appPath 'build\app\outputs\bundle\productionRelease\app-production-release.aab'
    if (!(Test-Path $bundlePath -PathType Leaf)) {
        throw 'Flutter reported success, but the expected Production AAB was not found at build\app\outputs\bundle\productionRelease\app-production-release.aab.'
    }

    Write-Host "Production App Bundle created at $bundlePath."
} finally {
    Pop-Location
}
