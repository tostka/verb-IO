# Convert-ExcelToMarkdownTable.ps1
#*------v Convert-ExcelToMarkdownTable.ps1 v------
Function Convert-ExcelToMarkdownTable {
    <#
    .SYNOPSIS
    Convert-ExcelToMarkdownTable.ps1 - Converts tab-separated Excel data from your clipboard, formats it as a Markdown table, and copies back to clipboard.
    .NOTES
    Version     : 0.0.1
    Author      : Todd Kadrie
    Website     : http://www.toddomation.com
    Twitter     : @tostka / http://twitter.com/tostka
    CreatedDate : 2021-06-21
    FileName    : Convert-ExcelToMarkdownTable.ps1
    License     : MIT License
    Copyright   : (c) 2026 Todd Kadrie
    Github      : https://github.com/tostka/verb-io
    Tags        : Powershell,Clipboard,Excel,Markdown,Input,Conversion
    REVISION
    * 2:04 PM 12/14/2026 add back ClaudeAI found bug in -rplc `n -> <br> code (never triggers, already split on `n, there won't be any to wrap); remove spurious empty alias ; init
    .DESCRIPTION
    Convert-ExcelToMarkdownTable.ps1 - Converts tab-separated Excel data from your clipboard, formats it as a Markdown table, and copies back to clipboard.
    (Gemini sourced code)
    .PARAMETER markdowntext
    Markdown-formated table to be converted into an object [-markdowntext 'title text']
    .INPUTS
    Does not accepts piped input. (reads data from clipboard)
    .OUTPUTS
    Out
    .EXAMPLE
    PS> Convert-ExcelToMarkdownTable -verbose 
    Demo default with verbose 
    .EXAMPLE
    PS> Convert-ExcelToMarkdownTable -verbose -passthru
    Demo default with Passthru, outputs solely to pipeline (doesn't write back to clipboard)
    .EXAMPLE
    PS> Convert-ExcelToMarkdownTable -verbose -NoFormat
    Demo default with NoFormat, performs no output reformatting on the resulting Markdown table text 
    .LINK
    https://github.com/tostka/verb-IO
    #>
    [CmdletBinding()]
    [alias('convertfrom-Excel2MDT','cfxl2mdt','cvxl2mdt')]    
    Param (
        [Parameter(HelpMessage="Optional passthrough, returns output to pipeline, instead of clipboard[-passthru]")]
            [switch]$Passthru,
        [Parameter(HelpMessage="Optional parameter that skips formatted output (skips default: convertFrom-MarkdownTable | convertTo-MarkdownTable -border, if available commands)[-NoFormat]")]
            [switch]$NoFormat
    ) ;
    $raw = Get-Clipboard -Raw ;
    if ([string]::IsNullOrWhiteSpace($raw)) {
        Write-Warning "Clipboard is empty." ;
        return ;
    } ;
    # Normalize line endings and remove trailing empty lines
    $raw = $raw.Replace("`r`n", "`n").TrimEnd("`r", "`n")
    # Excel wraps multi-line cells in quotes: unwrap them and convert their line breaks to <br>
    $quotedCell = '(?<![^\t\n])"([^"]*(?:""[^"]*)*)"(?![^\t\n])'
    $raw = [regex]::Replace($raw, $quotedCell, {
        param($m)
        $text = $m.Groups[1].Value
        if ($text.Contains("`n")) {
            $text.Replace('""', '"').Replace("`n", "<br>")
        } else {
            $m.Value
        }
    })

    # Split into lines and remove trailing empty line
    write-verbose "Split into lines and remove trailing empty line" ; 
    # Any newlines still left are real row breaks
    $lines = $raw -split "`n"
    $mdLines = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $lines.Count; $i++) {
        # Escape existing pipes
        $cells = ($lines[$i] -split "`t") | ForEach-Object { $_.Replace("|", "\|") }
        $mdLines.Add("| " + ($cells -join " | ") + " |")
        # Add the header separator after the first row
        if ($i -eq 0) {
            $sep = $cells | ForEach-Object { "---" }
            $mdLines.Add("| " + ($sep -join " | ") + " |")
        }
    }
    write-verbose "join lines with `r`n" ; 
    $result = $mdLines -join "`r`n" ;
    if( -not $NoFormat -AND ((get-command convertFrom-MarkdownTable) -AND (get-command convertTo-MarkdownTable))){
        write-verbose "running through: convertFrom-MarkdownTable | convertTo-MarkdownTable -border"
        $result = $result | convertFrom-MarkdownTable | convertTo-MarkdownTable -border 
    } else{}
    if($Passthru){
        write-verbose "returning output solely to pipeline (vs default clipboard + pipeline)" ; 
    }else{
        write-verbose "returning output to clipboard" ;        
        $result | Set-Clipboard ;
    } ;     
    Write-Output $result ;
}
#*------^ Convert-ExcelToMarkdownTable.ps1 ^------