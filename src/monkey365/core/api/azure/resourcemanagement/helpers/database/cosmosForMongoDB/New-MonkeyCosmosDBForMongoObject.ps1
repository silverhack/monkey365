# Monkey365 - the PowerShell Cloud Security Tool for Azure and Microsoft 365 (copyright 2022) by Juan Garrido
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

Function New-MonkeyCosmosDBForMongoObject {
<#
        .SYNOPSIS
		Create a new CosmosDB With MongoDB compat object

        .DESCRIPTION
		Create a new CosmosDB With MongoDB compat object

        .INPUTS

        .OUTPUTS

        .EXAMPLE

        .NOTES
	        Author		: Juan Garrido
            Twitter		: @tr1ana
            File Name	: New-MonkeyCosmosDBForMongoObject
            Version     : 1.0

        .LINK
            https://github.com/silverhack/monkey365
    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseShouldProcessForStateChangingFunctions", "", Scope="Function")]
	[CmdletBinding()]
	Param (
        [parameter(Mandatory= $True, ValueFromPipeline = $True, HelpMessage="Container object")]
        [Object]$InputObject
    )
    Process{
        try{
            #Create ordered dictionary
            $CosmoObject = [ordered]@{
                id = $InputObject | Select-Object -ExpandProperty id -ErrorAction Ignore;
		        name = $InputObject | Select-Object -ExpandProperty name -ErrorAction Ignore;
                location = $InputObject | Select-Object -ExpandProperty location -ErrorAction Ignore;
		        tags = $InputObject | Select-Object -ExpandProperty tags -ErrorAction Ignore;
                type = $InputObject | Select-Object -ExpandProperty type -ErrorAction Ignore;
                identity = $InputObject | Select-Object -ExpandProperty identity -ErrorAction Ignore;
                provisioningState = $InputObject.properties | Select-Object -ExpandProperty provisioningState -ErrorAction Ignore;
                properties = $InputObject | Select-Object -ExpandProperty properties -ErrorAction Ignore;
                dataEncryption = If($null -ne $InputObject.properties.PsObject.Properties.Item('keyVaultKeyUri') -and $InputObject.properties.keyVaultKeyUri){"cmk"}else{"smk"};
                resourceGroupName = $InputObject.Id.Split("/")[4];
                replicas = $null;
                network = [PSCustomObject]@{
                    settings = [PSCustomObject]@{
                        serverVersion = $InputObject.properties | Select-Object -ExpandProperty serverVersion -ErrorAction Ignore
                        administrator = If($null -ne $InputObject.properties.PsObject.Properties.Item('administrator')){$InputObject.properties.administrator | Select-Object -ExpandProperty userName -ErrorAction Ignore}Else{$null}
                        storage = $InputObject.properties | Select-Object -ExpandProperty storage -ErrorAction Ignore
                        connectionString = $InputObject.properties | Select-Object -ExpandProperty connectionString -ErrorAction Ignore
                        networkBypassMode = $InputObject.properties | Select-Object -ExpandProperty networkBypassMode -ErrorAction Ignore
                    };
                    publicNetworkAccess = $InputObject.properties | Select-Object -ExpandProperty publicNetworkAccess -ErrorAction Ignore
                    ipRules = $null;
                    privateEndpointConnections = $null;
                };
                diagnosticSettings = [PSCustomObject]@{
                    enabled = $false;
                    name = $null;
                    id = $null;
                    properties = $null;
                    rawData = $null;
                };
                locks = $null;
                identityRbac = $null;
                rawObject = $InputObject;
            }
            #Create PsObject
            $_obj = New-Object -TypeName PsObject -Property $CosmoObject
            #return object
            return $_obj
        }
        catch{
            $msg = @{
			    MessageData = ($message.MonkeyObjectCreationFailed -f "CosmosDB MongoDB object");
			    callStack = (Get-PSCallStack | Select-Object -First 1);
			    logLevel = 'error';
			    InformationAction = $O365Object.InformationAction;
			    Tags = @('CosmosDBObjectError');
		    }
		    Write-Error @msg
            $msg.MessageData = $_
            $msg.LogLevel = "Verbose"
            $msg.Tags+= "CosmosDBObjectError"
            [void]$msg.Add('verbose',$O365Object.verbose)
		    Write-Verbose @msg
        }
    }
}
