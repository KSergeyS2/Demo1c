Param (
    [ValidateScript({
        if(-Not ($_ | Test-Path) ){
            throw "File or folder does not exist"
        }
        if(-Not ($_ | Test-Path -PathType Leaf) ){
            throw "The Path argument must be a file. Folder paths are not allowed."
        }
        if($_ -notmatch "(\.txt)"){
            throw "The file specified in the path argument must be of type txt"
        }
        return $true 
    })]
    [Parameter(Mandatory)]
    [System.IO.FileInfo]$InboundFile,
    # [ValidateScript({
    #     if($_ | Test-Path){
    #         throw "File or folder already exists"
    #     }
    #     return $true 
    # })]
    [Parameter(Mandatory)]
    [System.IO.FileInfo]$ResultFile
)
$pattern = "^\s*(?<release>\d+).(?<subrelease>\d+).(?<version>\d+).(?<bulid>\d+)"
if($ResultFile | Test-Path){
    Remove-Item $ResultFile
}
$inbound = Get-Content $InboundFile
foreach ($line in $inbound){
    $line | Select-String -Pattern $pattern | Foreach-Object {
        $rel = $_.Matches[0].Groups['release'].Value
        $sburel = $_.Matches[0].Groups['subrelease'].Value 
        $ver = $_.Matches[0].Groups['version'].Value 
        $build = $_.Matches[0].Groups['bulid'].Value 
        "(default, branch_id, '{0}', '{1}', '{2}', '{3}', true, 0)," -f $rel, $sburel, $ver, $build | Out-File -FilePath $ResultFile -Append | Out-Null
    }
}
# $lastLine = Get-Content $ResultFile -Tail 2
# $newLastLine = $lastLine -replace ',', ';'
# (Get-Content $ResultFile) -replace $lastLine, $newLastLine