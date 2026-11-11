# ConvertTo-StringSingleQuotedArrayLiteralTDO.ps1

#region CONVERTTO_STRINGSINGLEQUOTEDARRAYLITERALTDO ; #*------v ConvertTo-StringSingleQuotedArrayLiteralTDO v------
function ConvertTo-StringSingleQuotedArrayLiteralTDO {
    <#
    .SYNOPSIS
    ConvertTo-StringSingleQuotedArrayLiteralTDO - Convert value to a PowerShell literal enclosed in single quotes (handy for building command-line arguments)
    .NOTES
    Version     : 1.0.0
    Author: Todd Kadrie
    Website     :	http://www.toddomation.com
    Twitter     :	@tostka / http://twitter.com/tostka
    CreatedDate : 2026-11-11
    FileName    : ConvertTo-StringSingleQuotedArrayLiteralTDO.ps1
    License     : (none asserted)
    Copyright   : (none asserted)
    Github      : https://github.com/tostka/verb-io
    Tags        : Powershell,Text,Parameter,Arguments,Handling,Conversion
    AddedCredit : iTrain GmbH, info@itrain.ch
    AddedWebsite: https://github-com.translate.goog/BeatBrunner/PowerShell-Toolbox-Public/tree/main/Exchange/Oct-Win-Update-Check?_x_tr_sl=de&_x_tr_tl=fr&_x_tr_hl=en&_x_tr_pto=wapp
    AddedTwitter: 
    REVISIONS   :
    * 10:14 AM 11/11/2026 pulled ValueFromPipeline support: w PROCESS{} it returns separate 'string' s. no comma-delimitting; wo PROCESS{} it returns only the last 'string' in an array. 
    * 9:14 AM 11/11/2026 init, grabbed iTrain's simple function from their Register-ExMonitorTask.ps1, added pipline support & CBH. Ren'd Convertto-Literal -> ConvertTo-StringSingleQuotedArrayLiteralTDO (aliased the orig, and TDO variant)
    .PARAMETER Value
    Value (coerced to string) to be converted to a PowerShell literal enclosed in single quotes    
    .INPUTS
    None, does not accept pipeline inputs
    .OUTPUTS
    System.String[] emits a literal enclosed in single quotes
    .DESCRIPTION
    ConvertTo-StringSingleQuotedArrayLiteralTDO - Convert value to a PowerShell literal enclosed in single quotes (handy for building command-line arguments)
    .EXAMPLE
    PS> $Command = "& $(ConvertTo-StringSingleQuotedArrayLiteralTDO $TaskScriptPath) -Servers $(ConvertTo-StringSingleQuotedArrayLiteralTDO $Servers) -To $(ConvertTo-StringSingleQuotedArrayLiteralTDO $To) -From $(ConvertTo-StringSingleQuotedArrayLiteralTDO $From)"
    Demo building scheduled task Command parameter
    .LINK
    https://github.com/tostka/verb-io/
    .LINK
    https://github.com/BeatBrunner/PowerShell-Toolbox-Public/blob/main/Exchange/Oct-Win-Update-Check/README.en.md
    #>
    [CmdletBinding()]
    [Alias('ConvertTo-Literal','ConvertTo-LiteralTDO')]
    Param(
        [Parameter(Mandatory = $True, HelpMessage = 'Value (coerced to string) to be converted to a PowerShell literal enclosed in single quotes')]
            [string[]]$Value
    ) ;        
        ($Value | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ',' | write-output ;         
} ; 
#endregion CONVERTTO_STRINGSINGLEQUOTEDARRAYLITERALTDO ; #*------^ END ConvertTo-StringSingleQuotedArrayLiteralTDO ^------
