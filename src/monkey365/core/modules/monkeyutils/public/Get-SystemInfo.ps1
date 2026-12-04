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

Function Get-SystemInfo{
    <#
        .SYNOPSIS

        .DESCRIPTION

        .INPUTS

        .OUTPUTS

        .EXAMPLE

        .NOTES
	        Author		: Juan Garrido
            Twitter		: @tr1ana
            File Name	: Get-SystemInfo
            Version     : 1.0

        .LINK
            https://github.com/silverhack/monkey365
    #>
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSObject])]
    Param()
    Begin{
        #Create PsCustomObject
        $systemInfo = [PSCustomObject]@{
            provider = $null; # AzureDevOps / GitHubActions / GitLabCI / UnknownCI / Local
            isCI = $false;
            runId = $null;
            runLabel = $null;
            runUrl = $null;
            jobName = $null;
            organization = $null;
            repository = $null;
            branch = $null;
            commit = $null;
            shortCommit = $null;
            artifactName = $null;
            runtimeOs = $null;
            runtimeOsVersion = $null;
            runtimeArchitecture = $null;
            runtimeProcessArchitecture = $null;
            runtimeFramework = $null;
            agentOs = $null;
            agentArchitecture = $null;
            agentName = $null;
            machineName = $null;
            msalType = $null;
            userName = $null;
            userEmail = $null;
            userId = $null;
        }
        #Check Provider
        # Test for GitHub Actions
        If (
            [Environment]::GetEnvironmentVariable('GITHUB_ACTIONS') -eq 'true' -and
            $null -ne [Environment]::GetEnvironmentVariable('GITHUB_RUN_ID') -and
            $null -ne [Environment]::GetEnvironmentVariable('GITHUB_WORKFLOW')
        ){
            $Provider = "GitHubActions"
        }
        # Test for GitLab CI
        Elseif (
            [Environment]::GetEnvironmentVariable('GITLAB_CI') -eq 'true' -and
            $null -ne [Environment]::GetEnvironmentVariable('CI_PIPELINE_ID') -and
            $null -ne [Environment]::GetEnvironmentVariable('CI_JOB_ID')
        ) {
            $Provider = "GitLabCI"
        }
        # Test for Azure DevOps
        Elseif (
            [Environment]::GetEnvironmentVariable('TF_BUILD') -eq 'True' -and
            $null -ne [Environment]::GetEnvironmentVariable('BUILD_BUILDID') -and
            $null -ne [Environment]::GetEnvironmentVariable('SYSTEM_TEAMPROJECTID')
        ) {
            $Provider = "AzureDevOps"
        }
        ElseIf ($env:CI) {
            $Provider = "UnknownCI"
        }
        Else{
            $Provider = "Local"
        }
        #Set variables in older PowerShell versions
        If ($PSVersionTable.PSVersion.Major -lt 6.0) {
            switch ($([System.Environment]::OSVersion.Platform)) {
                'Win32NT' {
                    New-Variable -Option Constant -Name IsWindows -Value $True -ErrorAction SilentlyContinue
                    New-Variable -Option Constant -Name IsLinux -Value $false -ErrorAction SilentlyContinue
                    New-Variable -Option Constant -Name IsMacOs -Value $false -ErrorAction SilentlyContinue
                }
            }
        }
        # -------------------------------------------------------------------------
        # Runtime information
        # -------------------------------------------------------------------------
        $runtimeInfo = [System.Runtime.InteropServices.RuntimeInformation]
        If ($IsWindows) {
            $systemInfo.runtimeOs = "Windows"
            #Set msal option
            If ($PSVersionTable.PSEdition.ToLower() -eq 'desktop'){
                $systemInfo.msalType = 'desktop';
            }
            Else{
                $systemInfo.msalType = 'core';
            }
        }
        ElseIf ($IsLinux) {
            $systemInfo.runtimeOs = "Linux"
            #Set msalType
            $systemInfo.msalType = 'core';
        }
        ElseIf ($IsMacOS) {
            $systemInfo.runtimeOs = "macOS";
            #Set msalType
            $systemInfo.msalType = 'core';
        }
        Else {
            $systemInfo.runtimeOs = "Unknown";
            #Set msalType
            $systemInfo.msalType = 'core';
        }
        $systemInfo.runtimeOsVersion = $runtimeInfo::OSDescription;
        $systemInfo.runtimeArchitecture = $runtimeInfo::OSArchitecture.ToString();
        $systemInfo.runtimeProcessArchitecture = $runtimeInfo::ProcessArchitecture.ToString();
        $systemInfo.runtimeFramework = $runtimeInfo::FrameworkDescription.ToString();
    }
    Process{
        Switch($Provider){
            "GitHubActions"{
                $systemInfo.isCI = $True;
                $systemInfo.provider = $Provider;
                #Set msalType
                $systemInfo.msalType = 'core';
                $repoParts = $env:GITHUB_REPOSITORY -split '/', 2
                $organization = $repository = $null
                #Get organization
                If ($null -ne [Environment]::GetEnvironmentVariable('GITHUB_REPOSITORY_OWNER')) {
                    $organization = $env:GITHUB_REPOSITORY_OWNER
                }
                If($null -eq $organization -and $repoParts.Count -gt 0){
                    $organization = $repoParts[0]
                }
                $systemInfo.organization = $organization;
                #Get repository
                If ($null -ne [Environment]::GetEnvironmentVariable('GITHUB_REPOSITORY')){
                    $repository = $env:GITHUB_REPOSITORY
                }
                If($null -eq $repository -and $repoParts.Count -gt 1){
                    $repository = $repoParts[1]
                }
                $systemInfo.repository = $repository;
                # Get default values
                $branchName = $env:GITHUB_REF_NAME
                $commit     = $env:GITHUB_SHA
                #Pull request
                If (-not [string]::IsNullOrWhiteSpace($env:GITHUB_HEAD_REF)){
                    $branchName = $env:GITHUB_HEAD_REF
                    If ($env:GITHUB_EVENT_PATH -and (Test-Path $env:GITHUB_EVENT_PATH)){
                        Try {
                            $options = @{
                                Path = $env:GITHUB_EVENT_PATH
                                Raw = $True
                            }
                            $event = Get-Content @options | ConvertFrom-Json
                            If ($event.pull_request.head.sha){
                                $commit = $event.pull_request.head.sha
                            }
                        }
                        Catch{
                            Write-Verbose "Unable to get SHA from GitHub Event Path"
                        }
                    }
                }
                $systemInfo.branch = $branchName;
                $systemInfo.commit = $commit;
                If($systemInfo.commit){
                    $systemInfo.shortCommit = $systemInfo.commit.Substring(0,[Math]::Min(7, $systemInfo.commit.Length));
                }
                $systemInfo.runId = $env:GITHUB_RUN_ID;
                $systemInfo.runLabel = ("#{0}" -f $env:GITHUB_RUN_NUMBER);
                #Get Run url
                If ($env:GITHUB_SERVER_URL -and $env:GITHUB_REPOSITORY -and $env:GITHUB_RUN_ID){
                    $runUrl = ("{0}/{1}/actions/runs/{2}" -f $env:GITHUB_SERVER_URL,$env:GITHUB_REPOSITORY,$env:GITHUB_RUN_ID)
                    $systemInfo.runUrl = $runUrl;
                }
                $systemInfo.jobName = $env:GITHUB_JOB
                $systemInfo.agentOs = $env:RUNNER_OS
                $systemInfo.agentArchitecture = $env:RUNNER_ARCH
                $systemInfo.agentName = $env:RUNNER_NAME
                $systemInfo.userName = $env:GITHUB_ACTOR
                $systemInfo.userId = $env:GITHUB_ACTOR_ID
            }
            "GitLabCI"{
                $systemInfo.isCI = $True;
                $systemInfo.provider = $Provider;
                #Set msalType
                $systemInfo.msalType = 'core';
                $systemInfo.runId = $env:CI_PIPELINE_ID;
                $systemInfo.runLabel = ("#{0}" -f $env:CI_PIPELINE_IID);
                $systemInfo.runUrl = $env:CI_PIPELINE_URL;
                $systemInfo.jobName = $env:CI_JOB_NAME;
                $systemInfo.organization = $env:CI_PROJECT_NAMESPACE;
                $systemInfo.repository = $env:CI_PROJECT_NAME;
                #Get branch
                $branchName = $null;
                If ($null -ne [Environment]::GetEnvironmentVariable('CI_MERGE_REQUEST_SOURCE_BRANCH_NAME')){
                    $branchName = $env:CI_MERGE_REQUEST_SOURCE_BRANCH_NAME;
                }
                ElseIf($null -ne [Environment]::GetEnvironmentVariable('CI_COMMIT_REF_NAME')){
                    $branchName = $env:CI_COMMIT_REF_NAME;
                }
                $systemInfo.branch = $branchName;
                $systemInfo.commit = $env:CI_COMMIT_SHA;
                If ($null -ne [Environment]::GetEnvironmentVariable('CI_COMMIT_SHORT_SHA')){
                    $systemInfo.shortCommit = $env:CI_COMMIT_SHORT_SHA;
                }
                If($null -eq $systemInfo.shortCommit -and $null -ne $systemInfo.commit){
                    $systemInfo.shortCommit = $systemInfo.commit.Substring(0,[Math]::Min(7, $systemInfo.commit.Length));
                }
                $systemInfo.agentName = $env:CI_RUNNER_DESCRIPTION
                $systemInfo.agentArchitecture = $env:CI_RUNNER_EXECUTABLE_ARCH
                $systemInfo.userName = $env:GITLAB_USER_LOGIN
                $systemInfo.userEmail = $env:GITLAB_USER_EMAIL
                $systemInfo.userId = $env:GITLAB_USER_ID
            }
            "UnknownCI"{
                $systemInfo.isCI = $True;
                $systemInfo.provider = $Provider;
                #Set msalType
                $systemInfo.msalType = 'core';
                $systemInfo.userName = [Environment]::UserName;
            }
            "AzureDevOps"{
                $systemInfo.isCI = $True;
                $systemInfo.provider = $Provider;
                #Set msalType
                $systemInfo.msalType = 'core';
                $systemInfo.runId = $env:BUILD_BUILDID
                $systemInfo.runLabel = ("#{0}" -f $env:BUILD_BUILDID);
                $systemInfo.jobName = $env:AGENT_JOBNAME;
                $systemInfo.repository = $env:BUILD_REPOSITORY_NAME;
                $systemInfo.agentOs = $env:AGENT_OS;
                $systemInfo.agentArchitecture = $env:AGENT_OSARCHITECTURE;
                $systemInfo.agentName = $env:AGENT_NAME;
                $systemInfo.userName = $env:BUILD_REQUESTEDFOR;
                $systemInfo.userEmail = $env:BUILD_REQUESTEDFOREMAIL;
                $systemInfo.userId = $env:BUILD_REQUESTEDFORID;
                #Get machine name
                If ($null -ne [Environment]::GetEnvironmentVariable('AGENT_MACHINENAME')){
                    $systemInfo.machineName = $env:AGENT_MACHINENAME
                }
                #Get RunUrl 
                If ($env:SYSTEM_COLLECTIONURI -and $env:SYSTEM_TEAMPROJECT -and $env:BUILD_BUILDID){
                    $orgUrl = $env:SYSTEM_COLLECTIONURI.TrimEnd('/');
                    $project = [Uri]::EscapeDataString($env:SYSTEM_TEAMPROJECT);
                    $buildId = $env:BUILD_BUILDID;
                    $runUrl = ("{0}/{1}/_build/results?buildId={2}" -f $orgUrl,$project,$buildId).Trim()
                    $systemInfo.runUrl = $runUrl;
                    #Get organization
                    $organization = $null;
                    Try{
                        $uri = [Uri]$env:SYSTEM_COLLECTIONURI;
                        $path = $uri.AbsolutePath.Trim('/');
                        If ($path) {
                            $organization = $path.Split('/')[0]
                        }
                    }
                    Catch{
                        If(@($orgUrl.Split('/')).Count -gt 0){
                            $organization = $orgUrl.Split('/')[0]
                        }
                    }
                    $systemInfo.organization = $organization;
                }
                #Get branch
                If($null -ne [Environment]::GetEnvironmentVariable('SYSTEM_PULLREQUEST_SOURCEBRANCH')){
                    $systemInfo.branch = ($env:SYSTEM_PULLREQUEST_SOURCEBRANCH -replace '^refs/heads/', '')
                }
                Else {
                    $systemInfo.branch = $env:BUILD_SOURCEBRANCHNAME
                }
                #Get commit
                If ($null -ne [Environment]::GetEnvironmentVariable('SYSTEM_PULLREQUEST_SOURCECOMMITID')) {
                    $systemInfo.commit = $env:SYSTEM_PULLREQUEST_SOURCECOMMITID;
                }
                Else{
                    $systemInfo.commit = $env:BUILD_SOURCEVERSION
                }
                #Get short commit
                If ($systemInfo.commit){
                    $systemInfo.shortCommit = $systemInfo.commit.Substring(0,[Math]::Min(7, $systemInfo.commit.Length));
                }
            }
            "Local"{
                $systemInfo.isCI = $false;
                $systemInfo.provider = $Provider;
                $systemInfo.userName = [Environment]::UserName;
            }
        }
    }
    End{
        return $systemInfo;
        <#
        # Iterate over a static copy of property names to avoid collection-modified errors
        ForEach ($propName in @($systemInfo.PSObject.Properties.Name)) {
            If ($null -eq $systemInfo.$propName) {
                $systemInfo.PSObject.Properties.Remove($propName)
            }
        }
        #>
    }
}