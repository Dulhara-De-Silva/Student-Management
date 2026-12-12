
# AWS FinOps EC2 Cleanup and Verification
# Student Management System

$Region = "ap-southeast-2"
$InstanceId = "i-0957ebbd5a80bbbce"
$ExpectedName = "DOCKER-LAB-EC2"

Write-Host "Checking EC2 instance..." -ForegroundColor Cyan

$Instance = aws ec2 describe-instances `
    --region $Region `
    --instance-ids $InstanceId `
    --query "Reservations[0].Instances[0].[InstanceId,Tags[?Key=='Name']|[0].Value,State.Name]" `
    --output json | ConvertFrom-Json

if ($LASTEXITCODE -ne 0 -or $null -eq $Instance) {
    Write-Error "Unable to retrieve EC2 instance."
    exit 1
}

if ($Instance[0] -ne $InstanceId -or $Instance[1] -ne $ExpectedName) {
    Write-Error "Instance verification failed."
    exit 1
}

Write-Host "Instance ID: $($Instance[0])"
Write-Host "Instance Name: $($Instance[1])"
Write-Host "Current State: $($Instance[2])"

if ($Instance[2] -eq "stopped") {
    Write-Host "EC2 instance is already stopped." -ForegroundColor Green
    Write-Host "No further cleanup action required."
    exit 0
}

if ($Instance[2] -eq "running") {
    $Confirm = Read-Host "Stop this verified instance? (yes/no)"

    if ($Confirm -eq "yes") {
        aws ec2 stop-instances `
            --region $Region `
            --instance-ids $InstanceId

        if ($LASTEXITCODE -ne 0) {
            Write-Error "Stop request failed."
            exit 1
        }

        aws ec2 wait instance-stopped `
            --region $Region `
            --instance-ids $InstanceId

        if ($LASTEXITCODE -ne 0) {
            Write-Error "Could not verify stopped state."
            exit 1
        }

        Write-Host "EC2 instance successfully stopped." -ForegroundColor Green
    }
    else {
        Write-Host "Cleanup cancelled."
    }
}
else {
    Write-Warning "Instance is not in a state eligible for this cleanup action."
}
