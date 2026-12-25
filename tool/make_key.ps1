# Makes the app's signing key and stores it as GitHub Actions secrets.
# Run it yourself, once. The password is asked for here and shown to nobody.
#   pwsh -File tool/make_key.ps1
$ErrorActionPreference = 'Stop'
$repo = 'nuson999/bogin'
$dir = Join-Path $HOME 'bogin-signing-key'
$key = Join-Path $dir 'bogin-release.jks'
if (Test-Path $key) { throw "A key already exists at $key. Nothing was changed." }

$a = Read-Host 'Choose a key password (at least 12 characters)' -AsSecureString
$b = Read-Host 'Type it again' -AsSecureString
$pw = [Net.NetworkCredential]::new('', $a).Password
if ($pw -cne [Net.NetworkCredential]::new('', $b).Password) { throw 'The passwords differ.' }
if ($pw.Length -lt 12) { throw 'The password is too short.' }

New-Item -ItemType Directory -Force $dir | Out-Null
$env:BOGIN_PW = $pw
try {
    & keytool -genkeypair -keystore $key -alias bogin -keyalg RSA -keysize 4096 `
        -validity 10000 -dname 'CN=Bogin' -storetype PKCS12 `
        -storepass:env BOGIN_PW -keypass:env BOGIN_PW
    if ($LASTEXITCODE) { throw 'keytool failed.' }
    [Convert]::ToBase64String([IO.File]::ReadAllBytes($key)) | gh secret set BOGIN_KEYSTORE_BASE64 --repo $repo
    if ($LASTEXITCODE) { throw 'Could not save the key to GitHub.' }
    $pw | gh secret set BOGIN_KEYSTORE_PASSWORD --repo $repo
    if ($LASTEXITCODE) { throw 'Could not save the password to GitHub.' }
}
finally { Remove-Item Env:BOGIN_PW }

Write-Host "`nDone. Back up $key and its password somewhere off this computer."
Write-Host 'Without them, installed copies of the app can never be updated.'
