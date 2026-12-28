BeforeAll {
    Import-Module Az.Network
    Import-Module Az.ResourceGraph -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot 'NsgCreation.psd1') -Force
}

Describe '_GetVMNSG' {
    BeforeEach { Push-Location $TestDrive }
    AfterEach { Pop-Location }

    It 'escapes resource IDs embedded in the Resource Graph query' {
        $ipConfigId = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-01/providers/Microsoft.Network/networkInterfaces/nic') or true or ('\/ipConfigurations/ipconfig1"

        $lb = [Microsoft.Azure.Commands.Network.Models.PSLoadBalancer]::new()
        $pool = [Microsoft.Azure.Commands.Network.Models.PSBackendAddressPool]::new()
        $ipConfig = [Microsoft.Azure.Commands.Network.Models.PSNetworkInterfaceIPConfiguration]::new()
        $ipConfig.Id = $ipConfigId
        $pool.BackendIpConfigurations = [System.Collections.Generic.List[Microsoft.Azure.Commands.Network.Models.PSNetworkInterfaceIPConfiguration]]@($ipConfig)
        $lb.BackendAddressPools = [System.Collections.Generic.List[Microsoft.Azure.Commands.Network.Models.PSBackendAddressPool]]@($pool)
        $lb.InboundNatRules = [System.Collections.Generic.List[Microsoft.Azure.Commands.Network.Models.PSInboundNatRule]]::new()

        InModuleScope NsgCreation -Parameters @{ lb = $lb } {
            param($lb)
            function Search-AzGraph { param($Query) $script:capturedQuery = $Query; @() }
            _GetVMNSG -BasicLoadBalancer $lb -skipLogging | Out-Null
            $script:capturedQuery
        } | Should -Match ([regex]::Escape("nic\') or true or (\'\\/ipConfigurations/ipconfig1'"))
    }
}
