BeforeAll {
    Import-Module (Join-Path $PSScriptRoot 'AzureAvSetBasicPublicIPUpgrade.psm1') -Force

    $avSetId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Compute/availabilitySets/avset-01'
    $nicId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Network/networkInterfaces/nic-01'
    $vm = [pscustomobject]@{
        Name                     = 'vm-01'
        AvailabilitySetReference = [pscustomobject]@{ Id = $avSetId.ToUpper() }
        NetworkProfile           = [pscustomobject]@{ NetworkInterfaces = @([pscustomobject]@{ Id = $nicId }) }
    }
    $validRecord = [pscustomobject]@{
        publicIPAddress           = '20.0.0.1'
        publicIPID                = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Network/publicIPAddresses/pip-01'
        ipConfigId                = "$nicId/ipConfigurations/ipconfig1"
        VMId                      = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Compute/virtualMachines/vm-01'
        availabilitySetResourceId = $avSetId
    }
}

Describe 'Confirm-AvSetPublicIPRecoveryRecord' {
    It 'accepts a record for a VM in the availability set whose IP configuration belongs to the VM' {
        { Confirm-AvSetPublicIPRecoveryRecord -RecoveryRecord $validRecord -VM $vm -AvailabilitySetId $avSetId } | Should -Not -Throw
    }

    It 'rejects a record for a VM that is not in the availability set' {
        $otherVm = $vm.PSObject.Copy()
        $otherVm.AvailabilitySetReference = [pscustomobject]@{ Id = "$avSetId-other" }
        { Confirm-AvSetPublicIPRecoveryRecord -RecoveryRecord $validRecord -VM $otherVm -AvailabilitySetId $avSetId } | Should -Throw '*availability set*'
    }

    It 'rejects a record whose IP configuration belongs to a NIC not attached to the VM' {
        $record = $validRecord.PSObject.Copy()
        $record.ipConfigId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-02/providers/Microsoft.Network/networkInterfaces/other-nic/ipConfigurations/ipconfig1'
        { Confirm-AvSetPublicIPRecoveryRecord -RecoveryRecord $record -VM $vm -AvailabilitySetId $avSetId } | Should -Throw '*not attached*'
    }

    It 'rejects a record whose publicIPID is not a public IP resource ID' {
        $record = $validRecord.PSObject.Copy()
        $record.publicIPID = 'https://evil.example/pip'
        { Confirm-AvSetPublicIPRecoveryRecord -RecoveryRecord $record -VM $vm -AvailabilitySetId $avSetId } | Should -Throw '*publicIPID*'
    }
}
