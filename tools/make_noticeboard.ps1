# Draws the village bounty noticeboard into res://sprites/props/noticeboard.png.
# Fallback art in the same palette as the painted houses; rerun with
#   powershell -File tools/make_noticeboard.ps1

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "sprites\props\noticeboard.png"

$w = 512
$h = 512
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.InterpolationMode = 'HighQualityBicubic'
$g.Clear([System.Drawing.Color]::Transparent)

function New-Brush($c1, $c2, $x1, $y1, $x2, $y2) {
    $b = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF $x1, $y1),
        (New-Object System.Drawing.PointF $x2, $y2),
        $c1, $c2)
    return $b
}

function New-Path($pts) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $arr = New-Object 'System.Drawing.PointF[]' $pts.Count
    for ($i = 0; $i -lt $pts.Count; $i++) { $arr[$i] = New-Object System.Drawing.PointF $pts[$i][0], $pts[$i][1] }
    $p.AddPolygon($arr)
    return $p
}

$woodDark = [System.Drawing.Color]::FromArgb(255, 92, 62, 40)
$woodMid = [System.Drawing.Color]::FromArgb(255, 139, 96, 58)
$woodLight = [System.Drawing.Color]::FromArgb(255, 186, 138, 87)
$parchment = [System.Drawing.Color]::FromArgb(255, 245, 232, 203)
$seal = [System.Drawing.Color]::FromArgb(255, 168, 44, 40)
$roofA = [System.Drawing.Color]::FromArgb(255, 178, 66, 46)
$roofB = [System.Drawing.Color]::FromArgb(255, 126, 40, 30)

# Posts.
foreach ($px in @(146, 334)) {
    $post = New-Brush $woodMid $woodDark ($px) 300 ($px + 34) 470
    $g.FillRectangle($post, $px, 296, 34, 176)
    $post.Dispose()
    $edge = New-Object System.Drawing.Pen $woodDark, 4
    $g.DrawRectangle($edge, $px, 296, 34, 176)
    $edge.Dispose()
    $cap = New-Object System.Drawing.SolidBrush $woodDark
    $g.FillEllipse($cap, $px - 3, 288, 40, 20)
    $cap.Dispose()
}

# Board face with a little three-quarter top.
$face = New-Path @(@(84, 168), @(428, 168), @(428, 300), @(84, 300))
$faceBrush = New-Brush $woodLight $woodMid 84 168 84 300
$g.FillPath($faceBrush, $face)
$faceBrush.Dispose()
$face.Dispose()

$top = New-Path @(@(84, 168), @(428, 168), @(452, 140), @(108, 140))
$topBrush = New-Brush ([System.Drawing.Color]::FromArgb(255, 214, 172, 120)) ([System.Drawing.Color]::FromArgb(255, 170, 122, 74)) 108 140 452 140
$g.FillPath($topBrush, $top)
$topBrush.Dispose()
$top.Dispose()

# Plank seams on the face.
$seam = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(120, 92, 62, 40)), 3
foreach ($sy in @(202, 236, 270)) { $g.DrawLine($seam, 86, $sy, 426, $sy) }
$seam.Dispose()

# Faint vertical grain so the planks are not flat colour.
$grain = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(45, 92, 62, 40)), 1
foreach ($gx in @(104, 128, 168, 196, 232, 268, 300, 336, 372, 400)) {
    $g.DrawLine($grain, $gx, 172, $gx + 3, 296)
}
$grain.Dispose()

# Soft highlight along the upper face.
$glow = New-Brush ([System.Drawing.Color]::FromArgb(70, 255, 232, 190)) ([System.Drawing.Color]::FromArgb(0, 255, 232, 190)) 84 168 84 214
$g.FillRectangle($glow, 88, 172, 336, 42)
$glow.Dispose()

# Frame.
$frame = New-Object System.Drawing.Pen $woodDark, 7
$g.DrawRectangle($frame, 84, 168, 344, 132)
$frame.Dispose()

# Shingled roof over the board.
$roof = New-Path @(@(70, 140), @(150, 96), @(390, 96), @(466, 140))
$roofBrush = New-Brush $roofA $roofB 70 96 70 140
$g.FillPath($roofBrush, $roof)
$roofBrush.Dispose()
$roof.Dispose()
$roofLine = New-Object System.Drawing.Pen $roofB, 5
for ($i = 0; $i -lt 4; $i++) {
    $y = 104 + $i * 10
    $g.DrawLine($roofLine, 140 - $i * 6, $y, 396 + $i * 6, $y)
}
$roofLine.Dispose()
$ridge = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 96, 30, 24)), 8
$g.DrawLine($ridge, 70, 140, 466, 140)
$ridge.Dispose()

# Parchment notices.
$notes = @(
    @{ X = 104; Y = 182; W = 96; H = 80; A = -4 },
    @{ X = 214; Y = 176; W = 92; H = 92; A = 3 },
    @{ X = 324; Y = 186; W = 88; H = 74; A = -2 }
)
$paper = New-Object System.Drawing.SolidBrush $parchment
$paperPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(140, 150, 118, 80)), 2
$ink = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(120, 120, 96, 70)), 3
foreach ($n in $notes) {
    $state = $g.Save()
    $g.TranslateTransform($n.X + $n.W / 2, $n.Y + $n.H / 2)
    $g.RotateTransform($n.A)
    $rect = New-Object System.Drawing.RectangleF (-$n.W / 2), (-$n.H / 2), $n.W, $n.H
    $g.FillRectangle($paper, $rect)
    $g.DrawRectangle($paperPen, $rect.X, $rect.Y, $n.W, $n.H)
    for ($l = 0; $l -lt 4; $l++) {
        $ly = $rect.Y + 16 + $l * 14
        $g.DrawLine($ink, $rect.X + 12, $ly, $rect.X + $n.W - 14, $ly)
    }
    $g.FillEllipse((New-Object System.Drawing.SolidBrush $seal), -9, $n.H / 2 - 26, 18, 18)
    $g.Restore($state)
}
$paper.Dispose()
$paperPen.Dispose()
$ink.Dispose()

$g.Dispose()
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output $out
