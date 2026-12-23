param([ValidateSet('Install','Check','Run','Remove','Daily','Test')][string]$Mode='Check')
$ErrorActionPreference='Stop'
function Decide($names,$buttons,$stage) {
    $daily=($names -contains 'Buddy加油站') -and ($names -match '每日可领') -and ($names -match '积分')
    if ($daily -and ($names -contains '今日已领取')) { return 'Done' }
    if ($stage -gt 0 -and ($names -contains '领取成功') -and ($names -match '加油站|今日签到|今日礼包')) { return 'Success' }
    if ($stage -eq 1 -and ($buttons -contains '领取今日礼包') -and ($names -match '今日签到|Buddy加油站')) {return 'Gift'}
    if ($stage -eq 0 -and $daily -and ($buttons -contains '立即领取')) {return 'Claim'}
    return 'Wait'
}
if ($Mode -eq 'Test') {
    $a=@('Buddy加油站','每日可领100积分')
    $cases=@(
        @($a,'立即领取',0,'Claim'),
        @(($a+'今日已领取'),'立即领取',0,'Done'),
        @('去邀约','立即领取',0,'Wait'),
        @($a,'购买积分',0,'Wait'),
        @($a,'立即领取',1,'Wait'),
        @('今日签到','领取今日礼包',1,'Gift'),
        @('今日签到','领取今日礼包',2,'Wait'),
        @(($a+'领取成功'),'',1,'Success'),
        @('领取成功','',1,'Wait'),
        @('Buddy加油站','立即领取',0,'Wait')
    )
    foreach($t in $cases){if((Decide $t[0] $t[1] $t[2]) -ne $t[3]){throw "Failed $t"}}
    Write-Host '10 tests passed'; return
}
$base=Join-Path $env:LOCALAPPDATA 'BuddyDaily'
$scriptFile=Join-Path $base 'BuddyDaily.ps1'
$config=Join-Path $base 'app.txt'
$log=Join-Path $base 'status.log'
$user=[Security.Principal.WindowsIdentity]::GetCurrent()
$task='BuddyDaily-'+$user.User.Value
function Report($message){
    Write-Host $message
    if(Test-Path -LiteralPath $base){Add-Content -LiteralPath $log -Encoding UTF8 -Value ("$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $message")}
}
function Client {
    Get-Process -Name WorkBuddy -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowHandle -ne 0 -and $_.Path} | Select-Object -First 1
}
if($Mode -eq 'Remove'){
    if(Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue){
        Unregister-ScheduledTask -TaskName $task -Confirm:$false
    }
    foreach($file in @($scriptFile,$config)){
        if(Test-Path -LiteralPath $file){Remove-Item -LiteralPath $file}
    }
    Write-Host "已停用。日志保留在 $log";return
}
if($Mode -eq 'Install'){
    $p=Client
    if(!$p){throw '请打开 WorkBuddy 主窗口并登录，再安装。'}
    Write-Host "每天 09:00 为运行时登录的账号领取。客户端路径为 $($p.Path)"
    if((Read-Host '确认路径正确后输入 Y 安装') -ne 'Y'){return}
    New-Item -Path $base -ItemType Directory -Force | Out-Null
    Copy-Item -LiteralPath $PSCommandPath -Destination $scriptFile -Force
    Set-Content -LiteralPath $config -Value $p.Path -Encoding UTF8
    $exe=Join-Path $PSHOME 'powershell.exe'
    $action=New-ScheduledTaskAction -Execute $exe -Argument ('-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'+$scriptFile+'" -Mode Daily')
    $trigger=New-ScheduledTaskTrigger -Daily -At '09:00'
    $principal=New-ScheduledTaskPrincipal -UserId $user.Name -LogonType Interactive -RunLevel Limited
    $settings=New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 3)
    Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
    $next=(Get-ScheduledTaskInfo -TaskName $task).NextRunTime
    Report "安装完成。下次运行 $next";return
}
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
function Observe($root){
    $all=$root.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)
    foreach($e in $all){
        try{
            $c=$e.Current
            if($c.IsOffscreen){continue}
            if($c.ControlType -notin @([System.Windows.Automation.ControlType]::Button,[System.Windows.Automation.ControlType]::Text,[System.Windows.Automation.ControlType]::Group,[System.Windows.Automation.ControlType]::Header)){continue}
            $n=$c.Name -replace '\s',''
            if($n.Length -gt 120 -or $n -notmatch '加油站|每日可领|积分|立即领取|今日已领取|领取成功|今日签到|领取今日礼包'){continue}
            [pscustomobject]@{Name=$n;Button=($c.ControlType -eq [System.Windows.Automation.ControlType]::Button -and $c.IsEnabled);Element=$e}
        }catch [System.Windows.Automation.ElementNotAvailableException]{continue}
    }
}
function Scope($item,$kind){
    $parent=$item.Element
    for($i=0;$i -lt 5;$i++){
        $parent=[System.Windows.Automation.TreeWalker]::ControlViewWalker.GetParent($parent)
        if(!$parent -or $parent.Current.ControlType -eq [System.Windows.Automation.ControlType]::Window){break}
        $list=@(Observe $parent)
        if($list.Count -gt 18){break}
        if($kind -eq 'Claim' -and (Decide $list.Name '立即领取' 0) -eq 'Claim'){return $true}
        if($kind -eq 'Gift' -and ($list.Name -match '今日签到|Buddy加油站')){return $true}
    }
    return $false
}
function RunBuddy {
    $p=Client
    if(!$p -and $Mode -eq 'Check'){throw '请先打开 WorkBuddy 主窗口。'}
    if(!$p -and $Mode -ne 'Check' -and (Test-Path -LiteralPath $config)){
        $path=(Get-Content -LiteralPath $config -Raw).Trim()
        if([IO.Path]::GetFileName($path) -ne 'WorkBuddy.exe' -or !(Test-Path -LiteralPath $path)){throw '客户端位置已变化，请重新安装。'}
        Start-Process -FilePath $path -ArgumentList '--force-renderer-accessibility'
    }
    $stage=0;$stale=$false
    $end=(Get-Date).AddSeconds(55)
    while((Get-Date) -lt $end){
        Start-Sleep -Seconds 2
        $p=Client
        if(!$p){continue}
        if($Mode -eq 'Daily' -and $p.Path -ne (Get-Content -LiteralPath $config -Raw).Trim()){throw '客户端路径不符，请重新安装。'}
        $root=[System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
        try{$rows=@(Observe $root)}catch [System.Windows.Automation.ElementNotAvailableException]{continue}
        $buttons=@($rows | Where-Object {$_.Button})
        if(!$stage -and $rows.Name -contains '领取成功'){$stale=$true}
        $names=@($rows.Name | Where-Object {!$stale -or $_ -ne '领取成功'})
        $kind=Decide $names $buttons.Name $stage
        if($kind -eq 'Done'){Report '页面显示今日已领取。';return}
        if($kind -eq 'Success'){Report '页面显示领取成功。';return}
        if($kind -eq 'Wait'){continue}
        $label=if($kind -eq 'Claim'){'立即领取'}else{'领取今日礼包'}
        $hits=@($buttons | Where-Object {$_.Name -eq $label})
        if($hits.Count -ne 1 -or !(Scope $hits[0] $kind)){continue}
        $e=$hits[0].Element
        $invoke=$null
        if(!$e.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern,[ref]$invoke)){throw '按钮不支持自动点击，请手动领取。'}
        if($Mode -eq 'Check'){Report '已识别每日领取按钮，检测未点击。';return}
        if(($e.Current.Name -replace '\s','') -ne $label -or $e.Current.IsOffscreen){continue}
        $stage++
        $invoke.Invoke()
    }
    throw '未确认结果。请打开 WorkBuddy 主窗口，展开侧栏，从头像菜单进入 Buddy 加油站后重试。'
}
$mutex=New-Object System.Threading.Mutex($false,'Local\BuddyDailyClaim')
if(!$mutex.WaitOne(0)){Write-Host '已有任务运行。';exit 1}
try{RunBuddy}catch{Report $_.Exception.Message;exit 1}finally{$mutex.ReleaseMutex();$mutex.Dispose()}
