<#
.SYNOPSIS
    Compresses a folder and uploads the archive to an AWS S3 bucket, with logging.

.DESCRIPTION
    Zips the source folder with a timestamped name, uploads it with the AWS CLI,
    optionally verifies the object exists in S3, and writes a log file.
    Requires the AWS CLI (https://aws.amazon.com/cli/) configured with `aws configure`
    and an IAM user/role that can s3:PutObject and s3:ListBucket on the target bucket.

.PARAMETER SourcePath
    Folder to back up.

.PARAMETER BucketName
    Target S3 bucket name.

.PARAMETER Prefix
    Key prefix (folder) inside the bucket. Default: backups/

.PARAMETER Profile
    Optional AWS CLI profile name.

.EXAMPLE
    .\Backup-FolderToS3.ps1 -SourcePath C:\Data -BucketName my-backup-bucket

.EXAMPLE
    .\Backup-FolderToS3.ps1 -SourcePath C:\Data -BucketName my-backup-bucket -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$SourcePath,

    [Parameter(Mandatory)][string]$BucketName,

    [string]$Prefix = 'backups/',

    [string]$Profile
)

$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$folderName = Split-Path $SourcePath -Leaf
$archive = Join-Path $env:TEMP "$folderName`_$timestamp.zip"
$logFile = Join-Path $PSScriptRoot "backup_$timestamp.log"
$s3Key   = "$($Prefix.TrimEnd('/'))/$(Split-Path $archive -Leaf)"
$profileArgs = if ($Profile) { @('--profile', $Profile) } else { @() }

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $line = "{0} [{1}] {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    Write-Host $line
    Add-Content -Path $logFile -Value $line
}

if (-not (Get-Command aws -ErrorAction SilentlyContinue)) {
    Write-Log 'AWS CLI not found. Install it and run "aws configure".' 'ERROR'
    exit 1
}

try {
    Write-Log "Compressing $SourcePath to $archive"
    if ($PSCmdlet.ShouldProcess($SourcePath, 'Compress folder')) {
        Compress-Archive -Path $SourcePath -DestinationPath $archive -Force
    }

    Write-Log "Uploading to s3://$BucketName/$s3Key"
    if ($PSCmdlet.ShouldProcess("s3://$BucketName/$s3Key", 'Upload archive')) {
        aws s3 cp $archive "s3://$BucketName/$s3Key" @profileArgs
        if ($LASTEXITCODE -ne 0) { throw "aws s3 cp failed with exit code $LASTEXITCODE" }

        # Verify the object landed in the bucket
        $check = aws s3 ls "s3://$BucketName/$s3Key" @profileArgs
        if ($check) { Write-Log 'Upload verified.' }
        else        { throw 'Upload could not be verified in S3.' }
    }
}
catch {
    Write-Log $_.Exception.Message 'ERROR'
    exit 1
}
finally {
    if (Test-Path $archive) { Remove-Item $archive -Force }
}

Write-Log 'Backup complete.'
