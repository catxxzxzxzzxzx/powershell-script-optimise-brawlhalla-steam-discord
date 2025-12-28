# === CONFIGURATION ===
$BrawlhallaPath = "C:\Program Files (x86)\Steam\steamapps\common\Brawlhalla\Brawlhalla.exe"
$SteamPath      = "C:\Program Files (x86)\Steam\Steam.exe"
$DiscordPath    = "$env:LOCALAPPDATA\Discord\app-*"  # main Discord folder (pick latest version below)

$ServicesToStop = @("BITS","wuauserv","DiagTrack","DoSvc","UsoSvc")
$KillProcesses = @("firefox","msedge","MSI.TerminalServer")  # apps to close for low-latency gaming

# === FUNCTIONS ===

# enable 
function Enable-PlayMode {
    Write-Host "Enabling Play Mode..."

    # Stop non-essential processes
    foreach ($proc in $KillProcesses) {
        Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force
    }

    # Stop background services temporarily
    foreach ($svc in $ServicesToStop) {
        Set-Service -Name $svc -StartupType Manual -ErrorAction SilentlyContinue
        Get-Service -Name $svc -ErrorAction SilentlyContinue | Stop-Service -Force
    }

    # Remove previous PlayMode firewall rules
    Get-NetFirewallRule -DisplayName "PlayMode_Allow*" -ErrorAction SilentlyContinue | Remove-NetFirewallRule

    # Allow Steam
    New-NetFirewallRule -DisplayName "PlayMode_Allow_Steam"      -Direction Outbound -Action Allow -Program $SteamPath
    # Allow Brawlhalla
    New-NetFirewallRule -DisplayName "PlayMode_Allow_Brawlhalla" -Direction Outbound -Action Allow -Program $BrawlhallaPath

    # Allow Discord (latest executable in Discord folder)
    $DiscordExe = Get-ChildItem "$env:LOCALAPPDATA\Discord" -Recurse -Filter "Discord.exe" |
                  Sort-Object LastWriteTime -Descending |
                  Select-Object -First 1
    if ($DiscordExe) {
        New-NetFirewallRule -DisplayName "PlayMode_Allow_Discord" -Direction Outbound -Action Allow -Program $DiscordExe.FullName
    } else {
        Write-Host "Warning: Discord executable not found. Internet may be blocked for Discord."
    }

    Write-Host "Play Mode enabled. Steam, Brawlhalla, and Discord have network access."
}

# Disable Play Mode
function Disable-PlayMode {
    Write-Host "Disabling Play Mode..."

    # Remove PlayMode firewall rules
    Get-NetFirewallRule -DisplayName "PlayMode_Allow_Steam" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    Get-NetFirewallRule -DisplayName "PlayMode_Allow_Brawlhalla" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    Get-NetFirewallRule -DisplayName "PlayMode_Allow_Discord" -ErrorAction SilentlyContinue | Remove-NetFirewallRule

    # Restart previously stopped services
    foreach ($svc in $ServicesToStop) {
        Set-Service -Name $svc -StartupType Manual -ErrorAction SilentlyContinue
        Start-Service -Name $svc -ErrorAction SilentlyContinue
    }

    Write-Host "Play Mode disabled. Windows services restored."
}

# === INTERACTIVE MODE ===
$choice = Read-Host "Enter mode (Play/Update)"
if ($choice -eq "Play") {
    Enable-PlayMode
} elseif ($choice -eq "Update") {
    Disable-PlayMode
} else {
    Write-Host "Invalid choice. Enter Play or Update."
}