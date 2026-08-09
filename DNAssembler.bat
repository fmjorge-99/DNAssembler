@echo off
setlocal EnableDelayedExpansion
title DNAssembler
cd /d "%~dp0"

rem The distribution keeps the machinery in files\ so that opening the folder
rem shows what to run rather than what the tool is made of. The working tree has
rem app.py at the top level. Both are handled here; User\ stays where it is and
rem the application finds it either way.
if exist "%~dp0files\app.py" cd /d "%~dp0files"

if not exist "app.py" (
  echo.
  echo   [X] app.py was not found next to this launcher, nor in files\.
  echo       The folder looks incomplete - copy the whole distribution,
  echo       not just this file.
  echo.
  pause
  exit /b 1
)

echo.
echo   ================================================================
echo      DNAssembler
echo      Assembly and annotation of plasmids, amplicons
echo      and prokaryotic genomes, and metagenomic surveys
echo   ================================================================
echo.

rem ------------------------------------------------------------ find Python --
set "PY="
for %%P in (python.exe) do if not defined PY set "PY=%%~$PATH:P"
if not defined PY if exist "%LOCALAPPDATA%\Programs\Python\Python312\python.exe" set "PY=%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
if not defined PY if exist "%LOCALAPPDATA%\Programs\Python\Python311\python.exe" set "PY=%LOCALAPPDATA%\Programs\Python\Python311\python.exe"
if not defined PY if exist "C:\ProgramData\anaconda3\python.exe" set "PY=C:\ProgramData\anaconda3\python.exe"
if not defined PY if exist "%USERPROFILE%\anaconda3\python.exe" set "PY=%USERPROFILE%\anaconda3\python.exe"
if not defined PY if exist "%USERPROFILE%\miniconda3\python.exe" set "PY=%USERPROFILE%\miniconda3\python.exe"

if not defined PY (
  echo   [X] Python was not found.
  echo.
  echo       Install Python 3.10 or newer from https://www.python.org/downloads/
  echo       and tick "Add python.exe to PATH" during setup, then run this again.
  echo.
  pause
  exit /b 1
)
echo   [i] Python: %PY%

rem ------------------------------------------------- Python package check ----
"%PY%" -c "import streamlit, plotly, pandas, numpy, Bio" >nul 2>&1
if errorlevel 1 (
  echo   [i] Installing the Python packages this tool needs...
  echo       ^(one time, a couple of minutes^)
  echo.
  "%PY%" -m pip install --quiet --upgrade pip
  "%PY%" -m pip install --quiet streamlit plotly matplotlib pandas numpy biopython
  if errorlevel 1 (
    echo.
    echo   [X] Package installation failed. Try running this by hand:
    echo       "%PY%" -m pip install streamlit plotly matplotlib pandas numpy biopython
    echo.
    pause
    exit /b 1
  )
  echo   [i] Python packages installed.
) else (
  echo   [i] Python packages OK.
)

rem ---------------------------------------------- bioinformatics toolchain ---
where wsl >nul 2>&1
if errorlevel 1 (
  echo   [!] WSL was not found. The assembly tools run on Linux.
  echo       Install it from an Administrator PowerShell with:  wsl --install
  echo       Then run this launcher again.
  echo.
  pause
  exit /b 1
)

wsl -e bash -lc "test -x $HOME/miniforge3/envs/ngsasm/bin/minimap2" >nul 2>&1
if errorlevel 1 (
  echo.
  echo   [!] The bioinformatics toolchain is not installed yet.
  echo       This is a one-time setup: it downloads minimap2, flye, racon,
  echo       samtools, BLAST and pLannotate into your WSL home directory
  echo       ^(about 3 GB, 10-20 minutes^). Nothing outside ~/miniforge3 is touched.
  echo.
  set /p DOSETUP="       Run the setup now? [Y/n] "
  if /i "!DOSETUP!"=="n" (
    echo.
    echo       Skipped. The GUI will open but assembly will fail until the
    echo       toolchain is installed. You can run it later with:
    echo           wsl -e bash files/setup/setup_wsl.sh
    echo.
    pause
  ) else (
    echo.
    echo   [i] Installing. Leave this window open...
    echo.
    wsl -e bash "./setup/setup_wsl.sh"
    if errorlevel 1 (
      echo.
      echo   [X] Setup failed. Scroll up for the reason, or run by hand:
      echo       wsl -e bash files/setup/setup_wsl.sh
      echo.
      pause
      exit /b 1
    )
    echo.
    echo   [i] Toolchain installed.
  )
) else (
  echo   [i] Bioinformatics toolchain OK.
)

rem ------------------------------------------------------------- launch ------
echo.
echo   [i] Starting the interface...
echo       It opens in your browser at  http://localhost:8501
echo.
echo       Leave this window open while you work.
echo       Close it, or press Ctrl+C, to stop.
echo.

start "" http://localhost:8501
"%PY%" -m streamlit run app.py --server.port 8501 --server.headless true --browser.gatherUsageStats false

echo.
echo   [i] Stopped.
pause
