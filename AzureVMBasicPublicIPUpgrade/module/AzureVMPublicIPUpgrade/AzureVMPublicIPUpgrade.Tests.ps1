BeforeAll {
    Import-Module (Join-Path $PSScriptRoot 'AzureVMPublicIPUpgrade.psm1') -Force

    $nicId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Network/networkInterfaces/nic-01'
    $validRecord = [pscustomobject]@{
        publicIPAddress = '20.0.0.1'
        publicIPID      = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Network/publicIPAddresses/pip-01'
        ipConfigId      = "$nicId/ipConfigurations/ipconfig1"
        VMId            = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Compute/virtualMachines/vm-01'
    }
}

Describe 'Confirm-PublicIPRecoveryRecord' {
    It 'accepts a record whose IP configuration belongs to one of the VM NICs' {
        { Confirm-PublicIPRecoveryRecord -RecoveryRecord $validRecord -VMNicIds @($nicId.ToUpper()) } | Should -Not -Throw
    }

    It 'rejects a record whose IP configuration belongs to a NIC not attached to the VM' {
        $record = $validRecord.PSObject.Copy()
        $record.ipConfigId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-02/providers/Microsoft.Network/networkInterfaces/other-nic/ipConfigurations/ipconfig1'
        { Confirm-PublicIPRecoveryRecord -RecoveryRecord $record -VMNicIds @($nicId) } | Should -Throw '*not attached*'
    }

    It 'rejects a record whose publicIPID is not a public IP resource ID' {
        $record = $validRecord.PSObject.Copy()
        $record.publicIPID = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.KeyVault/vaults/kv-01'
        { Confirm-PublicIPRecoveryRecord -RecoveryRecord $record -VMNicIds @($nicId) } | Should -Throw '*publicIPID*'
    }

    It 'rejects a record whose ipConfigId is not a NIC IP configuration resource ID' {
        $record = $validRecord.PSObject.Copy()
        $record.ipConfigId = 'not-a-resource-id'
        { Confirm-PublicIPRecoveryRecord -RecoveryRecord $record -VMNicIds @($nicId) } | Should -Throw '*ipConfigId*'
    }
}
