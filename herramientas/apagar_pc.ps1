# Muestra una cuenta regresiva y despues apaga la PC.
# Cancelar: clic en el boton o cerrar la ventana. Las teclas Esc, Enter y Espacio no
# cancelan, para que no la corte algo que se este escribiendo o jugando en ese momento.
#   -Segundos N   duracion de la cuenta (120 si no se indica)
#   -Simular      hace todo menos apagar
# Codigos de salida: 0 = llego al final, 1 = cancelado o error, otro = fallo shutdown.
[CmdletBinding()]
param(
    [ValidateRange(5, 3600)][int]$Segundos = 120,
    [switch]$Simular
)
$ErrorActionPreference = 'Stop'

try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()

    # Solo pasa a $true si la cuenta llega a cero: ante cualquier duda, no se apaga.
    $script:completo = $false
    $script:motivo = 'se cerro la ventana'

    $ventana = New-Object System.Windows.Forms.Form
    $ventana.Text = 'Apagado de la PC'
    if ($Simular) { $ventana.Text += ' (SIMULACIÓN)' }
    $ventana.ClientSize = New-Object System.Drawing.Size(460, 210)
    $ventana.StartPosition = 'CenterScreen'
    $ventana.FormBorderStyle = 'FixedDialog'
    $ventana.MaximizeBox = $false
    $ventana.MinimizeBox = $false
    $ventana.TopMost = $true

    $texto = New-Object System.Windows.Forms.Label
    $texto.SetBounds(20, 20, 420, 100)
    $texto.TextAlign = 'MiddleCenter'
    $texto.Font = New-Object System.Drawing.Font('Segoe UI', 14)

    $boton = New-Object System.Windows.Forms.Button
    $boton.Text = 'Cancelar apagado'
    $boton.SetBounds(110, 135, 240, 50)
    $boton.Font = New-Object System.Drawing.Font('Segoe UI', 12)
    $boton.TabStop = $false
    $boton.Add_Click({ $script:motivo = 'clic en el boton'; $ventana.Close() })

    $ventana.Controls.AddRange(@($texto, $boton))
    $ventana.ActiveControl = $null

    $fin = (Get-Date).AddSeconds($Segundos)
    $actualizar = {
        $quedan = [math]::Max(0, [math]::Ceiling(($fin - (Get-Date)).TotalSeconds))
        $texto.Text = "Los hilos terminaron.`nLa PC se apaga en {0}:{1:00}" -f [math]::Floor($quedan / 60), ($quedan % 60)
        if ($quedan -le 0) {
            $script:completo = $true
            $reloj.Stop()
            $ventana.Close()
        }
    }
    $reloj = New-Object System.Windows.Forms.Timer
    $reloj.Interval = 250
    $reloj.Add_Tick($actualizar)
    $ventana.Add_Shown({ $reloj.Start() })
    & $actualizar

    [void]$ventana.ShowDialog()
    $reloj.Dispose()
    $ventana.Dispose()
}
catch {
    Write-Output "ERROR, no se apaga: $_"
    exit 1
}

if (-not $script:completo) {
    Write-Output "CANCELADO ($script:motivo): la PC no se apaga."
    exit 1
}
if ($Simular) {
    Write-Output 'SIMULACION: aca se ejecutaria shutdown /s /t 0'
    exit 0
}
# Sin /f y con /t 0: Windows no fuerza el cierre de programas con trabajo sin guardar.
& "$env:SystemRoot\System32\shutdown.exe" /s /t 0
exit $LASTEXITCODE
