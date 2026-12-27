sbStudioPWA – User Setup Package

This package adds sbStudioPWA to an existing SpiderBasic installation.

Included:
- Files/sbStudioPWA.exe – the Studio IDE
- Files/Catalogs/ – all language catalogs
- Files/Catalogs/Deutsch/Hilfe/ – German offline HTML help (56 HTML files)
- Files/Themes/TablerTheme.zip
- Install.cmd / Install.ps1
- InstallManifest.json

Installation:
1. Extract the package to a folder.
2. Run Install.cmd.
3. Enter the root directory of your existing SpiderBasic installation.
4. Review the target path and confirm the installation.

The original SpiderBasic.exe is not modified. The Studio IDE is installed alongside it as sbStudioPWA.exe.

All language catalogs are copied to the Catalogs directory in the SpiderBasic installation root. German help is copied to Catalogs/Deutsch/Hilfe. The Tabler theme is copied to Themes/TablerTheme.zip.

This package does not contain a Portable directory, compiler, SDK, Residents, or library binaries. An existing licensed SpiderBasic installation is required.

Create the setup package:
Open PowerShell in the repository root and run:
  .\Release\Setup\Prepare-Setup.ps1

The script reads the current executable from Build\x64\sbStudioPWA.exe or Build\x64\SpiderBasic.exe, creates the staging directory, and generates:
  Release\Setup\sbStudioPWA-Setup-1.0.0.zip
