# Template of the Chocolatey install script. The VERSION and the checksums are
# replaced by the tag.yaml workflow.
$ErrorActionPreference = 'Stop'

$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$version = 'VERSION'

$packageArgs = @{
    softwareName  = 'Go Bullet Train (GBT)'
    packageName   = $env:ChocolateyPackageName
    unzipLocation = $toolsDir
    url           = "https://github.com/jtyr/gbt/releases/download/v$version/gbt-$version-windows-386.zip"
    url64bit      = "https://github.com/jtyr/gbt/releases/download/v$version/gbt-$version-windows-amd64.zip"
    checksumType  = 'sha256'
    checksum      = 'CHECKSUM_386'
    checksum64    = 'CHECKSUM_AMD64'
}

Install-ChocolateyZipPackage @packageArgs
