# Cuts dialogue bust portraits out of the painted character sheets so every
# portrait is exactly the same character the player meets in the village.
# Rerun with: powershell -File tools/make_portraits.ps1

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $root "sprites\ui\portraits"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$jobs = @(
    @{ Name = "mira";  Path = "library\characters\painted-characters\hero_f\hero_f_sheet.png";                   X = 30; Y = 5;  W = 130; H = 130 },
    @{ Name = "tomo";  Path = "library\characters\painted-characters\hero_m\hero_m_sheet.png";                   X = 32; Y = 8;  W = 128; H = 128 },
    @{ Name = "smith"; Path = "library\characters\painted-characters\hero_m_sword\hero_m_sword_sheet.png";       X = 30; Y = 8;  W = 130; H = 130 },
    @{ Name = "elder"; Path = "library\characters\painted-characters\old_man\old_man_sheet.png";                 X = 26; Y = 10; W = 140; H = 140 },
    @{ Name = "board"; Path = "sprites\props\noticeboard.png";                                                   X = 134; Y = 104; W = 244; H = 244 }
)

foreach ($job in $jobs) {
    $path = Join-Path $root $job.Path
    $src = [System.Drawing.Image]::FromFile($path)
    $bmp = New-Object System.Drawing.Bitmap 192, 192, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CompositingMode = 'SourceOver'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode = 'HighQuality'
    $g.Clear([System.Drawing.Color]::Transparent)
    $srcRect = New-Object System.Drawing.Rectangle $job.X, $job.Y, $job.W, $job.H
    $dstRect = New-Object System.Drawing.Rectangle 0, 0, 192, 192
    $g.DrawImage($src, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    $src.Dispose()
    $file = Join-Path $outDir ($job.Name + ".png")
    $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Output $file
}
