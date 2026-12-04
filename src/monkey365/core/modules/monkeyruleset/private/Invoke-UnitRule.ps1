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

Function Invoke-UnitRule{
    <#
        .SYNOPSIS
        Scan a dataset with a number of rules

        .DESCRIPTION
        Scan a dataset with a number of rules

        .INPUTS

        .OUTPUTS

        .EXAMPLE

        .NOTES
	        Author		: Juan Garrido
            Twitter		: @tr1ana
            File Name	: Invoke-UnitRule
            Version     : 1.0

        .LINK
            https://github.com/silverhack/monkey365
    #>
    [CmdletBinding()]
    Param (
        [parameter(Mandatory=$True, ValueFromPipeline = $True, HelpMessage="Ruleset Object")]
        [Object]$InputObject,

        [parameter(Mandatory=$True, HelpMessage="Objects to check")]
        [Object]$ObjectsToCheck
    )
    Begin{
        $matched_elements = $null
    }
    Process{
        If($null -ne $InputObject.query){
            #Get Matched elements
            try{
                $matched_elements = Get-QueryResult -InputObject $ObjectsToCheck -Query $InputObject.query
            }
            Catch{
                $displayName = $InputObject | Select-Object -ExpandProperty displayName -ErrorAction Ignore
                Write-Warning ("Unable to get query from {0}" -f $displayName)
                Write-Error $_
            }
            #Get extra validation
            $moreThan = $InputObject.rule | Select-Object -ExpandProperty moreThan -ErrorAction Ignore | Convert-Value
            $lessThan = $InputObject.rule | Select-Object -ExpandProperty lessThan -ErrorAction Ignore | Convert-Value
            $atLeast = $InputObject.rule | Select-Object -ExpandProperty atLeast -ErrorAction Ignore | Convert-Value
            $shouldExist = $InputObject.rule | Select-Object -ExpandProperty shouldExist -ErrorAction Ignore
            $returnObject = $InputObject.rule | Select-Object -ExpandProperty returnObject -ErrorAction Ignore
            $showAll = $InputObject.rule | Select-Object -ExpandProperty showAll -ErrorAction Ignore
            #Check for moreThan exception rule
            If($null -ne $moreThan){
                If($null -eq $matched_elements){
                    $count = 0;
                }
                Else{
                    $count = @($matched_elements).Count
                }
                If($count -le $moreThan){
                    $matched_elements = $null
                }
            }
            #Check for lessThan exception rule
            ElseIf($null -ne $lessThan){
                If($null -eq $matched_elements){
                    $count = 0;
                }
                Else{
                    $count = @($matched_elements).Count
                }
                If($count -gt $lessThan){
                    $matched_elements = $null
                }
            }
            #Check for atLeast exception rule
            ElseIf($null -ne $atLeast){
                If($null -eq $matched_elements){
                    $count = 0;
                }
                Else{
                    $count = @($matched_elements).Count
                }
                If($count -ge $atLeast){
                    $matched_elements = $null
                }
            }
            #Check for shouldExists exception rule
            If($null -ne $shouldExist){
                If($null -eq $matched_elements){
                    If($null -ne $returnObject){
                        $matched_elements = $returnObject
                    }
                    Elseif($null -eq $returnObject){
                        $matched_elements = $ObjectsToCheck
                    }
                    Elseif($null -ne $showAll -and $showAll){
                        $matched_elements = $ObjectsToCheck
                    }
                }
                Else{
                    #return null
                    return $null
                }
            }
            #Return matched elements
            return $matched_elements
        }
        Else{
            Write-Warning -Message ($Script:messages.EmptyRuleGenericMessage -f $InputObject.idSuffix)
        }
    }
    End{
        #Nothing to do here
    }
}
