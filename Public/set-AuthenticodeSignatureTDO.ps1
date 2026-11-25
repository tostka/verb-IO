# 
#*------v Function set-AuthenticodeSignatureTDO v------
function set-AuthenticodeSignatureTDO {
    <#
    .SYNOPSIS
    set-AuthenticodeSignatureTDO - wrapper for Set-AuthenticodeSignature, adds an Authenticode signature to any file that supports Subject Interface Package (SIP). Discovers & validates usablility of installed local codesigning certificate in CU\my or LM\my
    .NOTES
    Version     : 1.0.0
    Author: Todd Kadrie
    Website     :	http://www.toddomation.com
    Twitter     :	@tostka / http://twitter.com/tostka
    CreatedDate : 2020-04-17
    FileName    : set-AuthenticodeSignatureTDO.ps1
    License     : MIT License
    Copyright   : (c) 2020 Todd Kadrie
    Github      : https://github.com/tostka/verb-io
    Tags        : Powershell,Authenticode,Signature,CodeSigning,Developoment
    REVISIONS   :
    * 9:51 AM 11/25/2026 added -Force param, and remove-authenticodesignature() fallback copy; added verbose to calls (only works with non-xml files)
    * 11:41 AM 5/5/2026 added demo for signing module code
    * 8:57 AM 8/22/2024 Make it ones fully tooled up solution for all code signing; ren to proper verb set-AuthenticodeSignatureTDO() -> set-AuthenticodeSignatureTDO set orig as alias; added call to new Test-CertificateTDO; add test Authenticode prior to signing; 
    10:45 AM 10/14/2020 added cert hunting into cert:\LocalMachine\my -codesigning as well as currentuser
    7:56 AM 6/19/2018 added -whatif & -showdebug params
    10:46 AM 1/16/2015 corrected $oReg|$oRet typo that broke status attrib
    10:20 AM 1/15/2015 rewrote into pipeline format
    9:50 AM 1/15/2015 added a $f.name echo to see if it's doing anything
    8:54 AM 1/8/2015 - added play-beep to end
    10:01 AM 12/30/2014
    .PARAMETER file
    file name(s) to appl authenticode signature into.
    .PARAMETER Force
    Force (force updates signature: removes and re-adds from scratch)[-force]
    .PARAMETER whatIf
    Whatif Flag  [-whatIf]
    .INPUTS
    Accepts piped input (computername).
    .OUTPUTS
    Outputs CustomObject to pipeline
    .DESCRIPTION
    set-AuthenticodeSignatureTDO - wrapper for Set-AuthenticodeSignature, adds an Authenticode signature to any file that supports Subject Interface Package (SIP). Discovers & validates usablility of installed local codesigning certificate in CU\my or LM\my
    .EXAMPLE
    PS> $rgxfiles='\.(CAT|MSI|JAR,OCX|PS1|PSM1|PSD1|PS1XML|PSC1|MSP|CMD|BAT|VBS)`$' ;
    PS> $files = gci c:\pathto* -recur |?{`$_.extension -match `$rgxfiles}  ;
    PS> verb-IO\set-AuthenticodeSignatureTDO -file `$files.fullname ;
    Sign signable file types extentions in checked tree
    .EXAMPLE
    PS> get-childitem *.ps1,*.psm1,*.psd1,*.psd1,*.ps1xml | Get-AuthenticodeSignature | Where {!(Test-AuthenticodeSignature $_ -Valid)} | gci | Set-AuthenticodeSignature
    Set sigs on all ps files with invalid sigs (for ps, it's: ps1, psm1, psd1, dll, exe, and ps1xml files)
    .EXAMPLE
    PS> set-AuthenticodeSignatureTDO C:\usr\work\lync\scripts\*-luser.ps1
    .EXAMPLE
    PS> get-childitem C:\usr\work\lync\scripts\*-luser.ps1 | %{set-AuthenticodeSignatureTDO $_}
    .EXAMPLE
    PS> get-childitem c:\usr\local\bin\*.ps1 | set-AuthenticodeSignatureTDO ; 
    Pipeline demo
    .EXAMPLE
    PS> $ModDirPath = "C:\sc\xopBuildLibrary" ; 
    PS> $rgxfiles='\.(CAT|MSI|JAR,OCX|PS1|PSM1|PSD1|PS1XML|PSC1|MSP|CMD|BAT|VBS)$' ;
    PS> $files = gci "$($ModDirPath)\*" -recur |?{$_.extension -match $rgxfiles} 
    PS> verb-IO\set-AuthenticodeSignatureTDO -file $files.fullname ;    
    Demo signing all suitable files in a dyn-include module. All files regarldess of location below module root.
    .EXAMPLE
    PS> $ModDirPath = "C:\sc\xopBuildLibrary" ; 
    PS> $rgxfiles='\.(CAT|MSI|JAR,OCX|PS1|PSM1|PSD1|PS1XML|PSC1|MSP|CMD|BAT|VBS)$' ;
    PS> $rgxIncludeDirs='\\(Public|Internal|Classes)\\' ;
    PS> $files = gci "$($ModDirPath)\*" -recur |?{$_.extension -match $rgxfiles} | ?{$_.fullname -notmatch $rgxIncludeDirs} ;
    PS> verb-IO\set-AuthenticodeSignatureTDO -file $files.fullname ;    
    Demo signing all suitable files in a monolithic all-in-one module (postfilter excludes include dir files encapsulated in the signed main .psm1 file)
    #>
    [CmdletBinding()]
    [Alias('sign-file')]
    Param(
        [Parameter(Mandatory = $True, ValueFromPipeline = $True, HelpMessage = 'What file(s) would you like to sign?')]
            [system.io.fileinfo[]]$file,
        [Parameter(HelpMessage="Force (force updates signature: removes and re-adds from scratch)[-force]")]
        [switch]$Force,
        [Parameter(HelpMessage = "Whatif Flag  [-whatIf]")]
            [switch] $whatIf
    ) ;
    # alt: the simplest option:
    # $cert = @(get-childitem cert:\currentuser\my -codesigning)[0] ; Set-AuthenticodeSignature -filepath c:\usr\work\ps\scripts\authenticate-profile.ps1 -Certificate $cert
    BEGIN {
        TRY {Add-Type -AssemblyName System.Security -ErrorAction Stop} CATCH {write-verbose "Add-Type already loaded (error suppress)"} ; 
        #region FUNCTIONS_INTERNAL ; #*======v FUNCTIONS_INTERNAL v======
        if(-not(get-command Test-CertificateTDO)){
            #region TEST_CERTIFICATETDO ; #*------v test-CertificateTDO v------
            function test-CertificateTDO {
                <#
                .SYNOPSIS
                test-CertificateTDO -  Tests specified certificate for certificate chain and revocation
                .NOTES
                Version     : 0.63
                Author      : Vadims Podans
                Website     : http://www.sysadmins.lv/
                Twitter     : 
                CreatedDate : 2024-08-22
                FileName    : test-CertificateTDO.ps1
                License     : (none asserted)
                Copyright   : Vadims Podans (c) 2009
                Github      : https://github.com/tostka/verb-IO
                Tags        : Powershell,FileSystem,File,Lock
                AddedCredit : Todd Kadrie
                AddedWebsite: http://www.toddomation.com
                AddedTwitter: @tostka / http://twitter.com/tostka
                REVISIONS
                * 2:29 PM 8/22/2024 fixed process looping (lacked foreach); added to verb-Network; retoololed to return a testable summary report object (summarizes Subject,Issuer,Not* dates,thumbprint,Usage (FriendlyName),isSelfSigned,Status,isValid,and the full TrustChain); 
                    added param valid on [ValidateSet, CRLMode, CRLFlag, VerificationFlags ; updated CBH; added support for .p12 files (OpenSSL pfx variant ext), rewrite to return a status object
                * 9:34 AM 8/22/2024 Vadims Podans posted poshcode.org copy from web.archive.org, grabbed 11/2016 (orig dates from 2009, undated beyond copyright line)
                .DESCRIPTION
                test-CertificateTDO -  Tests specified certificate for certificate chain and revocation status for each certificate in chain
                    exluding Root certificates
    
                    Based on Vadim Podan's 2009-era Test-Certificate function, expanded/reworked to return a testable summary report object (summarizes Subject,Issuer,NotBefore|After dates,thumbprint,Usage(FriendlyName),isSelfSigned,Status,isValid


                    ## Note:Powershell v4+ includes a native Test-Certificate cmdlet that returns a boolean, and supports -DNSName to test a given fqdn against the CN/SANs list on the certificate. 
                    Limitations of that alternate, for non-public certs, include that it lacks the ability to suppress CRL-testing to evaluate *private/internal-CA-issued certs, which lack a publcly resolvable CRL url. 
                    Those certs, will always fail the bundled Certificate Revocation List checks. 

                    This code does not have that issue: test-CertificateTDO used with -CRLMode NoCheck & -CRLFlag EntireChain validates a given internal Cert is...
                    - in daterange, 
                    - and has a locally trusted chain, 
                    ...where psv4+ test-certificate will always fail a non-CRL-accessible cert.

                    ### Examples of use of that cmdlet:
    
                    Demo 1:

                    PS C:\>Get-ChildItem -Path Cert:\localMachine\My | Test-Certificate -Policy SSL -DNSName "dns=contoso.com"

                    This example verifies each certificate in the MY store of the local machine and verifies that it is valid for SSL
                    with the DNS name specified.


                    Demo 2:

                    PS C:\>Test-Certificate –Cert cert:\currentuser\my\191c46f680f08a9e6ef3f6783140f60a979c7d3b -AllowUntrustedRoot
                    -EKU "1.3.6.1.5.5.7.3.1" –User

                    This example verifies that the provided EKU is valid for the specified certificate and its chain. Revocation
                    checking is not performed.
        
                .PARAMETER Certificate
                Specifies the certificate to test certificate chain. This parameter may accept X509Certificate, X509Certificate2 objects or physical file path. this paramter accept pipeline input
                .PARAMETER Password
                Specifies PFX file password. Password must be passed as SecureString.
                .PARAMETER CRLMode
                Sets revocation check mode. May contain on of the following values:
       
                    - Online - perform revocation check downloading CRL from CDP extension ignoring cached CRLs. Default value
                    - Offline - perform revocation check using cached CRLs if they are already downloaded
                    - NoCheck - specified certificate will not checked for revocation status (not recommended)
                .PARAMETER CRLFlag
                Sets revocation flags for chain elements. May contain one of the following values:
       
                    - ExcludeRoot - perform revocation check for each certificate in chain exluding root. Default value
                    - EntireChain - perform revocation check for each certificate in chain including root. (not recommended)
                    - EndCertificateOnly - perform revocation check for specified certificate only.
                .PARAMETER VerificationFlags
                Sets verification checks that will bypassed performed during certificate chaining engine
                check. You may specify one of the following values:
       
                - NoFlag - No flags pertaining to verification are included (default).
                - IgnoreNotTimeValid - Ignore certificates in the chain that are not valid either because they have expired or they are not yet in effect when determining certificate validity.
                - IgnoreCtlNotTimeValid - Ignore that the certificate trust list (CTL) is not valid, for reasons such as the CTL has expired, when determining certificate verification.
                - IgnoreNotTimeNested - Ignore that the CA (certificate authority) certificate and the issued certificate have validity periods that are not nested when verifying the certificate. For example, the CA cert can be valid from January 1 to December 1 and the issued certificate from January 2 to December 2, which would mean the validity periods are not nested.
                - IgnoreInvalidBasicConstraints - Ignore that the basic constraints are not valid when determining certificate verification.
                - AllowUnknownCertificateAuthority - Ignore that the chain cannot be verified due to an unknown certificate authority (CA).
                - IgnoreWrongUsage - Ignore that the certificate was not issued for the current use when determining certificate verification.
                - IgnoreInvalidName - Ignore that the certificate has an invalid name when determining certificate verification.
                - IgnoreInvalidPolicy - Ignore that the certificate has invalid policy when determining certificate verification.
                - IgnoreEndRevocationUnknown - Ignore that the end certificate (the user certificate) revocation is unknown when determining     certificate verification.
                - IgnoreCtlSignerRevocationUnknown - Ignore that the certificate trust list (CTL) signer revocation is unknown when determining certificate verification.
                - IgnoreCertificateAuthorityRevocationUnknown - Ignore that the certificate authority revocation is unknown when determining certificate verification.
                - IgnoreRootRevocationUnknown - Ignore that the root revocation is unknown when determining certificate verification.
                - AllFlags - All flags pertaining to verification are included.   
                .INPUTS
                None. Does not accepted piped input.
                .OUTPUTS
                This script return general info about certificate chain status 
                .EXAMPLE
                PS> Get-ChilItem cert:\CurrentUser\My | test-CertificateTDO -CRLMode "NoCheck"
                Will check certificate chain for each certificate in current user Personal container.
                Specifies certificates will not be checked for revocation status.
                .EXAMPLE
                PS> $output = test-CertificateTDO C:\Certs\certificate.cer -CRLFlag "EndCertificateOnly"
                Will check certificate chain for certificate that is located in C:\Certs and named
                as Certificate.cer and revocation checking will be performed for specified certificate oject
                .EXAMPLE
                PS> $output = gci Cert:\CurrentUser\My -CodeSigningCert | Test-CertificateTDO -CRLMode NoCheck -CRLFlag EntireChain -verbose ;
                Demo Self-signed codesigning tests from CU\My, skips CRL revocation checks (which self-signed wouldn't have); validates that the entire chain is trusted.
                .EXAMPLE
                PS> if( gci Cert:\CurrentUser\My -CodeSigningCert | Test-CertificateTDO -CRLMode NoCheck -CRLFlag EntireChain |  ?{$_.valid -AND $_.Usage -contains 'Code Signing'} ){
                PS>         write-host "A-OK for code signing!"
                PS> } else { write-warning 'Bad Cert for code signing!'} ; 
                Demo conditional branching on basis of output valid value.
                .LINK
                https://web.archive.org/web/20160715110022/poshcode.org/1633
                .LINK
                https://github.com/tostka/verb-io
                #>
                [CmdletBinding()]
                [Alias('rol','restart-Outlook')]
                PARAM(
                    #[Parameter(Position=0,Mandatory=$True,ValueFromPipeline=$true,ValueFromPipelineByPropertyName=$true,HelpMessage="Path to file[-path 'c:\pathto\file.txt']")]
                    #[Parameter(Mandatory = $true, ValueFromPipeline = $true, Position = 0,HelpMessage="Specifies the certificate to test certificate chain. This parameter may accept X509Certificate, X509Certificate2 objects or physical file path. this paramter accept pipeline input)"]
                    [Parameter(Position=0,Mandatory=$True,ValueFromPipeline=$true,HelpMessage="Specifies the certificate to test certificate chain. This parameter may accept X509Certificate, X509Certificate2 objects or physical file path. this paramter accepts pipeline input")]
                        $Certificate,
                    [Parameter(HelpMessage="Specifies PFX|P12 file password. Password must be passed as SecureString.")]
                        [System.Security.SecureString]$Password,
                    [Parameter(HelpMessage="Sets revocation check mode (Online|Offline|NoCheck)")]
                        [ValidateSet('Online','Offline','NoCheck')]
                        [System.Security.Cryptography.X509Certificates.X509RevocationMode]$CRLMode = "Online",
                    [Parameter(HelpMessage="Sets revocation flags for chain elements ('ExcludeRoot|EntireChain|EndCertificateOnly')")]
                        [ValidateSet('ExcludeRoot','EntireChain','EndCertificateOnly')]
                        [System.Security.Cryptography.X509Certificates.X509RevocationFlag]$CRLFlag = "ExcludeRoot",
                    [Parameter(HelpMessage="Sets verification checks that will bypassed performed during certificate chaining engine check (NoFlag|IgnoreNotTimeValid|IgnoreCtlNotTimeValid|IgnoreNotTimeNested|IgnoreInvalidBasicConstraints|AllowUnknownCertificateAuthority|IgnoreWrongUsage|IgnoreInvalidName|IgnoreInvalidPolicy|IgnoreEndRevocationUnknown|IgnoreCtlSignerRevocationUnknown|IgnoreCertificateAuthorityRevocationUnknown|IgnoreRootRevocationUnknown|AllFlags)")]
                        [validateset('NoFlag','IgnoreNotTimeValid','IgnoreCtlNotTimeValid','IgnoreNotTimeNested','IgnoreInvalidBasicConstraints','AllowUnknownCertificateAuthority','IgnoreWrongUsage','IgnoreInvalidName','IgnoreInvalidPolicy','IgnoreEndRevocationUnknown','IgnoreCtlSignerRevocationUnknown','IgnoreCertificateAuthorityRevocationUnknown','IgnoreRootRevocationUnknown','AllFlags')]
                        [System.Security.Cryptography.X509Certificates.X509VerificationFlags]$VerificationFlags = "NoFlag"
                ) ;
                BEGIN { 
                    $Verbose = ($VerbosePreference -eq 'Continue') 
                    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 ; 
                    $chain = New-Object System.Security.Cryptography.X509Certificates.X509Chain ; 
                    $chain.ChainPolicy.RevocationFlag = $CRLFlag ; 
                    $chain.ChainPolicy.RevocationMode = $CRLMode ; 
                    $chain.ChainPolicy.VerificationFlags = $VerificationFlags ; 
                    #*------v Function _getstatus_ v------
                    function _getstatus_ ($status, $chain, $cert){
                        # add a returnable output object
                        if($host.version.major -ge 3){$oReport=[ordered]@{Dummy = $null ;} }
                        else {$oReport=@{Dummy = $null ;}} ;
                        If($oReport.Contains("Dummy")){$oReport.remove("Dummy")} ;
                        $oReport.add('Subject',$cert.Subject); 
                        $oReport.add('Issuer',$cert.Issuer); 
                        $oReport.add('NotBefore',$cert.NotBefore); 
                        $oReport.add('NotAfter',$cert.NotAfter);
                        $oReport.add('Thumbprint',$cert.Thumbprint); 
                        $oReport.add('Usage',$cert.EnhancedKeyUsageList.FriendlyName) ; 
                        $oReport.add('isSelfSigned',$false) ; 
                        $oReport.add('Status',$status); 
                        $oReport.add('Valid',$false); 
                        if($cert.Issuer -eq $cert.Subject){
                            $oReport.SelfSigned = $true ;
                            write-host -foregroundcolor yellow "NOTE⚠️:Current certificate $($cert.SerialNumber) APPEARS TO BE *SELF-SIGNED* (SUBJECT==ISSUER)" ; 
                        } ; 
                        # Return the list of certificates in the chain (the root will be the last one)
                        $oReport.add('TrustChain',($chain.ChainElements | ForEach-Object {$_.Certificate})) ; 
                        write-verbose "Certificate Trust Chain`n$(($chain.ChainElements | ForEach-Object {$_.Certificate}|out-string).trim())" ; 
                        if ($status) {
                            $smsg = "Current certificate $($cert.SerialNumber) chain and revocation status is valid" ; 
                            if($CRLMode -eq 'NoCheck'){
                                $smsg += "`n(NOTE:-CRLMode:'NoCheck', no Certificate Revocation Check performed)" ; 
                            } ; 
                            write-host -foregroundcolor green $smsg;
                            $oReport.valid = $true ; 
                        } else {
                            Write-Warning "Current certificate $($cert.SerialNumber) chain is invalid due of the following errors:" ; 
                            $chain.ChainStatus | foreach-object{Write-Host $_.StatusInformation.trim() -ForegroundColor Red} ; 
                            $oReport.valid = $false ; 
                        } ; 
                        New-Object PSObject -Property $oReport | write-output ;
                    } ; 
                    #*------^ END Function _getstatus_ ^------
                } ;
                PROCESS {
                    foreach($item in $Certificate){
                        if ($item -is [System.Security.Cryptography.X509Certificates.X509Certificate2]) {
                            $status = $chain.Build($item)   ; 
                            $report = _getstatus_ $status $chain $item   ; 
                            return $report ;
                        } else {
                            if (!(Test-Path $item)) {
                                Write-Warning "Specified path is invalid" #return
                                $valid = $false ; 
                                return $false ; 
                            } else {
                                if ((Resolve-Path $item).Provider.Name -ne "FileSystem") {
                                    Write-Warning "Spicifed path is not recognized as filesystem path. Try again" ; #return   ; 
                                    return $false ; 
                                } else {
                                    $item = get-item $(Resolve-Path $item)   ; 
                                    switch -regex ($item.Extension) {
                                        "\.CER|\.DER|\.CRT" {$cert.Import($item.FullName)}  
                                        "\.PFX|\.P12" {
                                                if (!$Password) {$Password = Read-Host "Enter password for PFX file $($item)" -AsSecureString}
                                                        $cert.Import($item.FullName, $password, "UserKeySet")  ;  
                                        }  
                                        "\.P7B|\.SST" {
                                                $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2Collection ; 
                                                $cert.Import([System.IO.File]::ReadAllBytes($item.FullName))   ; 
                                        }  
                                        default {
                                            Write-Warning "Looks like your specified file is not a certificate file" #return
                                            return $false ; 
                                        }  
                                    }  
                                    $cert | foreach-object{
                                            $status = $chain.Build($_)  
                                            $report = _getstatus_ $status $chain $_   ; 
                                            return $report ;
                                    }  
                                    $cert.Reset()  
                                    $chain.Reset()  
                                } ; 
                            } ; 
                        }   ; 
                    } ;  # loop-E $Certificate
                } ;  # PROC-E
                END {} ; 
            } ; 
            #endregion TEST_CERTIFICATETDO ; #*------^ END test-CertificateTDO ^------                                    
        } ;        
       
        
        #region SIGN_XMLTDO ; #*------v sign-xmlTDO v------
        function sign-xmlTDO {
            <#
            .SYNOPSIS
            sign-xmlTDO.ps1 - Sign XML documents with PowerShell
            .NOTES
            Version     : 0.0.
            Author      : Todd Kadrie
            Website     : http://www.toddomation.com
            Twitter     : @tostka / http://twitter.com/tostka
            CreatedDate : 2026-
            FileName    : sign-xmlTDO.ps1
            License     : MIT License
            Copyright   : (non-asserted)
            Github      : https://github.com/tostka/verb-XXX
            Tags        : Powershell
            AddedCredit : Mathias R. Jessen ('IISResetMe')
            AddedWebsite: https://gist.github.com/IISResetMe/e0c20ce4fdbab7e19a75255e9d4787d1
            AddedTwitter: URL
            REVISIONS
            * 8:10 AM 10/15/2026  claude fixes:File parameterset: fixed $Cert -> $certificate (was reading an
              undefined var, relying on scope-leakage from caller); added KeyInfo/X509Data embedding
              to File parameterset (matches Xml parameterset), so file-signed xml can self-verify too ;
            ren Sign-XML -> sign-xmlTDO
            4:38 PM 10/12/2026 claude updates/fixes; adapted;
                - expanded file support via code snippet offered by Gemini srch (no source ref) ; adding to my verb-io\Set-AuthenticocdeSignatureTDO()
                - added parametersets to drive file v xml signing option
            - circa 2019 RJ gist posted code
            .DESCRIPTION
            sign-xmlTDO.ps1 - Sign XML documents with PowerShell

            Copilot-referred code from the Mathias R. Jessen ('IISResetMe')/gist on github
            .PARAMETER xml
            Xml to be signed[-Xml `$xmlObj]
            .PARAMETER XmlPath
            Path to XML file to be signed (renames original as an _unsigned.xml variant)[-XmlPath c:\pathto\file.xml]
            Signature embeds a KeyInfo/X509Data clause for the signing cert, same as the -xml parameterset,
            so the resulting signed file can be self-verified (no -Certificate required at verify time).
            .PARAMETER certificate
            Signing Certificate object to be used[-Certificate `$certobj]
            .INPUTS
            None. Does not accepted piped input.(.NET types, can add description)
            .OUTPUTS
            Returns signed
            System.String path to signed file (if -xmlPath was used), or signed [xml] object (if -xml was used)
            .EXAMPLE
            PS> write-verbose "Obtain signing certificate"
            PS> $cert = @(get-childitem cert:\currentuser\my -codesigning -ea 0 )[0] ;
            PS> write-verbose "Sign specified existing .xml file" ;
            PS> $signedfile = sign-xmlTDO -XmlPath 'C:\sc\powershell\PSScripts\build\cert\certsigningfiles-spec.xml' -certificate $cert -verbose ;
            PS> ([xml](gc 'C:\sc\powershell\PSScripts\build\cert\certsigningfiles-spec_signed.xml')).objs.outerxml ;

                <Objs Version="1.1.0.1" xmlns="http://schemas.microsoft.com/powershell/2004/04"><S>PS_Trusted_Root_Cert.cer</S><S>AaaaAaaaAA.pfx</S><Signature xmlns="http://www.w3.org/2000/09/xmldsig#"><SignedInfo><CanonicalizationMethod Al
                gorithm="http://www.w3.org/TR/2001/REC-xml-c14n-20010315" /><SignatureMethod Algorithm="http://www.w3.org/2000/09/xmldsig#rsa-sha1" /><Reference URI=""><Transforms><Transform Algorithm="http://www.w3.org/2000/09/xmldsig#enve
                loped-signature" /></Transforms><DigestMethod Algorithm="http://www.w3.org/2000/09/xmldsig#sha1" /><DigestValue>ggDD8skFKEwPNNOs2WD9JsS/MBw=</DigestValue></Reference></SignedInfo><SignatureValue>KmmgyMFOicT4FRSKDqMyAJkbkgC9n
                GLL72CWllumbL6MyxNNX9Rs3EVYE1B4+DB6grqpTjkEYvZwyp0vULuwMS8hAlm0Y6ftkoo4gLllVInVU4CNcYX9h4VSEJvEwIyrAdrSKUIlc9z6pnblxUKSHqbzLTNA8G2X979nfMpv6g0=</SignatureValue></Signature></Objs>

            Demo signing an existing .xml file with discovered sign cert, and then echo updated file to console.
            .EXAMPLE
            PS> $cert = @(get-childitem cert:\currentuser\my -codesigning -ea 0 )[0] ;
            PS> $xml = sign-xmlTDO -xml ([xml](gc 'C:\sc\powershell\PSScripts\build\cert\certsigningfiles-spec.xml')) -certificate $cert -verbose ;
            PS> $xml.Objs

                Version xmlns                                           S                                          Signature
                ------- -----                                           -                                          ---------
                1.1.0.1 http://schemas.microsoft.com/powershell/2004/04 {AA_Aaaaaaa_Aaaa_Aaaa.cer, AaaaAaaaAA.pfx} Signature

            PS> $xml.Objs.s ;

                AA_Aaaaaaa_Aaaa_Aaaa.cer
                AaaaAaaaAA.pfx

            Demo signing an xml code object, with discovered sign cert, and then echo updated xml object to console, and the .s property of the initial xml to console.

            .LINK
            https://github.com/tostka/verb-IO
            #>
            [CmdletBinding(DefaultParameterSetName='File')]
            Param(
                #[Parameter(Mandatory=$True,HelpMessage="Xml to be signed[-Xml `$xmlObj]")]
                [Parameter(ParameterSetName='Xml',Mandatory=$true,HelpMessage="Xml to be signed[-Xml `$xmlObj]")]
                    [xml]$xml,
                [Parameter(ParameterSetName='File',Mandatory = $true,Position = 0,ValueFromPipeline = $True,HelpMessage = 'Path to XML file to be signed (generates a _signe.xml variant)[-XmlPath c:\pathto\file.xml]')]
                    [AllowNull()]
                    [AllowEmptyCollection()]
                    [ValidateScript({Test-Path $_})]
                    [system.io.fileinfo[]]$XmlPath,
                [Parameter(Mandatory=$True,HelpMessage="Signing Certificate object to be used[-Certificate `$certobj]")]
                    [System.Security.Cryptography.X509Certificates.X509Certificate2]$certificate,
                [Parameter(HelpMessage = "Whatif Flag  [-whatIf]")]
                    [switch] $whatIf
            ) ;
            TRY {Add-Type -AssemblyName System.Security -ErrorAction Stop} CATCH {write-verbose "Add-Type already loaded (error suppress)"} ;
            [System.Security.Cryptography.xml.SignedXml]$signedXml = $NULL
            if ($PSCmdlet.ParameterSetName -eq 'File') {
                TRY{
                    #$SignedXmlPath = $XmlPath.fullname -replace '\.xml','_signed.xml'  -replace '\.psxml','_signed.psxml' ;
                    $UnSignedXmlPath = $XmlPath.fullname -replace '\.xml','_unsigned.xml'  -replace '\.psxml','_unsigned.psxml' ;
                    # Extract the private key for signing
                    $PrivateKey = $certificate.PrivateKey
                    # Load the XML Document
                    $XmlDoc = New-Object System.Xml.XmlDocument
                    $XmlDoc.PreserveWhitespace = $true  # Crucial for maintaining XML structure integrity
                    $XmlDoc.Load($XmlPath)
                    write-verbose "Renaming the original file:`n" ;
                    $pltRnFile = @{
                        path = $Xmlpath.FullName ;
                        NewName = $UnSignedXmlPath ;
                        Force = $true ;
                        ErrorAction = 'STOP'
                        Verbose = $($VerbosePreference -eq 'Continue') ;
                        whatif = $($whatif) ; 
                    } ;
                    if(test-path $pltRnFile.newname -PathType Leaf){
                        write-host -foregroundcolor yellow "conflicting backup file: renaming as BU:" ;
                        get-childitem -path $pltRnFile.newname  | %{
                            $thisrn = $_ ;                            
                            if($cnflct = get-childitem $($thisrn.fullname -replace $thisrn.extension,"$($thisRn.extension)_BU") -ea 0){
                                write-host -foregroundcolor yellow "pre-existing conflicting _BU file found: Removing to permit new backup" ; 
                                $cnflct | remove-item -force -verbose -WhatIf:$($whatif) ; 
                            }
                            rename-item -path $thisrn.fullname -NewName $($thisrn.name -replace $thisrn.extension,"$($thisRn.extension)_BU") -verbose -force -whatif:$($whatif) ;
                        } ;
                    } ;
                    write-host -foregroundcolor yellow "rename-item w`n$(($pltRnFile|out-string).trim())" ;
                    rename-item @pltRnFile
                    # Initialize the SignedXml object
                    $SignedXml = New-Object System.Security.Cryptography.Xml.SignedXml -ArgumentList $XmlDoc
                    $SignedXml.SigningKey = $PrivateKey
                    # Embed the signing cert's public key/X509Data in KeyInfo, so the signed file can
                    # self-verify (matches the 'Xml' parameterset's behavior; no -Certificate needed at
                    # Test-XmlSignatureTDO time, though one can still be passed to force verification
                    # against a specific trusted cert instead of whatever's embedded in the file)
                    $keyInfo = New-Object System.Security.Cryptography.Xml.KeyInfo
                    $keyInfo.AddClause((New-Object System.Security.Cryptography.Xml.KeyInfoX509Data -ArgumentList $certificate))
                    $SignedXml.KeyInfo = $keyInfo
                    # Create a Reference to sign the entire document
                    $Reference = New-Object System.Security.Cryptography.Xml.Reference
                    $Reference.Uri = "" # An empty string indicates the entire document
                    # Add an enveloped transform so the signature isn't broken when added to the XML
                    $Transform = New-Object System.Security.Cryptography.Xml.XmlDsigEnvelopedSignatureTransform
                    $Reference.AddTransform($Transform)
                    $SignedXml.AddReference($Reference)
                    # Compute the digital signature
                    $SignedXml.ComputeSignature()
                    # Get the XML representation of the signature and append it to the document root
                    $XmlSignature = $SignedXml.GetXml()
                    $XmlDoc.DocumentElement.AppendChild($XmlDoc.ImportNode($XmlSignature, $true)) | Out-Null
                    # Save the newly signed XML document
                    if(-not $whatif){
                        #$XmlDoc.Save($SignedXmlPath)
                        $XmlDoc.Save($XmlPath.fullname)
                    }else{
                        write-host -foregroundcolor yellow "-whatif:skipping update to xml doc" ; 
                    }
                    #write-host -foregroundcolor yellow "Created revised signed variant file:`n$($SignedXmlPath)`n(returned updated file path to pipeline)" ;
                    $smsg = "Signed xml written to source file name:" ;
                    $smsg += "`n$($XmlPath)" ;
                    $smsg += "`nOriginal file backed up to:`n$($UnSignedXmlPath )" ;
                    write-host -foregroundcolor yellow $smsg ;
                    $XmlPath.fullname | write-output  ;
                } CATCH {$ErrTrapd=$Error[0] ;
                    write-host -foregroundcolor gray "TargetCatch:} CATCH [$($ErrTrapd.Exception.GetType().FullName)] {"  ;
                    $smsg = "`n$(($ErrTrapd | fl * -Force|out-string).trim())" ;
                    write-warning "$((get-date).ToString('HH:mm:ss')):$($smsg)" ;
                } ;
            }elseif ($PSCmdlet.ParameterSetName -eq 'Xml') {
                TRY{
                    $signedXml = New-Object System.Security.Cryptography.Xml.SignedXml -ArgumentList $xml
                    $signedXml.SigningKey = $certificate.PrivateKey
                    $keyInfo = New-Object System.Security.Cryptography.Xml.KeyInfo
                    $keyInfo.AddClause((New-Object System.Security.Cryptography.Xml.KeyInfoX509Data -ArgumentList $certificate))
                    $signedXml.KeyInfo = $keyInfo

                    $Reference = New-Object System.Security.Cryptography.Xml.Reference
                    $Reference.Uri = ""

                    $env = New-Object System.Security.Cryptography.Xml.XmlDsigEnvelopedSignatureTransform

                    $Reference.AddTransform($env);
                    $signedXml.AddReference($Reference)
                    $signedXml.ComputeSignature()

                    [System.Xml.XmlElement]$xmlSignature = $signedXml.GetXml()
                    #Add signature to end of xml file
                    [void]$xml.DocumentElement.AppendChild($xml.ImportNode($xmlSignature, $true))

                    if ($xml.FirstChild -is [system.xml.XmlDeclaration]) {
                        [void]$xml.RemoveChild($xml.FirstChild) ;
                    }
                    $xml | write-output  ;
                    write-host -foregroundcolor yellow "(returned signed updated xml to pipeline)" ;
                    } CATCH {$ErrTrapd=$Error[0] ;
                    write-host -foregroundcolor gray "TargetCatch:} CATCH [$($ErrTrapd.Exception.GetType().FullName)] {"  ;
                    $smsg = "`n$(($ErrTrapd | fl * -Force|out-string).trim())" ;
                    write-warning "$((get-date).ToString('HH:mm:ss')):$($smsg)" ;
                } ;
            }else{
                write-warning "Unresolved parameter set!" ;
            }

        } ;
        #endregion SIGN_XMLTDO ; #*------^ END sign-xmlTDO ^------

        #region TEST_XMLSIGNATURETDO ; #*------v Test-XmlSignatureTDO v------
        if(-not(get-command Test-XmlSignatureTDO -ea 0)){
            function Test-XmlSignatureTDO {
                <#                                                                                                                                                                                                                                                <#
                .SYNOPSIS
                Test-XmlSignatureTDO.ps1 - Verify the digital signature on an XML document signed via sign-xmlTDO
                .NOTES
                Version     : 0.0.
                Author      : Todd Kadrie
                Website     : http://www.toddomation.com
                Twitter     : @tostka / http://twitter.com/tostka
                CreatedDate : 2026-
                FileName    : Test-XmlSignatureTDO.ps1
                License     : MIT License
                Copyright   : (non-asserted)
                Github      : https://github.com/tostka/verb-io
                Tags        : Powershell
                REVISIONS
                * 3:08 PM 11/4/2026 rev'd to trap non-signed and return $false, vs throw error
                * 8:10 AM 10/15/2026 claude fixes:sign-xmlTDO's File parameterset now embeds KeyInfo/X509Data too (was
                  SigningKey-only), so both parametersets self-verify; -Certificate is now optional in both
                  cases - updated docs below accordingly ;
                  ren Verify-XmlSignature -> Test-XmlSignatureTDO
                4:38 PM 10/12/2026 claude updates/fixes; initial build, paired to sign-xmlTDO() in same module
                .DESCRIPTION
                Test-XmlSignatureTDO.ps1 - Verify the digital signature on an XML document signed via sign-xmlTDO

                Both of sign-xmlTDO's parametersets ('File' and 'Xml') embed a KeyInfoX509Data clause (the
                signing cert's public key) into the resulting <Signature> block, so either variant can
                self-verify here with no -Certificate needed; CheckSignature() pulls the public key out of
                the embedded KeyInfo. You can still pass -Certificate to force verification against a
                specific trusted cert instead of whatever's embedded in the file/xml.
                .PARAMETER xml
                Previously-signed Xml to be verified[-Xml `$xmlObj]
                .PARAMETER XmlPath
                Path to previously-signed XML file to be verified[-XmlPath c:\pathto\file.xml]
                .PARAMETER certificate
                (optional) Certificate to verify signature against (public key alone is sufficient)[-Certificate `$certobj]
                Optional for xml signed via either of sign-xmlTDO's parametersets, since both now embed
                KeyInfo/X509Data; omit to self-verify, or pass a specific cert to verify against that instead
                of whatever's embedded in the file/xml.
                .PARAMETER ValidateCertificateChain
                Switch: in addition to the cryptographic signature match, also validate the -Certificate's
                chain of trust (revocation/trusted root etc)[-ValidateCertificateChain]
                Only applies when -Certificate is specified; defaults off (signature-only check), as self-signed
                or otherwise untrusted-chain code-signing certs are a common/expected use case here.
                .INPUTS
                None. Does not accepted piped input.(.NET types, can add description)
                .OUTPUTS
                System.Boolean
                Returns $true if the signature is valid, $false if invalid.
                .EXAMPLE
                PS> $valid = Test-XmlSignatureTDO -XmlPath 'C:\sc\powershell\PSScripts\build\cert\certsigningfiles-spec.xml' -verbose ;
                PS> $valid ;

                Demo self-verifying a file-signed xml (embedded KeyInfo/X509Data) with no -Certificate specified.
                .EXAMPLE
                PS> $xml = [xml](gc 'C:\sc\powershell\PSScripts\build\cert\certsigningfiles-spec.xml') ;
                PS> $valid = Test-XmlSignatureTDO -xml $xml -verbose ;
                PS> $valid ;

                Demo self-verifying an xml-object-signed xml (embedded KeyInfo/X509Data) with no -Certificate specified.
                .LINK
                https://github.com/tostka/verb-XXX
                .LINK
                https://github.com/tostka/powershellbb/
                #>
                [CmdletBinding(DefaultParameterSetName='File')]
                Param(
                    [Parameter(ParameterSetName='Xml',Mandatory=$true,HelpMessage="Previously-signed Xml to be verified[-Xml `$xmlObj]")]
                        [xml]$xml,
                    [Parameter(ParameterSetName='File',Mandatory=$true,Position=0,ValueFromPipeline=$True,HelpMessage='Path to previously-signed XML file to be verified[-XmlPath c:\pathto\file.xml]')]
                        [AllowNull()]
                        [AllowEmptyCollection()]
                        [ValidateScript({Test-Path $_})]
                        [system.io.fileinfo[]]$XmlPath,
                    [Parameter(Mandatory=$false,HelpMessage="(optional) Certificate to verify signature against[-Certificate `$certobj]")]
                        [System.Security.Cryptography.X509Certificates.X509Certificate2]$certificate,
                    [Parameter(Mandatory=$false,HelpMessage="Switch: also validate -Certificate's chain of trust[-ValidateCertificateChain]")]
                        [switch]$ValidateCertificateChain
                ) ;
                TRY {Add-Type -AssemblyName System.Security -ErrorAction Stop} CATCH {write-verbose "Add-Type already loaded (error suppress)"} ;

                [boolean]$isValid = $false ;
                TRY {
                    # --- resolve the XmlDocument to check, from whichever parameterset was used ---
                    if ($PSCmdlet.ParameterSetName -eq 'File') {
                        write-verbose "Loading XmlDocument from:`n$($XmlPath.FullName)" ;
                        $XmlDoc = New-Object System.Xml.XmlDocument
                        $XmlDoc.PreserveWhitespace = $true  # match sign-xmlTDO's load behavior, so c14n digest lines up
                        $XmlDoc.Load($XmlPath.FullName)
                    } else {
                        # 'Xml' parameterset: caller already supplied a loaded [xml] doc
                        $XmlDoc = $xml
                    }

                    # --- locate the ds:Signature node appended by sign-xmlTDO ---
                    $SignatureNodes = $XmlDoc.GetElementsByTagName('Signature','http://www.w3.org/2000/09/xmldsig#') ;
                    if (-not $SignatureNodes -or $SignatureNodes.Count -eq 0) {
                        #Throw "No <Signature> element (http://www.w3.org/2000/09/xmldsig# namespace) found in specified xml - nothing to verify" ;
                        write-verbose "No <Signature> element (http://www.w3.org/2000/09/xmldsig# namespace) found in specified xml - nothing to verify" ;
                        $false | write-output ;
                    } else {
                        if ($SignatureNodes.Count -gt 1) {
                            write-warning "Multiple <Signature> elements found ($($SignatureNodes.Count)); verifying only the first" ;
                        } ;

                        # --- load it into a SignedXml for verification ---
                        $SignedXml = New-Object System.Security.Cryptography.Xml.SignedXml -ArgumentList $XmlDoc
                        $SignedXml.LoadXml([System.Xml.XmlElement]$SignatureNodes[0])

                        if ($certificate) {
                            # explicit cert supplied: verifySignatureOnly = -not $ValidateCertificateChain
                            # (ie by default skip chain/trust/revocation checks - just confirm the math; many
                            # code-signing certs here are self-signed and would otherwise always fail chain validation)
                            $VerifySignatureOnly = -not $ValidateCertificateChain.IsPresent ;
                            write-verbose "Verifying signature against supplied -Certificate (Thumbprint:$($certificate.Thumbprint)); VerifySignatureOnly:$($VerifySignatureOnly)" ;
                            $isValid = $SignedXml.CheckSignature($certificate, $VerifySignatureOnly)
                        } else {
                            # no cert supplied: rely on embedded KeyInfo (eg the 'Xml' parameterset's KeyInfoX509Data)
                            write-verbose "No -Certificate supplied; verifying against embedded KeyInfo (if any)" ;
                            $isValid = $SignedXml.CheckSignature()
                        } ;

                        if ($isValid) {
                            write-host -foregroundcolor green "Signature VALID" ;
                        } else {
                            write-host -foregroundcolor red "Signature INVALID" ;
                        } ;
                        $isValid | write-output ;
                    } ; 
                } CATCH [System.Management.Automation.RuntimeException] {
                    $ErrTrapd=$Error[0] ;
                    if($ErrTrapd.Exception -match 'No\s<Signature>\selement\s\(http://www\.w3\.org/2000/09/xmldsig#\snamespace\)\sfound\sin\sspecified\sxml\s-\snothing\sto\sverify'){
                        write-verbose "No <Signature> element (http://www.w3.org/2000/09/xmldsig# namespace) found in specified xml - nothing to verify" ; 
                        $false | write-output ;
                    }else{
                        throw $ErrTrapd
                    }
                } CATCH {
                    $ErrTrapd=$Error[0] ;
                    write-host -foregroundcolor gray "TargetCatch:} CATCH [$($ErrTrapd.Exception.GetType().FullName)] {"  ;
                    $smsg = "`n$(($ErrTrapd | fl * -Force|out-string).trim())" ;
                    write-warning "$((get-date).ToString('HH:mm:ss')):$($smsg)" ;
                    $false | write-output ;
                } ;
            }
        }
        #endregion TEST_XMLSIGNATURETDO ; #*------^ END Test-XmlSignatureTDO ^------

        #region REMOVE_AUTHENTICODESIGNATURE ; #*------v Remove-AuthenticodeSignature v------
        if(-not(get-command Remove-AuthenticodeSignature -ea 0)){
            function Remove-AuthenticodeSignature {
                <#
                .SYNOPSIS
                Remove-AuthenticodeSignature - removes an Authenticode signature from any file that supports Subject Interface Package (SIP).
                .NOTES
                Version     : 1.0.0
                Author: Todd Kadrie
                Website     :	https://www.toddomation.com
                Twitter     :	@tostka / http://twitter.com/tostka
                CreatedDate : 2020-04-17
                FileName    : Remove-AuthenticodeSignature.ps1
                License     : MIT License
                Copyright   : (c) 2022 Todd Kadrie
                Github      : https://github.com/tostka
                Tags        : Powershell,Certificate,Developoment
                AddedCredit : Adrian Rodriguez
                AddedWebsite:	https://psrdrgz.github.io/RemoveAuthenticodeSignature/
                AddedTwitter:	@psrdgz
                REVISIONS   :
                * 9:35 AM 11/25/2026 added regions
                * 10:39 AM 5/13/2022 removed 'requires -modules', to fix nesting limit error loading verb-io
                * 9:56 AM 5/12/2022 add: incrementing counter
                * 4:54 PM 5/3/2022 init vers
                .PARAMETER Path
                file name(s) to appl authenticode signature into.
                .INPUTS
                system.io.fileinfo[]
                .DESCRIPTION
                Remove-AuthenticodeSignature - removes an Authenticode signature from any file that supports Subject Interface Package (SIP).
                .EXAMPLE
                  get-childitem *.ps1,*.psm1,*.psd1,*.psd1,*.ps1xml | Get-AuthenticodeSignature | ? {($_.status -eq 'Valid')} | remove-AuthenticodeSignature
                  Remove sigs on all ps files with valid sigs (for ps, it's: ps1, psm1, psd1, dll, exe, and ps1xml files)
                .EXAMPLE
                Remove-AuthenticodeSignature C:\usr\work\lync\scripts\enable-luser.ps1
                Parameter removal
                .EXAMPLE
                get-childitem c:\usr\local\bin\*.ps1 | Remove-AuthenticodeSignature
                Pipeline example
                #>
                [CmdletBinding()]
                ###[Alias('Alias','Alias2')]
                Param(
                    [Parameter(Mandatory = $False,Position = 0,ValueFromPipeline = $True,ValueFromPipelineByPropertyName = $True, HelpMessage = 'Files to have signature removed [-file c:\pathto\script.ps1]')]
                    [Alias('PsPath','File')]
                    [system.io.fileinfo[]]$Path,
                    [Parameter(HelpMessage = "Whatif Flag  [-whatIf]")]
                    [switch] $whatIf
                ) ;
                BEGIN {
                    $rgxSignFiles='\.(CAT|MSI|JAR,OCX|PS1|PSM1|PSD1|PS1XML|PSC1|MSP|CMD|BAT|VBS)$' ;
                    $rgxSigStart = '^#\sSIG\s#\sBegin\ssignature\sblock' ;
                    $rgxSigEnd = '^#\sSIG\s#\sEnd\ssignature\sblock' ;
                    $verbose = ($VerbosePreference -eq "Continue") ;
                } ;
                PROCESS {
                    $ttl = ($Path|measure).count ; $proc=0 ; 
                    $Path | ForEach-Object -Process {
                        $proc++ ; 
                        $Item = $_ ; 
			            If($Item.Extension -match $rgxSignFiles){
                            # sls for sig marker, (plan to dump large numbers at it from modules, to strip sigs, when rebuilding into monolithic .psm1s)
                            if(select-string -Path  $Item -Pattern $rgxSigStart){
                                $smsg = "(($($proc)/$($ttl)):Remove-Sig:$($Item.FullName))" ;
                                if($verbose){ if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level Info }
                                else{ write-host -foregroundcolor green "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ; } ;

                                Try{
                                    $rawSourceLines = get-content -path $Item.FullName -ErrorAction Stop ;
                                    $SrcLineTtl = ($rawSourceLines | Measure-Object).count ;
                                    $sigOpenLn = ($rawSourceLines | select-string -Pattern $rgxSigStart).linenumber ;
                                    $sigCloseLn = ($rawSourceLines | select-string -Pattern $rgxSigEnd).linenumber ;
                                    if(!$sigOpenLn){$sigCloseLn = 0 } ;
                                    $updatedContent = @() ; $DropContent=@() ;
                                    $updatedContent = $rawSourceLines[0..($sigOpenLn-2)] |out-string ;
                                    #$DropContent = $rawsourcelines[$sigOpenLn..$sigCloseLn] |out-string ;

                                    if(get-command set-ContentFixEncoding){
                                        $pltSCFE=[ordered]@{  Path =$Item.FullName  ;  Value = $updatedContent ;  verbose =$($verbose) ;  errorAction = 'STOP' ;  whatif=$($whatif) } ; 
                                        $smsg = "($($proc)/$($ttl)):Set-ContentFixEncoding  w`n$(($pltSCFE|out-string).trim())" ; 
                                        if($verbose){ if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level Info }
                                        else{ write-verbose "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ; } ;
                                        Set-ContentFixEncoding @pltSCFE ; 
                                    } else { 
                                        # encoding mgmt/coerce
                                        $enc=$null ; $enc=get-FileEncoding -path $Item.FullName ;
                                        if($enc -eq 'ASCII') {
                                            $enc = 'UTF8' ;
                                            $smsg = "(($($proc)/$($ttl)):ASCI encoding detected, converting to UTF8)" ;
                                            if($verbose){ if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level Info }
                                            else{ write-verbose "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ; } ;
                                        } ; # force damaged/ascii to UTF8
                                        $pltSetCon=[ordered]@{ Path=$Item.FullName ; whatif=$($whatif) ;  } ;
                                        if($enc){$pltSetCon.add('encoding',$enc) } ;
                                        Set-Content @pltSetCon -Value $updatedContent ;
                                    } ; 
                                }Catch{
                                    #Write-Error -Message $_.Exception.Message ;
                                    $ErrTrapd=$Error[0] ;
                                    $smsg = "$('*'*5)`nFailed processing $($ErrTrapd.Exception.ItemName). `nError Message: $($ErrTrapd.Exception.Message)`nError Details: `n$(($ErrTrapd|out-string).trim())`n$('-'*5)" ;
                                    if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level WARN } #Error|Warn|Debug 
                                    else{ write-warning "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ;
                                    #-=-record a STATUSWARN=-=-=-=-=-=-=
                                    $statusdelta = ";WARN"; # CHANGE|INCOMPLETE|ERROR|WARN|FAIL ;
                                    if(gv passstatus -scope Script -ea 0){$script:PassStatus += $statusdelta } ;
                                    if(gv -Name PassStatus_$($tenorg) -scope Script -ea 0){set-Variable -Name PassStatus_$($tenorg) -scope Script -Value ((get-Variable -Name PassStatus_$($tenorg)).value + $statusdelta)} ; 
                                    Break #Opts: STOP(debug)|EXIT(close)|CONTINUE(move on in loop cycle)|BREAK(exit loop iteration)|THROW $_/'CustomMsg'(end script with Err output)
                                } ;
                            } else { 
                                $smsg = "(($($proc)/$($ttl)):$($item):has no existing Authenticode signature)" ; 
                                if($verbose){ if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level Info }
                                else{ write-verbose "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ; } ;
                            };
                        } ;
                    } # loop-E
                } # Proc-E
            } ;
        }
        #endregion REMOVE_AUTHENTICODESIGNATURE ; #*------^ END Remove-AuthenticodeSignature ^------

        #endregion FUNCTIONS_INTERNAL ; #*======^ END FUNCTIONS_INTERNAL ^====== 

        $error.clear() ;
        TRY {
            if($cert = @(get-childitem cert:\currentuser\my -codesigning -ea 0 )[0]){
                write-verbose "found matching -codesigning CU\My cert:`n$(($cert|out-string).trim())" ; 
            } elseif($cert = @(get-childitem cert:\LocalMachine\my -codesigning -ea 0 )[0]){
                write-verbose "found -codesigning  matching LM\My cert:`n$(($cert|out-string).trim())" ; 
            } else { 
                throw "Unable to locate a Signing Cert in either`ncert:\currentuser\my -codesigning`nor cert:\LocalMachine\my -codesigning. ABORTING!" ; 
            } 
            # if( gci Cert:\CurrentUser\My -CodeSigningCert | Test-CertificateTDO -CRLMode NoCheck -CRLFlag EntireChain |  ?{$_.valid -AND $_.Usage -contains 'Code Signing'} ){
            # Signing cert currently used is a locally-signed private cert, which won't pass public CRL checks, so we suppress the CRL check, but have the full chain validated
            $pltTCT=[ordered]@{
                Certificate = $cert ;
                CRLMode = 'NoCheck' ;
                CRLFlag = 'EntireChain' ;
            } ;
            $smsg = "test-CertificateTDO w`n$(($pltTCT|out-string).trim())" ; 
            write-verbose $smsg ; 
            if($bRet = test-CertificateTDO @pltTCT |  ?{$_.valid -AND $_.Usage -contains 'Code Signing'} ){
                write-verbose "Certificate...`n`n$(($bret.TrustChain | %{$_| ft -a subject,notbefore,notafter,issuer}|out-string).trim())`n`n... is valid for CodeSigning" ; 
            } else { 
                $smsg = "Unable to locate a usable -codesigning certificate in either CU\My or LM\My! ABORTING!" ; 
                write-warning $smsg ; 
                throw $smsg ;
                break ; 
            } ; 
        } CATCH {
            Write-Warning "$(get-date -format 'HH:mm:ss'): Failed processing $($_.Exception.ItemName). `nError Message: $($_.Exception.Message)`nError Details: $($_)" ;
            Exit #Opts: STOP(debug)|EXIT(close)|CONTINUE(move on in loop cycle)|BREAK(exit loop iteration)|THROW $_/'CustomMsg'(end script with Err output)
        } ; 

        # check if using Pipeline input or explicit params:
        if ($rPSCmdlet.MyInvocation.ExpectingInput) {
            $smsg = "Data received from pipeline input: '$($InputObject)'" ;
            if($verbose){if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level VERBOSE } 
            else{ write-verbose "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ; } ; 
        } else {
            # doesn't actually return an obj in the echo
            #$smsg = "Data received from parameter input: '$($InputObject)'" ;
            #if($verbose){if ($logging) { Write-Log -LogContent $smsg -Path $logfile -useHost -Level VERBOSE } 
            #else{ write-verbose "$((get-date).ToString('HH:mm:ss')):$($smsg)" } ; } ; 
        } ;
    }  # BEG-E
    PROCESS {
        foreach ($f in $file) {
            #$continue = $true
            $oRet = $null ; 
            TRY {
                #if($file.Extension -match '\.(xml|psxml'){
                if($f.Extension -match '\.(xml|psxml)'){
                    write-host ".xml file detected: Not supported by set|get-AuthenticodeSignature, requires different signature approach: using verb-io\sign-xmlTDO() & Test-XmlSignatureTDO" ; 
                    if (-not ((Test-XmlSignatureTDO -XmlPath $f.fullname -Verbose:($VerbosePreference -eq 'Continue') ).status -eq 'Valid') ){
                        #$oRet = Set-AuthenticodeSignature -filepath $f -Certificate $cert -whatif:$($whatif) ;
                        # $signedfile = sign-xmlTDO -XmlPath 'C:\sc\powershell\PSScripts\build\cert\certsigningfiles-spec.xml' -certificate $cert -verbose ;
                        $oRet = sign-xmlTDO -XmlPath $f -Certificate $cert -whatif:$($whatif) -Verbose:($VerbosePreference -eq 'Continue') ;
                    }else{
                        write-host "($($f.fullname) has a valid existing AuthenticodeSignature, skipping)" ; 
                    } ; 
                }else{
                    if($force){
                        $smsg = "-force: removing and re-adding signgure, if present" ; 
                        write-WARNING "$((get-date).ToString('HH:mm:ss')):$($smsg)" ; 
                        #Get-AuthenticodeSignature -FilePath $f -Verbose:($VerbosePreference -eq 'Continue')| ? {($_.status -eq 'Valid')} | remove-AuthenticodeSignature -Verbose:($VerbosePreference -eq 'Continue') ; 
                        remove-AuthenticodeSignature -Path $f -Verbose:($VerbosePreference -eq 'Continue') ;  
                    }
                    if (-not ((Get-AuthenticodeSignature -FilePath $f.fullname -Verbose:($VerbosePreference -eq 'Continue')).status -eq 'Valid') ){
                        $oRet = Set-AuthenticodeSignature -filepath $f -Certificate $cert -whatif:$($whatif) -Verbose:($VerbosePreference -eq 'Continue') ;
                    }else{
                        write-host "($($f.fullname) has a valid existing AuthenticodeSignature, skipping)" ; 
                    } ; 
                }
            }CATCH {
                Write "$((get-date).ToString('HH:mm:ss')): Error Details: $($_)"
            } # try/cat-E
            if ($oRet) {
                #write-verbose "returning updated Sig to pipeline" ; 
                #Write-Output $oRet
                write-host "`n$(($oRet|ft -a |out-string).trim())" ; 
            } 
        } # loop-E
    } # Proc-E
} #*------^ END Function set-AuthenticodeSignatureTDO ^------
