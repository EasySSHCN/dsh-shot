# release.ps1 —— dsh-shot 一键双平台发布（GitHub EasySSHCN/dsh-shot + Gitee easyssh/dsh-shot）
# 用法:
#   .\release.ps1 -Version 0.1.4 [-Note "更新说明"]
# 流程:
#   1/5 版本回写 package.json + tgz 打包（npm pack 白名单）
#   2/5 git 提交 + tag + 推送 GitHub/Gitee（含 tag）
#   3/5 GitHub Release（幂等）+ tgz 附件
#   4/5 Gitee Release（幂等，含 target_commitish）+ tgz 附件
#   5/5 安装命令回显校验
# 凭据: 优先 $env:GITHUB_TOKEN / $env:GITEE_TOKEN；否则用 Windows 凭据管理器（git credential fill）。
param(
    [Parameter(Mandatory)][string]$Version,
    [string]$Note
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
function RLog($msg) { $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') [release-v$Version] $msg"; Write-Host $line; Add-Content "$root\release.log" $line -Encoding UTF8 }

# ---------- 1/5 版本回写 + 打包 ----------
Write-Host '==> 1/5 版本回写 package.json + npm pack'
$pkg = Get-Content "$root\package.json" -Raw | ConvertFrom-Json
if ($pkg.version -ne $Version) {
    $pkg.version = $Version
    ($pkg | ConvertTo-Json -Depth 10) | Set-Content "$root\package.json" -Encoding UTF8
}
$tag = "v$Version"
$tgz = "$root\dsh-shot-$Version.tgz"
if (Test-Path $tgz) { Remove-Item $tgz -Force }
Push-Location $root
try {
    npm pack --pack-destination $root 2>&1 | ForEach-Object { Write-Host "  [npm] $_" }
    if ($LASTEXITCODE -ne 0) { throw 'npm pack 失败' }
} finally { Pop-Location }
$packed = Get-ChildItem "$root\dsh-shot-*.tgz" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $packed -or $packed.Name -ne "dsh-shot-$Version.tgz") { throw "打包产物名不符: $($packed.Name)" }
$sha = (Get-FileHash $tgz -Algorithm SHA256).Hash.ToLower()
"$sha  dsh-shot-$Version.tgz" | Set-Content "$root\sha256sums.txt" -Encoding Ascii
RLog "打包完成 dsh-shot-$Version.tgz sha256=$($sha.Substring(0,12))…"

# ---------- 2/5 git 提交 + 推送双平台 ----------
Write-Host '==> 2/5 git 提交 + tag + 推送 GitHub/Gitee'
$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) { $git = Get-Item 'B:\tools\EasyRDP\vcpkg\downloads\tools\git-2.56.0.windows.4-windows\cmd\git.exe' }
$git = $git.Source
& $git -C $root add -A
& $git -C $root -c user.name='ZhenAn' -c user.email='ad@6xm.net' commit -q -m "feat: release dsh-shot v$Version"
& $git -C $root tag $tag 2>$null
if ($LASTEXITCODE -ne 0) { RLog "tag $tag 已存在（幂等跳过）" }
foreach ($remote in @('origin', 'gitee')) {
    & $git -C $root push $remote main --follow-tags 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { RLog "仓库推送 $remote 失败（稍后手动补推）" } else { RLog "仓库推送 $remote 成功" }
}

# ---------- 凭据 ----------
$ghToken = $env:GITHUB_TOKEN; $geToken = $env:GITEE_TOKEN
if (-not $ghToken) {
    $ghToken = ("url=https://github.com`n" | & $git credential fill 2>$null | Select-String '^password=').Line -replace '^password=',''
}
if (-not $geToken) {
    $geToken = ("url=https://gitee.com`n" | & $git credential fill 2>$null | Select-String '^password=').Line -replace '^password=',''
}
if (-not $ghToken) { Write-Host '  ⚠ GitHub token 缺失 → 跳过 GitHub Release' }
if (-not $geToken) { Write-Host '  ⚠ Gitee token 缺失 → 跳过 Gitee Release' }

# ---------- 3/5 GitHub Release ----------
Write-Host '==> 3/5 GitHub Release'
if ($ghToken) {
    $H = @{ Authorization = "token $ghToken"; 'User-Agent' = 'dsh-shot-release' }
    $existing = $null
    try { $existing = Invoke-RestMethod -Uri "https://api.github.com/repos/EasySSHCN/dsh-shot/releases/tags/$tag" -Headers $H } catch {}
    if ($existing) {
        RLog "GitHub Release 已存在（id=$($existing.id)），跳过创建"
    } else {
        $body = if ($Note) { $Note } else { "dsh-shot v$Version`n`n安装:`n``````dsh plugin --profile <profile> add https://github.com/EasySSHCN/dsh-shot/releases/download/$tag/dsh-shot-$Version.tgz``````" }
        $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/EasySSHCN/dsh-shot/releases' -Method Post -Headers $H -ContentType 'application/json' -Body (@{ tag_name = $tag; name = "dsh-shot $tag"; body = $body; draft = $false } | ConvertTo-Json)
        RLog "GitHub Release 创建成功（id=$($rel.id)）"
    }
    Invoke-RestMethod -Uri ("https://uploads.github.com/repos/EasySSHCN/dsh-shot/releases/$((Invoke-RestMethod -Uri "https://api.github.com/repos/EasySSHCN/dsh-shot/releases/tags/$tag" -Headers $H).id)/assets?name=dsh-shot-$Version.tgz") -Method Post -Headers $H -ContentType 'application/octet-stream' -InFile $tgz | Out-Null
    RLog 'GitHub tgz 附件上传完成'
} else { RLog 'GitHub Release 跳过（无 token）' }

# ---------- 4/5 Gitee Release ----------
Write-Host '==> 4/5 Gitee Release'
if ($geToken) {
    $gr = $null
    try { $gr = Invoke-RestMethod -Uri "https://gitee.com/api/v5/repos/easyssh/dsh-shot/releases/tags/$tag`?access_token=$geToken" } catch {}
    if (-not $gr) {
        $gbody = if ($Note) { $Note } else { "dsh-shot v$Version" }
        $gr = Invoke-RestMethod -Uri 'https://gitee.com/api/v5/repos/easyssh/dsh-shot/releases' -Method Post -Headers @{ 'Content-Type' = 'application/json' } -Body (@{ access_token = $geToken; tag_name = $tag; target_commitish = 'main'; name = "dsh-shot $tag"; body = $gbody } | ConvertTo-Json)
        RLog "Gitee Release 创建成功（id=$($gr.id)）"
    }
    curl.exe -s -X POST -F "access_token=$geToken" -F "file=@$tgz" "https://gitee.com/api/v5/repos/easyssh/dsh-shot/releases/$($gr.id)/attach_files" | Out-Null
    RLog 'Gitee tgz 附件上传完成'
} else { RLog 'Gitee Release 跳过（无 token）' }

# ---------- 5/5 校验 ----------
Write-Host '==> 5/5 发布校验'
Write-Host "安装命令:"
Write-Host "  dsh plugin --profile <profile> add https://github.com/EasySSHCN/dsh-shot/releases/download/$tag/dsh-shot-$Version.tgz"
Write-Host "  dsh plugin --profile <profile> add https://gitee.com/easyssh/dsh-shot/releases/download/$tag/dsh-shot-$Version.tgz"
RLog "发布流程完成 ✓（v$Version）"
Write-Host "`n发布完成 ✓ dsh-shot v$Version（sha256=$sha）" -ForegroundColor Green
