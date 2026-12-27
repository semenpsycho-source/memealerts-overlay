; MemeAlerts overlay installer
#define MyAppName "MemeAlerts Overlay"
#define MyAppVersion "1.0.0"
#define MyAppExeName "electron.exe"

[Setup]
AppId={{B2C3D4E5-F6A7-8901-BCDE-F23456789012}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=C:\FusionGate\installers
OutputBaseFilename=MemeAlerts_Setup_{#MyAppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile=assets/icon.ico
PrivilegesRequired=lowest
ArchitecturesInstallIn64BitMode=x64

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на рабочем столе"; GroupDescription: "Ярлыки:"; Flags: unchecked
Name: "startmenu"; Description: "Создать ярлык в меню Пуск"; GroupDescription: "Ярлыки:"

[Files]
Source: "*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs; Excludes: "node_modules\.bin\*"

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\node_modules\electron\dist\electron.exe"; Parameters: "."; WorkingDir: "{app}"; Tasks: startmenu; IconFilename: "{app}/assets/icon.ico"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\node_modules\electron\dist\electron.exe"; Parameters: "."; WorkingDir: "{app}"; Tasks: desktopicon; IconFilename: "{app}/assets/icon.ico"

[Run]
Filename: "{app}\node_modules\electron\dist\electron.exe"; Parameters: "."; WorkingDir: "{app}"; Description: "Запустить {#MyAppName}"; Flags: nowait postinstall skipifsilent
