@echo off
setlocal
title Digital Bell - Setup
echo ==========================================
echo   Digital Bell - Download and PC Setup
echo ==========================================
echo.
echo This script will:
echo  1. Download the public Google Drive file
echo  2. Open the installer/archive for you
echo  3. Disable automatic sleep and hibernation
echo  4. Let you choose the installed EXE for Startup
echo.
echo NOTE: Keep this computer plugged in if you want it awake continuously.
echo.

set "FILEID=1B3VFtEh2rH6xyLOdUsN8wBdUEfaqifib"
set "DOWNLOAD=%USERPROFILE%\Downloads"
if not exist "%DOWNLOAD%" mkdir "%DOWNLOAD%"

echo [1/4] Downloading from Google Drive...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "$ErrorActionPreference='Stop';" ^
 "$id='%FILEID%'; $out=Join-Path $env:USERPROFILE 'Downloads\DigitalBell_download';" ^
 "$s=New-Object Microsoft.PowerShell.Commands.WebRequestSession;" ^
 "$u='https://drive.google.com/uc?export=download&id='+$id;" ^
 "$r=Invoke-WebRequest -Uri $u -WebSession $s -MaximumRedirection 10;" ^
 "if($r.Content -match 'confirm=([0-9A-Za-z_]+)'){$c=$Matches[1]; $u='https://drive.google.com/uc?export=download&confirm='+$c+'&id='+$id; $r=Invoke-WebRequest -Uri $u -WebSession $s -OutFile ($out+'.tmp') -PassThru -MaximumRedirection 10} else {Invoke-WebRequest -Uri $u -WebSession $s -OutFile ($out+'.tmp') -MaximumRedirection 10};" ^
 "$bytes=(Get-Item ($out+'.tmp')).Length; if($bytes -lt 1024){throw 'Downloaded file is too small or Google Drive did not provide the file. Check sharing permissions.'};" ^
 "$head=[System.IO.File]::ReadAllBytes($out+'.tmp');" ^
 "$ext='.bin'; if($head.Length -ge 2 -and $head[0] -eq 77 -and $head[1] -eq 90){$ext='.exe'} elseif($head.Length -ge 4 -and $head[0] -eq 80 -and $head[1] -eq 75){$ext='.zip'} elseif($head.Length -ge 8 -and [System.Text.Encoding]::ASCII.GetString($head,0,8) -eq 'D0CF11E0A1B11AE1'){$ext='.msi'};" ^
 "Move-Item -Force ($out+'.tmp') ($out+$ext); Write-Host ('Saved: '+$out+$ext)"
if errorlevel 1 (
  echo.
  echo Download failed. Check that the Google Drive file is set to
  echo "Anyone with the link - Viewer" and try again.
  pause
  exit /b 1
)

echo.
echo [2/4] Applying Never Sleep settings...
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0
powercfg /change standby-timeout-dc 0
powercfg /change hibernate-timeout-dc 0
powercfg /hibernate off
echo Sleep and hibernation disabled for AC and battery power.
echo Note: this does not override every company-managed lock policy.
echo.

echo [3/4] Opening downloaded file...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "$d=Join-Path $env:USERPROFILE 'Downloads';" ^
 "$f=Get-ChildItem $d -Filter 'DigitalBell_download.*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1;" ^
 "if(!$f){throw 'Downloaded file not found'};" ^
 "if($f.Extension -eq '.zip'){ $dest=Join-Path $d 'DigitalBell_Extracted'; Expand-Archive -LiteralPath $f.FullName -DestinationPath $dest -Force; Start-Process explorer.exe $dest; Write-Host ('Extracted to '+$dest) }" ^
 "elseif($f.Extension -in @('.exe','.msi')){Start-Process -FilePath $f.FullName; Write-Host 'Installer opened. Complete its setup wizard.'}" ^
 "else {Start-Process explorer.exe $d; Write-Host 'Unknown file type. Open it from Downloads after checking it.'}"
echo.
echo Complete the Digital Bell installation if an installer opened.
echo.

echo [4/4] Choose Digital Bell's installed EXE for Windows Startup.
echo A file picker will appear. Select the main Digital Bell .exe file.
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "Add-Type -AssemblyName System.Windows.Forms;" ^
 "$dlg=New-Object System.Windows.Forms.OpenFileDialog;" ^
 "$dlg.Title='Select the installed Digital Bell application (.exe)';" ^
 "$dlg.Filter='Applications (*.exe)|*.exe';" ^
 "$dlg.Multiselect=$false;" ^
 "if($dlg.ShowDialog() -eq 'OK'){" ^
 " $startup=[Environment]::GetFolderPath('Startup');" ^
 " $w=New-Object -ComObject WScript.Shell;" ^
 " $sc=$w.CreateShortcut((Join-Path $startup 'Digital Bell.lnk'));" ^
 " $sc.TargetPath=$dlg.FileName; $sc.WorkingDirectory=(Split-Path $dlg.FileName); $sc.Save();" ^
 " Write-Host 'Startup shortcut created.' " ^
 "} else {Write-Host 'No EXE selected. Startup shortcut was not created.'}"
echo.
echo ==========================================
echo Setup steps finished.
echo Sleep is disabled. Check Startup by signing out/in or restarting.
echo ==========================================
pause
endlocal
