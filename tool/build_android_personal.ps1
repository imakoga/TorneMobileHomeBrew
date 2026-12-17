param([switch]$VerifyOnly)

$ErrorActionPreference = 'Stop'

$keystorePath = Join-Path $env:USERPROFILE '.torne-mobile-hb-signing\release.jks'
$alias = 'torne-mobile-hb'
$apkPath = 'build\app\outputs\flutter-apk\app-standard-release.apk'
$versionLines = @(Select-String -LiteralPath 'pubspec.yaml' -Pattern '^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$')
if ($versionLines.Count -ne 1) {
    throw 'Could not determine the version and build number from pubspec.yaml.'
}
$versionName = $versionLines[0].Matches[0].Groups[1].Value
$buildNumber = $versionLines[0].Matches[0].Groups[2].Value
$versionParts = $versionName.Split('.')
$major = [int]$versionParts[0]
$minor = [int]$versionParts[1]
$patch = [int]$versionParts[2]
if ($major -gt 20 -or $minor -gt 99 -or $patch -gt 99 -or [int]$buildNumber -lt 1 -or [int]$buildNumber -gt 9999) {
    throw 'Android version exceeds the supported version code ranges.'
}
$androidVersionCode = $major * 100000000 + $minor * 1000000 + $patch * 10000 + [int]$buildNumber
$downloadPath = Join-Path $env:USERPROFILE "Downloads\TorneMobileHomeBrew-$versionName-build$buildNumber.apk"
$sdkPath = if ($env:ANDROID_SDK_ROOT) {
    $env:ANDROID_SDK_ROOT
} elseif ($env:ANDROID_HOME) {
    $env:ANDROID_HOME
} else {
    Join-Path $env:LOCALAPPDATA 'Android\Sdk'
}

if (-not (Test-Path -LiteralPath $keystorePath -PathType Leaf)) {
    throw "Signing key not found: $keystorePath"
}
if (Test-Path -LiteralPath $downloadPath) {
    throw "Refusing to overwrite existing artifact: $downloadPath"
}

$secureDirectory = Join-Path $env:LOCALAPPDATA ('TorneMobileHomeBrew\signing-' + [guid]::NewGuid().ToString('N'))
$propertiesPath = Join-Path $secureDirectory 'key.properties'
$storeSecure = $null
$keySecure = $null
$storePassword = $null
$keyPassword = $null
$storeBstr = [IntPtr]::Zero
$keyBstr = [IntPtr]::Zero
$previousKeyProperties = $env:TMHB_KEY_PROPERTIES
$previousJavaHome = $env:JAVA_HOME
$previousStorePassword = $env:TORNE_PERSONAL_STORE_PASSWORD

try {
    if (-not $env:JAVA_HOME -or -not (Test-Path -LiteralPath (Join-Path $env:JAVA_HOME 'bin\java.exe'))) {
        $env:JAVA_HOME = Join-Path $env:ProgramFiles 'Android\Android Studio\jbr'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $env:JAVA_HOME 'bin\java.exe'))) {
        throw 'Java not found. Set JAVA_HOME to a JDK before running this script.'
    }
    $keytool = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
    if (-not (Test-Path -LiteralPath $keytool)) {
        throw 'keytool was not found in JAVA_HOME.'
    }
    $storeSecure = Read-Host 'Keystore password' -AsSecureString
    $storeBstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($storeSecure)
    $storePassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($storeBstr)
    $env:TORNE_PERSONAL_STORE_PASSWORD = $storePassword
    $certificate = & $keytool -exportcert -rfc -keystore $keystorePath -alias $alias -storepass:env TORNE_PERSONAL_STORE_PASSWORD
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not read the signing certificate from the keystore.'
    }
    $pem = $certificate -join "`n"
    if ($pem -notmatch '(?s)-----BEGIN CERTIFICATE-----\s*(.*?)\s*-----END CERTIFICATE-----') {
        throw 'Unexpected signing certificate format.'
    }
    $certificateBytes = [Convert]::FromBase64String(($Matches[1] -replace '\s', ''))
    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        $expectedFingerprint = ([BitConverter]::ToString($sha256.ComputeHash($certificateBytes))).Replace('-', '').ToLowerInvariant()
    } finally {
        $sha256.Dispose()
    }
    $env:TORNE_PERSONAL_STORE_PASSWORD = $previousStorePassword

    if (-not $VerifyOnly) {
        $keySecure = Read-Host 'Key password (press Enter to use the keystore password)' -AsSecureString
        if ($keySecure.Length -eq 0) {
            $keySecure.Dispose()
            $keySecure = $storeSecure
        }
        $keyBstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($keySecure)
        $keyPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($keyBstr)

        New-Item -ItemType Directory -Path $secureDirectory | Out-Null
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $acl = [Security.AccessControl.DirectorySecurity]::new()
        $acl.SetAccessRuleProtection($true, $false)
        $acl.SetOwner($identity.User)
        $rule = [Security.AccessControl.FileSystemAccessRule]::new(
            $identity.User,
            [Security.AccessControl.FileSystemRights]::FullControl,
            [Security.AccessControl.AccessControlType]::Allow
        )
        $acl.AddAccessRule($rule)
        Set-Acl -LiteralPath $secureDirectory -AclObject $acl

        function Escape-JavaProperty([string]$value) {
            return $value.Replace('\', '\\').Replace(' ', '\ ').Replace(':', '\:').Replace('=', '\=').Replace('#', '\#').Replace('!', '\!')
        }

        $properties = @(
            "storeFile=$(Escape-JavaProperty $keystorePath.Replace('\', '/'))"
            "storePassword=$(Escape-JavaProperty $storePassword)"
            "keyAlias=$(Escape-JavaProperty $alias)"
            "keyPassword=$(Escape-JavaProperty $keyPassword)"
        )
        [IO.File]::WriteAllLines($propertiesPath, $properties, [Text.UTF8Encoding]::new($false))
        $env:TMHB_KEY_PROPERTIES = $propertiesPath

        flutter build apk --release --flavor standard --no-pub
        if ($LASTEXITCODE -ne 0) {
            throw "Flutter APK build failed with exit code $LASTEXITCODE"
        }
    }

    $buildTools = Get-ChildItem -LiteralPath (Join-Path $sdkPath 'build-tools') -Directory |
        Sort-Object Name -Descending
    $apksigner = $null
    foreach ($directory in $buildTools) {
        $candidate = Join-Path $directory.FullName 'apksigner.bat'
        if (Test-Path -LiteralPath $candidate) {
            $apksigner = $candidate
            break
        }
    }
    if (-not $apksigner) {
        throw 'Android SDK build-tools apksigner.bat was not found.'
    }

    $verification = & $apksigner verify --verbose --print-certs $apkPath 2>&1
    if ($LASTEXITCODE -ne 0 -or ($verification -join "`n") -notmatch 'Verifies') {
        throw "APK signature verification failed: $($verification -join "`n")"
    }
    $verificationText = $verification -join "`n"
    if ($verificationText -notmatch 'Number of signers: 1' -or
        $verificationText -notmatch 'Signer #1 certificate SHA-256 digest:\s*([0-9a-fA-F]{64})') {
        throw 'Could not determine the APK signing certificate.'
    }
    if ($Matches[1].ToLowerInvariant() -ne $expectedFingerprint) {
        throw 'APK signing certificate does not match the personal keystore.'
    }

    $aapt = Join-Path (Split-Path -Parent $apksigner) 'aapt.exe'
    $badging = & $aapt dump badging $apkPath
    $expectedPackage = "package: name='com\.markun\.tmhb' versionCode='$androidVersionCode' versionName='$([regex]::Escape($versionName))'"
    if ($LASTEXITCODE -ne 0 -or ($badging -join "`n") -notmatch $expectedPackage) {
        throw "APK package or version does not match $versionName build $buildNumber."
    }

    Copy-Item -LiteralPath $apkPath -Destination $downloadPath
    Write-Output "Signed APK verified and copied to: $downloadPath"
} finally {
    $env:TMHB_KEY_PROPERTIES = $previousKeyProperties
    $env:JAVA_HOME = $previousJavaHome
    $env:TORNE_PERSONAL_STORE_PASSWORD = $previousStorePassword
    if ($storeBstr -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($storeBstr)
    }
    if ($keyBstr -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($keyBstr)
    }
    $storePassword = $null
    $keyPassword = $null
    if ($storeSecure) {
        $storeSecure.Dispose()
    }
    if ($keySecure -and -not [object]::ReferenceEquals($keySecure, $storeSecure)) {
        $keySecure.Dispose()
    }
    if (Test-Path -LiteralPath $secureDirectory) {
        Remove-Item -LiteralPath $secureDirectory -Recurse -Force
    }
}
