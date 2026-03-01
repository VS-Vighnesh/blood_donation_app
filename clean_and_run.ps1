# Run this in PowerShell (normal, not Admin needed this time)
# Copy-paste the block below all at once

Get-Process -Name "java" -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Remove-Item "$env:USERPROFILE\.gradle\caches" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$env:USERPROFILE\.gradle\wrapper\dists" -Recurse -Force -ErrorAction SilentlyContinue
Set-Location "C:\Users\Vighnesh\Documents\blood_donation_app"
Remove-Item "android\.gradle" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "android\app\build" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "android\build" -Recurse -Force -ErrorAction SilentlyContinue
flutter clean
flutter pub get
Write-Host "Ready - now run: flutter run" -ForegroundColor Green