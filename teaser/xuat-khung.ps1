# Xuất teaser-v2 thành từng khung PNG 1080x1920 (30 khung/giây), rồi ghép MP4 bằng ffmpeg.
# Cần: server đang chạy (node tools/serve.mjs ở thư mục thiệp), Google Chrome, và ffmpeg (winget install Gyan.FFmpeg).
# Cách chạy (PowerShell, đứng ở thư mục teaser):  .\xuat-khung.ps1
# Đổi cổng nếu server chạy cổng khác:              .\xuat-khung.ps1 -Port 5179
param(
  [int]$Port = 5179,
  [int]$Fps = 30,
  [double]$Seconds = 26.2,  # đổi nếu chỉnh CONFIG.dur (xem __teaser.master.duration())
  [string]$Out = "khung"
)
$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chrome)) { $chrome = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" }
New-Item -ItemType Directory -Force $Out | Out-Null
$outDir = (Resolve-Path $Out).Path
$n = [int][math]::Floor($Seconds * $Fps) + 1  # +1: lấy cả khung cuối (nút "Mở thiệp")
for ($i = 0; $i -lt $n; $i++) {
  $t = [string]::Format([Globalization.CultureInfo]::InvariantCulture, "{0:0.####}", [math]::Min($i / $Fps, $Seconds))
  $file = Join-Path $outDir ("f{0:D4}.png" -f $i)
  if (Test-Path $file) { continue }  # chạy lại thì bỏ qua khung đã có
  & $chrome --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 `
    --window-size=1080,1920 --virtual-time-budget=5000 "--screenshot=$file" `
    "http://localhost:$Port/teaser/teaser-v2.html?t=$t" 2>$null | Out-Null
  Write-Progress -Activity "Xuất khung" -Status "$($i + 1)/$n" -PercentComplete (100 * ($i + 1) / $n)
}
Write-Host "Xong $n khung trong $outDir"
if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
  # tpad: giữ khung cuối (nút "Mở thiệp") thêm 1.5 giây cho người xem kịp thấy
  ffmpeg -y -framerate $Fps -i (Join-Path $outDir "f%04d.png") -vf "tpad=stop_mode=clone:stop_duration=1.5" -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart teaser-v2.mp4
  Write-Host "Đã ghép teaser-v2.mp4"
} else {
  Write-Host "Chưa có ffmpeg. Cài: winget install Gyan.FFmpeg, rồi chạy:"
  Write-Host "ffmpeg -y -framerate $Fps -i $Out\f%04d.png -vf tpad=stop_mode=clone:stop_duration=1.5 -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart teaser-v2.mp4"
}
