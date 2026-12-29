@echo off
setlocal
cd /d "%~dp0"
where dcc32 >nul || (echo Run from a RAD Studio Command Prompt. & exit /b 1)
for %%P in (VCL FMX) do (
  pushd %%P
  dcc32 -B SmartIBAN%%PDemo.dpr || exit /b 1
  dcc32 -B Test%%P.dpr || exit /b 1
  Test%%P.exe || exit /b 1
  popd
)
