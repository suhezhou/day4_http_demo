Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$exePath = Join-Path $scriptDir "build\Debug\apphttp_demo.exe"

function Show-Message([string]$text, [string]$title = "http_demo") {
    [System.Windows.Forms.MessageBox]::Show($text, $title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
}

if (-not (Test-Path $exePath)) {
    Show-Message "未找到程序：`n$exePath`n请先完成构建。" "启动失败"
    exit 1
}

$currentKey = [Environment]::GetEnvironmentVariable("AMAP_API_KEY", "User")
if ([string]::IsNullOrWhiteSpace($currentKey)) {
    $currentKey = [Environment]::GetEnvironmentVariable("AMAP_API_KEY", "Process")
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "输入高德 API Key"
$form.StartPosition = "CenterScreen"
$form.Size = New-Object System.Drawing.Size(460, 190)
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.MinimizeBox = $false

$label = New-Object System.Windows.Forms.Label
$label.Location = New-Object System.Drawing.Point(18, 18)
$label.Size = New-Object System.Drawing.Size(400, 24)
$label.Text = "请输入 AMAP_API_KEY，脚本会保存到当前用户环境变量："
$form.Controls.Add($label)

$textbox = New-Object System.Windows.Forms.TextBox
$textbox.Location = New-Object System.Drawing.Point(20, 52)
$textbox.Size = New-Object System.Drawing.Size(400, 28)
$textbox.Text = $currentKey
$form.Controls.Add($textbox)

$hint = New-Object System.Windows.Forms.Label
$hint.Location = New-Object System.Drawing.Point(20, 86)
$hint.Size = New-Object System.Drawing.Size(400, 28)
$hint.Text = "保存后会自动启动 apphttp_demo.exe"
$form.Controls.Add($hint)

$okButton = New-Object System.Windows.Forms.Button
$okButton.Location = New-Object System.Drawing.Point(248, 116)
$okButton.Size = New-Object System.Drawing.Size(80, 28)
$okButton.Text = "保存并启动"
$okButton.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($okButton)

$cancelButton = New-Object System.Windows.Forms.Button
$cancelButton.Location = New-Object System.Drawing.Point(340, 116)
$cancelButton.Size = New-Object System.Drawing.Size(80, 28)
$cancelButton.Text = "取消"
$cancelButton.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($cancelButton)

$form.AcceptButton = $okButton
$form.CancelButton = $cancelButton

$result = $form.ShowDialog()
if ($result -ne [System.Windows.Forms.DialogResult]::OK) {
    exit 0
}

$apiKey = $textbox.Text.Trim()
if ([string]::IsNullOrWhiteSpace($apiKey)) {
    Show-Message "API Key 不能为空。" "输入错误"
    exit 1
}

[Environment]::SetEnvironmentVariable("AMAP_API_KEY", $apiKey, "User")
$env:AMAP_API_KEY = $apiKey

Start-Process -FilePath $exePath -WorkingDirectory (Split-Path $exePath -Parent)
