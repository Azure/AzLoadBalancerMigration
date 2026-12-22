BeforeAll {
    Import-Module Az.Network
    Import-Module Az.Compute
    Import-Module (Join-Path $PSScriptRoot 'BackupResources.psd1') -Force

    $lbId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Network/loadBalancers/lb-basic-01'
    $vmssId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Compute/virtualMachineScaleSets/vmss-01'

    function New-LbBackupFile {
        param([string]$Id = $lbId, [string]$SkuName = 'Basic', [switch]$WithHash)
        $path = Join-Path $TestDrive ("State_LB_{0}.json" -f [guid]::NewGuid())
        @{ Id = $Id; Name = 'lb-basic-01'; ResourceGroupName = 'rg-01'; Sku = @{ Name = $SkuName; Tier = 'Regional' } } |
            ConvertTo-Json -Depth 5 | Out-File -FilePath $path
        If ($WithHash) {
            InModuleScope BackupResources -Parameters @{ path = $path } { param($path) _WriteBackupFileHash -FilePath $path }
        }
        return $path
    }

    function New-VmssBackupFile {
        param([string]$Id = $vmssId, [switch]$WithHash)
        $path = Join-Path $TestDrive ("State_VMSS_{0}.json" -f [guid]::NewGuid())
        @{ Id = $Id; Name = 'vmss-01'; ResourceGroupName = 'rg-01' } | ConvertTo-Json | Out-File -FilePath $path
        If ($WithHash) {
            InModuleScope BackupResources -Parameters @{ path = $path } { param($path) _WriteBackupFileHash -FilePath $path }
        }
        return $path
    }
}

Describe 'RestoreLoadBalancer' {
    BeforeEach { Push-Location $TestDrive }
    AfterEach { Pop-Location }

    It 'restores a backup whose integrity hash matches' {
        $path = New-LbBackupFile -WithHash
        (RestoreLoadBalancer -BasicLoadBalancerJsonFile $path).Id | Should -Be $lbId
    }

    It 'rejects a backup modified after its integrity hash was written' {
        $path = New-LbBackupFile -WithHash
        (Get-Content $path -Raw) -replace 'lb-basic-01"', 'lb-evil"' | Set-Content $path
        { RestoreLoadBalancer -BasicLoadBalancerJsonFile $path } | Should -Throw '*integrity*'
    }

    It 'still restores a legacy backup that has no integrity hash' {
        $path = New-LbBackupFile
        (RestoreLoadBalancer -BasicLoadBalancerJsonFile $path -WarningAction SilentlyContinue).Id | Should -Be $lbId
    }

    It 'rejects a backup whose Id is not a load balancer resource ID' {
        $path = New-LbBackupFile -Id "/subscriptions/x/resourceGroups/rg-01/providers/Microsoft.Compute/virtualMachines/vm' or 1==1"
        { RestoreLoadBalancer -BasicLoadBalancerJsonFile $path -WarningAction SilentlyContinue } | Should -Throw '*load balancer resource ID*'
    }

    It 'rejects a backup that is not a Basic SKU load balancer' {
        $path = New-LbBackupFile -SkuName 'Standard'
        { RestoreLoadBalancer -BasicLoadBalancerJsonFile $path -WarningAction SilentlyContinue } | Should -Throw '*Basic SKU*'
    }
}

Describe 'RestoreVmss' {
    BeforeEach { Push-Location $TestDrive }
    AfterEach { Pop-Location }

    It 'restores a backup whose integrity hash matches' {
        $path = New-VmssBackupFile -WithHash
        (RestoreVmss -VMSSJsonFile $path).Id | Should -Be $vmssId
    }

    It 'rejects a backup modified after its integrity hash was written' {
        $path = New-VmssBackupFile -WithHash
        (Get-Content $path -Raw) -replace 'vmss-01"', 'vmss-evil"' | Set-Content $path
        { RestoreVmss -VMSSJsonFile $path } | Should -Throw '*integrity*'
    }

    It 'rejects a backup whose Id is not a VMSS resource ID' {
        $path = New-VmssBackupFile -Id '/subscriptions/x/resourceGroups/rg-01/providers/Microsoft.Network/loadBalancers/lb-01'
        { RestoreVmss -VMSSJsonFile $path -WarningAction SilentlyContinue } | Should -Throw '*scale set resource ID*'
    }
}
