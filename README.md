# IT Admin Toolkit

A small collection of PowerShell scripts for everyday IT support and system administration tasks: checking machine health, troubleshooting network connectivity, and backing up data to AWS S3.

## Scripts

| Script | What it does |
|---|---|
| `Get-SystemHealthReport.ps1` | Reports OS, uptime, CPU, memory, and disk free space for local or remote Windows machines. Flags low disk space and exports to CSV. |
| `Test-NetworkConnectivity.ps1` | Checks DNS resolution, ping, and TCP port reachability for a list of hosts. A quick first step when a user says "I can't reach X". |
| `Backup-FolderToS3.ps1` | Zips a folder and uploads it to an AWS S3 bucket using the AWS CLI, with logging and upload verification. Supports `-WhatIf`. |

## Requirements

- Windows 10/11 or Windows Server with PowerShell 5.1+ (or PowerShell 7)
- For remote health checks: remote CIM/WinRM access and admin rights on the target machine
- For S3 backups: [AWS CLI](https://aws.amazon.com/cli/) configured via `aws configure`, and an IAM user or role allowed to `s3:PutObject` and `s3:ListBucket` on the bucket

## Usage

```powershell
# Health check of the local machine
.\Get-SystemHealthReport.ps1

# Health check of several machines, warn below 20% free disk
.\Get-SystemHealthReport.ps1 -ComputerName PC01,PC02 -DiskWarningPercent 20

# Test DNS, ping, and HTTPS for a few hosts
.\Test-NetworkConnectivity.ps1 -Targets google.com,github.com -Port 443

# Preview a backup without doing anything
.\Backup-FolderToS3.ps1 -SourcePath C:\Data -BucketName my-backup-bucket -WhatIf

# Run the backup
.\Backup-FolderToS3.ps1 -SourcePath C:\Data -BucketName my-backup-bucket
```

## Notes

- Use a least-privilege IAM policy for the backup user, and never commit AWS keys to this repo.
- If scripts are blocked, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

## License

MIT
