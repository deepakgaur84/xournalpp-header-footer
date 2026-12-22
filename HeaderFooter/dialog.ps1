param([Parameter(Mandatory = $true)][string]$SettingsFile)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$utf8 = New-Object System.Text.UTF8Encoding($false)
$s = @{
    headerLeft = ''; headerCentre = ''; headerRight = ''
    footerLeft = ''; footerCentre = '{page}'; footerRight = ''
    font = 'Arial'; size = '10'; color = '0'; bold = '0'; italic = '0'
    marginSide = '15'; marginEdge = '10'; skipFirst = '0'
}
if (Test-Path -LiteralPath $SettingsFile) {
    foreach ($line in [System.IO.File]::ReadAllLines($SettingsFile, $utf8)) {
        if ($line -match '^(\w+)=(.*)$') { $s[$Matches[1]] = $Matches[2] }
    }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Header and Footer'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$form.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
$form.AutoScaleMode = 'Dpi'
$form.ClientSize = New-Object System.Drawing.Size(900, 500)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.TopMost = $true

function Add-Control($type, $x, $y, $w, $h, $text) {
    $c = New-Object "System.Windows.Forms.$type"
    $c.SetBounds($x, $y, $w, $h)
    if ($null -ne $text) { $c.Text = $text }
    $form.Controls.Add($c)
    return $c
}

# Six text fields: header and footer, each left / centre / right
$null = Add-Control Label 90 12 140 20 'Left'
$null = Add-Control Label 240 12 140 20 'Centre'
$null = Add-Control Label 390 12 140 20 'Right'
$null = Add-Control Label 15 39 70 20 'Header'
$null = Add-Control Label 15 74 70 20 'Footer'
$boxes = @{}
$x = 90
foreach ($col in 'Left', 'Centre', 'Right') {
    $boxes["header$col"] = Add-Control TextBox $x 36 140 25 $s["header$col"]
    $boxes["footer$col"] = Add-Control TextBox $x 71 140 25 $s["footer$col"]
    $x += 150
}

# Insert buttons put a placeholder into the field last clicked
$script:active = $boxes['footerCentre']
foreach ($box in $boxes.Values) {
    $box.Add_Enter({ param($sender) $script:active = $sender })
}
$null = Add-Control Label 15 112 400 20 'Click a field above, then insert:'
$items = @(
    @('Page number', '{page}'), @('Total pages', '{pages}'), @('Date', '{date}'),
    @('Long date', '{longdate}'), @('Time', '{time}'), @('File name', '{filename}'))
$x = 15
foreach ($item in $items) {
    $b = Add-Control Button $x 134 85 28 $item[0]
    $b.Tag = $item[1]
    $b.Add_Click({
        param($sender)
        $script:active.SelectedText = [string]$sender.Tag
        $script:active.Focus()
    })
    $x += 88
}

$null = Add-Control Label 15 190 70 20 'Font'
$font = Add-Control ComboBox 90 187 290 25 $null
$font.DropDownStyle = 'DropDownList'
foreach ($family in (New-Object System.Drawing.Text.InstalledFontCollection).Families) {
    $null = $font.Items.Add($family.Name)
}
$font.SelectedItem = $s.font
if ($font.SelectedIndex -lt 0) { $font.SelectedItem = 'Arial' }

$null = Add-Control Label 395 190 35 20 'Size'
$size = Add-Control NumericUpDown 435 187 60 25 $null
$size.Minimum = 6
$size.Maximum = 48
$size.Value = [Math]::Min(48, [Math]::Max(6, [int]$s.size))

$bold = Add-Control CheckBox 90 222 70 24 'Bold'
$bold.Checked = $s.bold -eq '1'
$italic = Add-Control CheckBox 165 222 70 24 'Italic'
$italic.Checked = $s.italic -eq '1'
$colour = Add-Control Button 250 220 130 28 'Text colour...'
$swatch = Add-Control Panel 390 222 24 24 $null
$swatch.BorderStyle = 'FixedSingle'
$swatch.BackColor = [System.Drawing.Color]::FromArgb(255, [System.Drawing.Color]::FromArgb([int]$s.color))

$null = Add-Control Label 15 268 180 20 'Side margin (mm)'
$side = Add-Control NumericUpDown 200 265 60 25 $null
$side.Maximum = 50
$side.Value = [int]$s.marginSide
$null = Add-Control Label 15 302 180 20 'Top and bottom margin (mm)'
$edge = Add-Control NumericUpDown 200 299 60 25 $null
$edge.Maximum = 50
$edge.Value = [int]$s.marginEdge
$skip = Add-Control CheckBox 15 340 300 24 'Leave the first page blank (cover page)'
$skip.Checked = $s.skipFirst -eq '1'

# Live preview of an A4 page
$null = Add-Control Label 565 12 200 20 'Preview (A4)'
$preview = Add-Control Panel 565 36 315 445 $null
$preview.BackColor = [System.Drawing.Color]::White
$preview.BorderStyle = 'FixedSingle'
$preview.Add_Paint({
    param($sender, $e)
    $g = $e.Graphics
    $g.TextRenderingHint = 'AntiAlias'
    $w = $sender.ClientSize.Width
    $h = $sender.ClientSize.Height
    $mm = $w / 210.0
    $style = [System.Drawing.FontStyle]::Regular
    if ($bold.Checked) { $style = $style -bor [System.Drawing.FontStyle]::Bold }
    if ($italic.Checked) { $style = $style -bor [System.Drawing.FontStyle]::Italic }
    $pixels = [single]([double]$size.Value * (25.4 / 72) * $mm)
    try { $f = New-Object System.Drawing.Font([string]$font.SelectedItem, $pixels, $style, [System.Drawing.GraphicsUnit]::Pixel) }
    catch { return }
    $brush = New-Object System.Drawing.SolidBrush($swatch.BackColor)
    $now = Get-Date
    foreach ($key in $boxes.Keys) {
        $text = $boxes[$key].Text
        $text = $text.Replace('{page}', '1').Replace('{pages}', '5')
        $text = $text.Replace('{date}', $now.ToString('dd/MM/yyyy', [System.Globalization.CultureInfo]::InvariantCulture))
        $text = $text.Replace('{longdate}', $now.ToString('d MMMM yyyy'))
        $text = $text.Replace('{time}', $now.ToString('HH:mm')).Replace('{filename}', 'My notes')
        $m = $g.MeasureString($text, $f)
        $px = [double]$side.Value * $mm
        if ($key -like '*Centre') { $px = ($w - $m.Width) / 2 }
        elseif ($key -like '*Right') { $px = $w - $px - $m.Width }
        $py = [double]$edge.Value * $mm
        if ($key -like 'footer*') { $py = $h - $py - $m.Height }
        $g.DrawString($text, $f, $brush, [single]$px, [single]$py)
    }
    $f.Dispose()
    $brush.Dispose()
})

$redraw = { $preview.Invalidate() }
foreach ($box in $boxes.Values) { $box.Add_TextChanged($redraw) }
$font.Add_SelectedIndexChanged($redraw)
$bold.Add_CheckedChanged($redraw)
$italic.Add_CheckedChanged($redraw)
foreach ($n in $size, $side, $edge) { $n.Add_ValueChanged($redraw) }
$colour.Add_Click({
    $picker = New-Object System.Windows.Forms.ColorDialog
    $picker.Color = $swatch.BackColor
    $picker.FullOpen = $true
    if ($picker.ShowDialog($form) -eq 'OK') {
        $swatch.BackColor = $picker.Color
        $preview.Invalidate()
    }
})

$apply = Add-Control Button 15 445 160 34 'Apply to notebook'
$remove = Add-Control Button 185 445 130 34 'Remove all'
$cancel = Add-Control Button 325 445 90 34 'Cancel'
$apply.Add_Click({ $form.Tag = 'apply'; $form.Close() })
$remove.Add_Click({ $form.Tag = 'remove'; $form.Close() })
$cancel.Add_Click({ $form.Close() })
$form.AcceptButton = $apply
$form.CancelButton = $cancel

$form.Add_Shown({ $form.Activate() })
$null = $form.ShowDialog()

# Cancel or closing the window saves nothing
if ($form.Tag) {
    $out = @("action=$($form.Tag)")
    foreach ($key in $boxes.Keys) { $out += "$key=$($boxes[$key].Text)" }
    $out += "font=$($font.SelectedItem)"
    $out += "size=$([int]$size.Value)"
    $out += "color=$($swatch.BackColor.ToArgb() -band 0xFFFFFF)"
    $out += "bold=$([int]$bold.Checked)"
    $out += "italic=$([int]$italic.Checked)"
    $out += "marginSide=$([int]$side.Value)"
    $out += "marginEdge=$([int]$edge.Value)"
    $out += "skipFirst=$([int]$skip.Checked)"
    [System.IO.File]::WriteAllLines($SettingsFile, [string[]]$out, $utf8)
}
