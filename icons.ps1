param([string]$Out)
# Draws hearts, food, armor and air bubbles as vector shapes on the 9x9 HUD grid (36x36 output).
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$hud = "$Out\assets\minecraft\textures\gui\sprites\hud"; New-Item -ItemType Directory -Force "$hud\heart" | Out-Null
$K = 32
function Col([string]$h) { [Drawing.Color]::FromArgb([Convert]::ToInt32($h, 16)) }
function Path([double[]]$start, $curves) {
  $p = New-Object Drawing.Drawing2D.GraphicsPath; $x = $start[0]; $y = $start[1]
  foreach ($c in $curves) {
    if ($c.Count -eq 2) { $p.AddLine([single]$x, [single]$y, [single]$c[0], [single]$c[1]) } else { $p.AddBezier([single]$x, [single]$y, [single]$c[0], [single]$c[1], [single]$c[2], [single]$c[3], [single]$c[4], [single]$c[5]) }
    $x = $c[-2]; $y = $c[-1]
  }
  $p.CloseFigure(); , $p
}
function Shrink($path, [double]$s, [double]$cx, [double]$cy) { $q = $path.Clone(); $m = New-Object Drawing.Drawing2D.Matrix; $m.Translate($cx, $cy); $m.Scale($s, $s); $m.Translate(-$cx, -$cy); $q.Transform($m); , $q }
# $side: '' whole, 'L' left half, 'R' right half
function Sprite([string]$name, [string]$side, [scriptblock]$draw) {
  $b = New-Object Drawing.Bitmap (9 * $K), (9 * $K); $script:g = [Drawing.Graphics]::FromImage($b)
  $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'; $g.ScaleTransform($K, $K)
  if ($side -eq 'L') { $g.SetClip((New-Object Drawing.RectangleF 0, 0, 4.5, 9)) } elseif ($side -eq 'R') { $g.SetClip((New-Object Drawing.RectangleF 4.5, 0, 4.5, 9)) }
  & $draw; $g.Dispose()
  $o = New-Object Drawing.Bitmap 36, 36; $q = [Drawing.Graphics]::FromImage($o); $q.InterpolationMode = 'HighQualityBicubic'; $q.PixelOffsetMode = 'HighQuality'; $q.DrawImage($b, 0, 0, 36, 36)
  $q.Dispose(); $b.Dispose(); $o.Save("$hud\$name.png", [Drawing.Imaging.ImageFormat]::Png); $o.Dispose()
}
function Fill($p, $top, $bottom) { $g.FillPath((New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.RectangleF 0, 0, 9, 9), (Col $top), (Col $bottom), [single]90)), $p) }
function Stroke($p, $c, [double]$w) { $n = New-Object Drawing.Pen((Col $c), [single]$w); $n.LineJoin = 'Round'; $g.DrawPath($n, $p) }
$dark = 'E0232834', 'F010131B'; $edge = '90FFFFFF'

$heart = Path @(4.5, 8.5) @(@(3.4, 7.5, 0.4, 5.5, 0.4, 3.0), @(0.4, 1.5, 1.4, 0.5, 2.6, 0.5), @(3.4, 0.5, 4.1, 0.9, 4.5, 1.6), @(4.9, 0.9, 5.6, 0.5, 6.4, 0.5), @(7.6, 0.5, 8.6, 1.5, 8.6, 3.0), @(8.6, 5.5, 5.6, 7.5, 4.5, 8.5))
$inner = Shrink $heart 0.8 4.5 4.2
foreach ($n in 'container', 'container_hardcore', 'vehicle_container') { Sprite "heart/$n" '' { Fill $heart $dark[0] $dark[1]; Stroke $heart $edge 0.4 } }
foreach ($n in 'container_blinking', 'container_hardcore_blinking') { Sprite "heart/$n" '' { Fill $heart $dark[0] $dark[1]; Stroke $heart 'FFFFFFFF' 0.75 } }
$kinds = [ordered]@{ '' = 'FFFF6B7A', 'FFE5203F'; 'poisoned_' = 'FFB5C445', 'FF6F7F14'; 'withered_' = 'FF6A6472', 'FF2C2833'; 'absorbing_' = 'FFFFDF70', 'FFE8A31C'; 'frozen_' = 'FFB8F3FF', 'FF3FB4EA' }
foreach ($kind in $kinds.Keys) { foreach ($hc in '', 'hardcore_') { foreach ($part in 'full', 'half') { foreach ($bl in '', '_blinking') {
  $c = $kinds[$kind]
  Sprite "heart/$kind$hc$part$bl" $(if ($part -eq 'half') { 'L' } else { '' }) {
    Fill $inner $c[0] $c[1]
    if ($hc) { foreach ($x in 2.35, 5.05) { $g.FillEllipse((New-Object Drawing.SolidBrush (Col 'B0101018')), [single]$x, 2.7, 1.6, 1.8) } }
    else { $g.FillEllipse((New-Object Drawing.SolidBrush (Col '90FFFFFF')), 1.95, 1.85, 1.3, 1.0) }
    if ($bl) { Fill $inner '80FFFFFF' '80FFFFFF' }
  }
} } } }
Sprite 'heart/vehicle_full' '' { Fill $inner 'FFFFB066' 'FFE0681C'; $g.FillEllipse((New-Object Drawing.SolidBrush (Col '90FFFFFF')), 1.95, 1.85, 1.3, 1.0) }
Sprite 'heart/vehicle_half' 'R' { Fill $inner 'FFFFB066' 'FFE0681C' }

# Drumstick: faceted meat upper left, square-cut bone to the lower right
$meat = Path @(1.7, 0.4) @(@(4.1, 0.4), @(6.8, 3.1), @(6.8, 5.5), @(5.9, 6.4), @(3.5, 6.4), @(0.4, 3.6), @(0.4, 1.7))
$meatIn = Shrink $meat 0.78 3.6 3.4
$shade = Path @(6.05, 3.2) @(@(6.05, 5.2), @(5.4, 5.75), @(3.5, 5.75), @(1.1, 3.55), @(1.1, 2.6), @(3.7, 4.6), @(5.0, 4.4))
$shine = Path @(1.6, 1.7) @(@(2.2, 1.1), @(3.5, 1.1), @(2.0, 2.6))
function Bone($c, [double]$grow) {
  $s = New-Object Drawing.SolidBrush (Col $c); $st = $g.Save(); $g.TranslateTransform(5.6, 5.6); $g.RotateTransform(45)
  $w = 0.95 + $grow; $g.FillRectangle($s, 0, [single](-$w / 2), [single](2.2 + $grow / 2), [single]$w)
  $k2 = 2.0 + $grow; $g.FillRectangle($s, [single](1.75 - $grow / 2), [single](-$k2 / 2), [single](1.0 + $grow), [single]$k2); $g.Restore($st)
}
foreach ($v in @(@('food_empty', 'FF8E929C'), @('food_empty_hunger', 'FF8FBF4A'))) { $line = $v[1]; Sprite $v[0] '' { Bone $line 0.6; Bone 'FF171B25' -0.1; Fill $meat 'FF232834' 'FF10131B'; Stroke $meat $line 0.4 } }
foreach ($v in @(@('', 'FFF5B26B', 'FFD07A38', 'FFFFF4E0', '70702F10'), @('_hunger', 'FFC2CC55', 'FF8A9A2E', 'FFF1EFB0', '70303C08'))) { foreach ($part in 'full', 'half') {
  $c = $v; Sprite "food_$part$($v[0])" $(if ($part -eq 'half') { 'R' } else { '' }) { Bone $c[3] -0.1; Fill $meatIn $c[1] $c[2]; $g.SetClip($meatIn, 'Intersect'); Fill $shade $c[4] $c[4]; Fill $shine 'A0FFFFFF' 'A0FFFFFF' }
} }
# Chestplate
$plate = Path @(0.6, 1.5) @(@(0.6, 0.9, 1.0, 0.5, 1.6, 0.5), @(2.9, 0.5), @(3.2, 1.9, 5.8, 1.9, 6.1, 0.5), @(7.4, 0.5), @(8.0, 0.5, 8.4, 0.9, 8.4, 1.5), @(8.4, 3.6), @(7.2, 4.0), @(7.2, 7.5), @(7.2, 8.1, 6.8, 8.5, 6.2, 8.5), @(2.8, 8.5), @(2.2, 8.5, 1.8, 8.1, 1.8, 7.5), @(1.8, 4.0), @(0.6, 3.6))
$plateIn = Shrink $plate 0.82 4.5 4.5
foreach ($part in 'empty', 'full', 'half') { $pt = $part; Sprite "armor_$part" '' {
  Fill $plate $dark[0] $dark[1]; Stroke $plate $edge 0.4
  if ($pt -eq 'half') { $g.SetClip((New-Object Drawing.RectangleF 0, 0, 4.5, 9)) }
  if ($pt -ne 'empty') { Fill $plateIn 'FFF2F5FF' 'FF9AA6C8' }
} }

# Air bubbles
Sprite 'air' '' { $e = New-Object Drawing.Drawing2D.GraphicsPath; $e.AddEllipse(0.7, 0.7, 7.6, 7.6); Fill $e 'A06FD0FF' 'C02B6BFF'; Stroke $e 'FFC4ECFF' 0.6; $g.FillEllipse((New-Object Drawing.SolidBrush (Col 'E0FFFFFF')), 2.2, 2.0, 1.9, 1.5) }
Sprite 'air_bursting' '' { $n = New-Object Drawing.Pen((Col 'FFC4ECFF'), [single]0.8); $n.StartCap = 'Round'; $n.EndCap = 'Round'; foreach ($a in 0..7) { $r = $a * [Math]::PI / 4; $g.DrawLine($n, [single](4.5 + 2.6 * [Math]::Cos($r)), [single](4.5 + 2.6 * [Math]::Sin($r)), [single](4.5 + 3.7 * [Math]::Cos($r)), [single](4.5 + 3.7 * [Math]::Sin($r))) } }
Sprite 'air_empty' '' { $e = New-Object Drawing.Drawing2D.GraphicsPath; $e.AddEllipse(2.5, 2.5, 4, 4); Fill $e $dark[0] $dark[1]; Stroke $e $edge 0.4 }
