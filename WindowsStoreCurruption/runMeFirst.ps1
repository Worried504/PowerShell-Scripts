REM ============================================================================
REM PURPOSE:
REM Performs the initial Windows Update component recovery procedure.
REM Stops Windows Update-related services and prepares the system for
REM subsequent repair operations.
REM
REM USAGE:
REM Run as Administrator before proceeding to runMeSecond.
REM ============================================================================

net stop wuauserv
net stop cryptSvc
net stop bits
net stop msiserver
del c:\windows\softwaredistribution\*.* /q/s
ren %systemroot%\system32\catroot2 catroot2.bak
net start wuauserv
net start cryptSvc
net start bits
net start msiserver

echo Restarting SCCM agent
net stop CcmExec
net start CcmExec
