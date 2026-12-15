param([string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
function Col([string]$h) { [Drawing.Color]::FromArgb([Convert]::ToInt32($h, 16)) }
function RR($x, $y, $w, $h, $r) {
  $p = New-Object Drawing.Drawing2D.GraphicsPath; $d = 2 * $r
  $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90); $p.CloseFigure(); , $p
}
function Grad($x, $y, $w, $h, $a, $b, $ang) { New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.RectangleF $x, $y, $w, $h), (Col $a), (Col $b), [single]$ang) }
function Solid($c) { New-Object Drawing.SolidBrush (Col $c) }
function Line($c, $w) { New-Object Drawing.Pen((Col $c), $w) }
function Glow($x, $y, $w, $h, $c) {
  $e = New-Object Drawing.Drawing2D.GraphicsPath; $e.AddEllipse($x, $y, $w, $h)
  $q = New-Object Drawing.Drawing2D.PathGradientBrush $e; $q.CenterColor = (Col $c); $q.SurroundColors = @((Col ('00' + $c.Substring(2)))); $g.FillPath($q, $e)
}
$b = New-Object Drawing.Bitmap 1024, 1024; $g = [Drawing.Graphics]::FromImage($b)
$g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
$card = RR 0 0 1024 1024 200
$g.FillPath((Grad 0 0 1024 1024 'FF2B3FA8' 'FF0E1A3A' 65), $card); $g.SetClip($card)
# out-of-focus world behind the glass
Glow -220 -240 820 760 'E05FB4FF'; Glow 480 -160 800 700 'C0805CFF'; Glow -260 520 860 800 'D02FC48D'; Glow 480 560 840 800 'C02B4BFF'
# hotbar running off both edges, selected slot in the middle
$bar = RR -260 352 1544 320 84
$g.FillPath((Solid '50000000'), (RR -260 374 1544 320 84))
$g.FillPath((Grad -260 352 1544 320 'D8222838' 'E810131B' 90), $bar); $g.DrawPath((Line 'A8FFFFFF' 6), $bar)
foreach ($x in -164, 112, 664, 940) { $p = RR $x 388 248 248 52; $g.FillPath((Solid '1EFFFFFF'), $p); $g.DrawPath((Line '58FFFFFF' 5), $p) }
$p = RR 370 370 284 284 64; $g.FillPath((Grad 370 370 284 284 'FF6483FF' 'FF2B4BFF' 90), $p); $g.DrawPath((Line 'FFE2E9FF' 10), $p)
# four-point spark
$s = [Drawing.PointF[]](@(@(512, 412), @(536, 488), @(612, 512), @(536, 536), @(512, 612), @(488, 536), @(412, 512), @(488, 488)) | ForEach-Object { New-Object Drawing.PointF $_[0], $_[1] }); $g.FillPolygon((Solid 'FFFFFFFF'), $s)
# XP bar
$g.FillPath((Solid 'E010131B'), (RR 112 250 800 52 26)); $g.FillPath((Grad 112 250 520 52 'FF7BF0A2' 'FF35C566' 90), (RR 112 250 520 52 26))
$g.Dispose()
foreach ($s in @(@(512, 'icon.png'), @(128, 'pack.png'))) {
  $o = New-Object Drawing.Bitmap $s[0], $s[0]; $q = [Drawing.Graphics]::FromImage($o); $q.InterpolationMode = 'HighQualityBicubic'; $q.PixelOffsetMode = 'HighQuality'
  $q.DrawImage($b, 0, 0, $s[0], $s[0]); $q.Dispose(); $o.Save((Join-Path $Out $s[1]), [Drawing.Imaging.ImageFormat]::Png); $o.Dispose()
}
$b.Dispose()
