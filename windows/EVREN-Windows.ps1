# EVREN Kurulum Asistanı | Windows PowerShell 5.1+
# Destek isteğe bağlıdır. Otomatik komut paylaşımı veya rapor gönderimi yok.
[CmdletBinding()]
param([switch]$Kontrol, [switch]$Konsol, [switch]$Cli)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$gui=$false
$script:installRoot=$PSScriptRoot
$script:keyPath=Join-Path $env:LOCALAPPDATA 'EVREN-Atolye\evren-key.dpapi'
$script:statePath=Join-Path $env:LOCALAPPDATA 'EVREN-Atolye\desktop-processes.txt'
$labels=@('ChatGPT / Codex bulundu','ChatGPT tamamen kapandı','EVREN bağlantısı','API anahtarı','Araç destekli modeller','Model yanıtı','Ders ayarları','Korumalı alanda dosya yazma','Codex menüsünde EVREN')
function Reset-Checks {
    $script:checks=@('---') * $labels.Count
    $script:stage=0
}

function Mark-Step([int]$i,[string]$value='OK'){
    $script:stage=$i
    $script:checks[$i]=$value
    Update-DersRows
    if ($value -eq 'OK') { Write-Host ("  [+] " + $labels[$i]) -ForegroundColor Green }
}
function Stop-Check([string]$code) {
    $e=[InvalidOperationException]::new($code)
    $e.Data['safeCode']=$code
    throw $e
}
function Get-SafeReport([string]$code){
    if (!$messages.ContainsKey($code) -and $code -ne 'OK') {$code='E199'}
    $names=if($labels.Count -eq 2){@('Kosullar','Modeller')}elseif($labels.Count -eq 4){@('Uygulama','Kapanis','Normal','Hesap')}else{@('Uygulama','Profil','Erisim','Modeller','Proje','Ayar','Oturum')}
    $lines=@('EVREN Asistan 5.0 | Windows | '+$code)
    for($i=0; $i -lt $labels.Count; $i++) {
        $v=$checks[$i]
        if ($v -cnotin @('OK','---','HATA','ATLA')) {$v='---'}
        $lines+=($names[$i]+'='+$v)
    }
    return ($lines -join ' | ')
}
function Invoke-DersEvents {
    if(!$gui){return}
    [void]$ui.Form.Dispatcher.Invoke([Windows.Threading.DispatcherPriority]::Background,[Action]{})
    if(!$ui.Form.IsVisible){Stop-Check 'QUIT'}
}
function New-DersWindow {
    $xml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="EVREN 5.0  /  Oturum Asistanı" Width="880" Height="596" WindowStartupLocation="CenterScreen" ResizeMode="CanMinimize" FontFamily="Segoe UI" TextOptions.TextFormattingMode="Display" Background="#F6F8FC" Foreground="#142543" UseLayoutRounding="True">
<Window.Resources>
 <Style TargetType="Button">
  <Setter Property="Foreground" Value="#172C4A"/><Setter Property="FontSize" Value="15"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Background" Value="#E6ECF7"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="BorderBrush" Value="#00000000"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Border x:Name="edge" CornerRadius="11" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Background="{TemplateBinding Background}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="edge" Property="BorderBrush" Value="#438FD9"/><Setter TargetName="edge" Property="Opacity" Value=".86"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="edge" Property="Opacity" Value=".7"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="edge" Property="BorderBrush" Value="#378FE7"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
</Window.Resources>
<Viewbox Stretch="Uniform"><Grid Width="866" Height="550" Background="#F6F8FC"><Grid.ColumnDefinitions><ColumnDefinition Width="304"/><ColumnDefinition Width="562"/></Grid.ColumnDefinitions>
<Border><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#101B39" Offset="0"/><GradientStop Color="#163558" Offset="1"/></LinearGradientBrush></Border.Background>
<Grid>
 <StackPanel Orientation="Horizontal" VerticalAlignment="Top" Margin="26,26,0,0">
 <Canvas Width="46" Height="42"><Ellipse Width="30" Height="30" Canvas.Left="6" Canvas.Top="5" Fill="#56E7C3"/><Ellipse Stroke="#DFFFF8" StrokeThickness="2" Width="45" Height="13" Canvas.Left="-2" Canvas.Top="14" RenderTransformOrigin=".5,.5"><Ellipse.RenderTransform><RotateTransform Angle="-27"/></Ellipse.RenderTransform></Ellipse><Ellipse Width="5" Height="5" Canvas.Top="2" Canvas.Left="36" Fill="#FAD98C"/></Canvas>
 <TextBlock Margin="9,0,0,0" FontWeight="Bold" FontSize="24" Foreground="White" VerticalAlignment="Center">EVREN</TextBlock></StackPanel>
 <Grid Name="Welcome">
 <Canvas Margin="0,94,0,0" ClipToBounds="True">
  <Ellipse Width="285" Height="285" Canvas.Left="8" Canvas.Top="1" Stroke="#304B74"/>
  <Ellipse Width="218" Height="218" Canvas.Left="41" Canvas.Top="35" Stroke="#45678C"/>
  <Ellipse Width="8" Height="8" Canvas.Left="248" Canvas.Top="100" Fill="#FFE3A3"/>
  <Ellipse Width="12" Height="12" Canvas.Left="35" Canvas.Top="228" Fill="#71DEC9"/>
  <Ellipse Width="150" Height="150" Canvas.Left="75" Canvas.Top="69"><Ellipse.Fill><RadialGradientBrush GradientOrigin=".2,.1" Center=".2,.1" RadiusX=".94" RadiusY=".94"><GradientStop Offset="0" Color="#B9FFF3"/><GradientStop Offset=".42" Color="#38CCB6"/><GradientStop Offset="1" Color="#16638A"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
  <Path Stroke="#DEFFFD" StrokeThickness="2.5" Data="M 75,151 C -42,251 200,153 251,85 Q 268,62 208,85"/>
  <TextBlock Canvas.Left="120" Canvas.Top="109" FontFamily="Consolas" FontSize="36" FontWeight="Bold" Foreground="White">&lt;/&gt;</TextBlock>
 </Canvas>
 <StackPanel VerticalAlignment="Bottom" Margin="28,0,23,53"><TextBlock Foreground="#81F4DA" FontSize="13" FontWeight="SemiBold">YAPAY ZEKÂ ATÖLYESİ</TextBlock><TextBlock Foreground="White" FontSize="22" FontWeight="SemiBold" Margin="0,8,0,0">Oturumunu seç.</TextBlock></StackPanel>
 </Grid>
 <StackPanel Name="Steps" Visibility="Collapsed" Margin="28,94,20,0">
 <TextBlock Name="Count" Foreground="#86EFD7" FontWeight="SemiBold" FontSize="14"/>
 <Border Background="#304A6D" Height="5" Width="243" HorizontalAlignment="Left" CornerRadius="3" Margin="0,14,0,22"><Border Name="Progress" Height="5" Width="0" CornerRadius="3" Background="#57E6C4" HorizontalAlignment="Left"/></Border>
 <StackPanel Name="Rows"/></StackPanel>
 <TextBlock Foreground="#A3B9D5" VerticalAlignment="Bottom" Margin="28,0,0,18" FontSize="12">Windows     /     Sürüm 5.0</TextBlock>
</Grid></Border>
<Grid Grid.Column="1" Margin="36,28,36,26">
 <Grid.RowDefinitions><RowDefinition Height="38"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
 <TextBlock Name="Badge" Foreground="#047963" FontWeight="Bold" FontSize="13" VerticalAlignment="Center"/>
 <Button Name="Keys" Background="#E4EDF7" HorizontalAlignment="Right" Width="173" FontSize="14" Visibility="Collapsed">Anahtar yönetimi</Button>
 <Button Name="Home" Background="Transparent" HorizontalAlignment="Right" Width="118" FontSize="14" Visibility="Collapsed">←  Ana menü</Button>
 <TextBlock Name="Title" Grid.Row="1" FontSize="27" TextWrapping="Wrap" FontWeight="SemiBold" Margin="0,9,0,11"/>
 <StackPanel Grid.Row="2">
 <TextBlock Name="Detail" Foreground="#475D77" LineHeight="23" FontSize="16" TextWrapping="Wrap"/>
 <StackPanel Name="Cards" Visibility="Collapsed" Margin="0,22,0,0">
 <Button Name="Evren" Background="#0A7164" Height="81" Foreground="White">
  <Grid Width="446"><StackPanel><TextBlock Name="LaunchLabel" FontSize="20" FontWeight="SemiBold">EVREN’i kur</TextBlock><TextBlock Margin="0,6,0,0" FontSize="14" FontWeight="Normal" Name="KeyState" Foreground="#D2FFF5">Codex ders oturumu  ·  EVREN API anahtarı gerekir</TextBlock></StackPanel><TextBlock FontSize="26" VerticalAlignment="Center" HorizontalAlignment="Right">→</TextBlock></Grid>
 </Button>
 <Button Name="Normal" Background="White" BorderBrush="#D0DCEB" Height="81" Margin="0,14,0,0">
  <Grid Width="446"><StackPanel><TextBlock FontSize="20" FontWeight="SemiBold">Normal ChatGPT’yi aç</TextBlock><TextBlock Margin="0,6,0,0" Foreground="#506680" FontSize="14" FontWeight="Normal">Mevcut hesap ve modeller  ·  EVREN anahtarı gerekmez</TextBlock></StackPanel><TextBlock FontSize="26" VerticalAlignment="Center" HorizontalAlignment="Right">→</TextBlock></Grid>
 </Button>
 <UniformGrid Columns="2" Margin="0,12,0,0"><Button Name="Help" Height="42" Background="#E4EDF7" Margin="0,0,6,0">Uzaktan yardım</Button><Button Name="Repair" Height="42" Margin="6,0,0,0" Background="#E4EDF7" Visibility="Collapsed">EVREN’i tekrar kur</Button></UniformGrid>
 </StackPanel>
 <StackPanel Name="KeyArea" Visibility="Collapsed" Margin="0,28,0,0">
 <TextBlock Text="EVREN API anahtarı" FontSize="14" FontWeight="SemiBold"/>
 <Border Background="White" CornerRadius="10" BorderThickness="2" BorderBrush="#159985" Padding="12,11" Margin="0,9,0,10"><PasswordBox Name="Box" FontSize="22" Background="White" BorderThickness="0" MaxLength="2048" Height="34" VerticalContentAlignment="Center"/></Border>
 <CheckBox Name="Remember" FontSize="15" Foreground="#304862" Margin="0,5,0,0">Anahtarı bu Windows hesabında şifreli sakla</CheckBox>
 </StackPanel>
 <StackPanel Name="Review" Visibility="Collapsed">
 <TextBox Name="Terms" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Height="196" Padding="10" FontSize="14" Foreground="#162945" BorderBrush="#9AAFC4"/>
 <CheckBox Name="Owner" Margin="0,11,0,0" FontSize="14" Foreground="#203551">Bu anahtarın sahibiyim ve metni okudum.</CheckBox>
 </StackPanel>
 <ProgressBar Name="Busy" IsIndeterminate="True" Visibility="Collapsed" Foreground="#10A58E" Margin="0,38,0,0" Height="5"/>
 </StackPanel>
 <UniformGrid Grid.Row="3" Name="Actions" Columns="2" Margin="-5,0,-5,12"/>
 <Border Grid.Row="4" Background="#E9EFF8" CornerRadius="10" Padding="15,12"><TextBlock Name="Note" TextWrapping="Wrap" Foreground="#3C536F" FontSize="14" LineHeight="20"/></Border>
</Grid></Grid></Viewbox></Window>
'@
    $f=[Windows.Markup.XamlReader]::Parse($xml)
    $script:ui=@{Form=$f;Buttons=@();Lines=@();Icons=@()}
    foreach($name in 'Welcome','Steps','Count','Progress','Rows','Badge','Home','Title','Detail','Cards','Evren','Normal','Keys','Repair','Help','LaunchLabel','KeyState','Remember','Review','Terms','Owner','KeyArea','Box','Busy','Actions','Note'){$ui[$name]=$f.FindName($name)}
    for($i=0;$i -lt 9;$i++){
        $row=New-Object Windows.Controls.StackPanel
        $row.Orientation='Horizontal';$row.Height=37
        $icon=New-Object Windows.Controls.TextBlock
        $icon.FontSize=17;$icon.Width=29
        $label=New-Object Windows.Controls.TextBlock
        $label.FontSize=15
        [void]$row.Children.Add($icon);[void]$row.Children.Add($label);[void]$ui.Rows.Children.Add($row)
        $ui.Lines+=$label;$ui.Icons+=$icon
    }
    foreach($key in 'Home','Normal','Evren','Keys','Repair','Help'){
        $ui[$key].Add_Click({if($null -eq $script:ui.Answer){$script:ui.Answer=$this.Name}})
    }
    for($i=0;$i -lt 4;$i++){
        $b=New-Object Windows.Controls.Button
        $b.Height=49;$b.Margin='5';$b.Visibility='Collapsed'
        $b.Add_Click({if($null -eq $script:ui.Answer){$script:ui.Answer=[string]$this.Content}})
        [void]$ui.Actions.Children.Add($b)
        $ui.Buttons+=$b
    }
    $ui.Owner.Add_Checked({if($script:ui.Review.Visibility -eq 'Visible'){$script:ui.Buttons[1].IsEnabled=$true}})
    $ui.Owner.Add_Unchecked({if($script:ui.Review.Visibility -eq 'Visible'){$script:ui.Buttons[1].IsEnabled=$false}})
    $f.Height=[math]::Min(596,[Windows.SystemParameters]::WorkArea.Height-18)
    $f.Width=[math]::Min(880,[Windows.SystemParameters]::WorkArea.Width-18)
    $f.Show()
    [void]$f.Activate()
}
function Update-DersRows {
    if(!$gui){return}
    $done=0
    for($i=0;$i -lt 9;$i++){
        if($i -ge $labels.Count){$ui.Lines[$i].Text='';$ui.Icons[$i].Text='';continue}
        $color='#B8CDE1';$symbol='○';$tail=''
        switch($checks[$i]){
            'OK' {$symbol='✓';$color='#78EBD0';$done++}
            'HATA' {$symbol='×';$color='#FFAE9D'}
            'ATLA' {$symbol='–';$tail='  ·  Atlandı'}
            default {if($stage -eq $i){$color='#FFE3A3';$symbol='▶'}}
        }
        $ui.Lines[$i].Text=$labels[$i]+$tail
        $ui.Icons[$i].Text=$symbol
        $ui.Lines[$i].Foreground=$color;$ui.Icons[$i].Foreground=$color
    }
    $ui.Count.Text="$done / $($labels.Count) tamamlandı"
    $ui.Progress.Width=243*($done/$labels.Count)
    Invoke-DersEvents
}
function Show-DersTask([int]$i,[string]$title,[string]$detail=''){
    $script:stage=$i
    if(!$gui){return}
    $ui.Title.Text=$title;$ui.Detail.Text=$detail
    $ui.Busy.Visibility='Visible'
    Update-DersRows
}
function Select-DersMode {
    if(!$gui){return (Ask-User 'Oturum seç' 'EVREN veya normal ChatGPT' @('Evren','Normal','Çık'))}
    $ui.Steps.Visibility='Collapsed';$ui.Welcome.Visibility='Visible'
    $ui.Badge.Text='OTURUM ASİSTANI'
    $found=Find-DersProfile
    $ui.LaunchLabel.Text=if($found -and $found.Ready){"EVREN’i çalıştır"}else{"EVREN’i kur"}
    $ui.Repair.Visibility=if($found){'Visible'}else{'Collapsed'}
    $ui.KeyState.Text=if([IO.File]::Exists($script:keyPath)){'Codex ders oturumu  ·  Kayıtlı anahtar kullanılacak'}else{'Codex ders oturumu  ·  EVREN API anahtarı gerekir'}
    $ui.Keys.Visibility='Visible'
    $ui.Title.Text='Nasıl devam etmek istersin?'
    $ui.Detail.Text='Geçiş sırasında açık ChatGPT pencereleri onayınla kapanır. Önce çalışmalarını kaydet.'
    $ui.Note.Text='Sohbetlerin bu Windows hesabında saklanır. Bir sonraki derste EVREN Asistan.exe dosyasını aç.'
    $ui.Busy.Visibility='Collapsed';$ui.Cards.Visibility='Visible'
    $ui.Answer=$null
    while($null -eq $ui.Answer){Invoke-DersEvents;Start-Sleep -Milliseconds 25}
    $ui.Keys.Visibility='Collapsed';$ui.Cards.Visibility='Collapsed'
    $ui.Welcome.Visibility='Collapsed';$ui.Steps.Visibility='Visible'
    return $ui.Answer
}
function Ask-User($caption,$detail,$options,[switch]$Secret){
    if (!$gui) {
        Write-Host $caption -ForegroundColor Cyan
        Write-Host $detail
        if ($Secret) {return (Read-Host 'EVREN API anahtarı' -AsSecureString)}
        for($i=0;$i -lt $options.Count;$i++){Write-Host ("[{0}] {1}" -f ($i+1),$options[$i])}
        $r=Read-Host 'Seçim (Enter ile çık)'
        if ($r -match '^[1-4]$' -and [int]$r -le $options.Count){return $options[[int]$r-1]}
        return 'Çık'
    }
    $ui.Answer=$null
    $ui.Busy.Visibility='Collapsed'
    $ui.Title.Text=$caption;$ui.Detail.Text=$detail
    $ui.Home.Visibility='Visible'
    $ui.Buttons[1].IsEnabled=$ui.Review.Visibility -ne 'Visible'
    $ui.Actions.Columns=if($options.Count -eq 1){1}else{2}
    if($Secret){$ui.KeyArea.Visibility='Visible'}
    for($i=0;$i -lt $options.Count;$i++){
        $b=$ui.Buttons[$i]
        $b.Content=$options[$i]
        $b.Visibility='Visible'
        $b.Background=if($i -eq 0){'#0A7164'}elseif($options[$i] -in @('Evet, zorla kapat','Tam erişimi onayla')){'#AD392E'}else{'#E1EAF6'}
        $b.Foreground=if($i -eq 0 -or $options[$i] -in @('Evet, zorla kapat','Tam erişimi onayla')){'White'}else{'#172C4A'}
    }
    if($Secret){$ui.Buttons[0].IsDefault=$true;[void]$ui.Box.Focus()}else{[void]$ui.Buttons[0].Focus()}
    Update-DersRows
    try {
        while($null -eq $ui.Answer){Invoke-DersEvents;Start-Sleep -Milliseconds 25}
        $reply=$ui.Answer
        if($reply -eq 'Home'){Stop-Check 'HOME'}
        if(!$Secret){return $reply}
        $script:saveKeyChoice=$ui.Remember.IsChecked -eq $true
        if($reply -ne 'Kontrol et'){return $null}
        $ss=$ui.Box.SecurePassword
        if(!$ss.Length){$ss.Dispose();Stop-Check 'E105'}
        return $ss
    } finally {
        $ui.Home.Visibility='Collapsed'
        $ui.Buttons[0].IsDefault=$false
        foreach($btn in $ui.Buttons){$btn.Visibility='Collapsed'}
        $ui.Box.Clear();$ui.KeyArea.Visibility='Collapsed'
    }
}

function Invoke-DersRequest($params) {
    $readText=$params.Uri -eq 'https://evren-llmapi.ssyz.org.tr/v1/terms/text'
    $cmd=if($readText){'Invoke-WebRequest'}else{'Invoke-RestMethod'}
    if (!$gui) {return (Invoke-RestMethod @params)}
    $runner=[PowerShell]::Create()
    try {
        [void]$runner.AddCommand($cmd).AddParameters($params)
        $task=$runner.BeginInvoke()
        while(!$task.IsCompleted){
            Invoke-DersEvents
            Start-Sleep -Milliseconds 40
        }
        $result=$runner.EndInvoke($task)
        if($readText){
            $stream=$result[0].RawContentStream
            $stream.Position=0
            $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$true)
            try{return ($reader.ReadToEnd()|ConvertFrom-Json -ErrorAction Stop)}finally{$reader.Dispose()}
        }
        return $result
    } finally {$runner.Dispose()}
}

function Invoke-Evren([string]$endpoint,[string]$credential='',[string]$modelId=''){
    $p=@{Method='Get';TimeoutSec=18;MaximumRedirection=0;UseBasicParsing=$true;ErrorAction='Stop'}
    $base='https://evren-llmapi.ssyz.org.tr'
    switch($endpoint) {
        'health' {$p.Uri="$base/healthz"}
        'status' {$p.Uri="$base/v1/terms/status"}
        'terms' {$p.Uri="$base/v1/terms/text"}
        'accept' {
            $p.Uri="$base/v1/terms/accept"
            $p.Method='Post'
            $p.ContentType='application/json'
            $p.Body=(@{version=[int]$modelId}|ConvertTo-Json -Compress)
        }
        'models' {$p.Uri="$base/v1/models"}
        'response' {
            $p.Uri="$base/v1/responses"
            $p.Method='Post'
            $p.ContentType='application/json'
            $p.TimeoutSec=60
            $p.Body=(@{model=$modelId;input='Reply only with OK';stream=$false;max_output_tokens=256}|ConvertTo-Json -Compress)
        }
        default {Stop-Check 'E199'}
    }
    if($credential){$p.Headers=@{Authorization="Bearer $credential"}}
    try {return (Invoke-DersRequest $p)} catch {
        $cause=$_.Exception
        if($cause.Data['safeCode'] -eq 'QUIT'){throw}
        while(!$cause.Response -and $cause.InnerException){$cause=$cause.InnerException}
        $status=[int]$cause.Response.StatusCode
        if($endpoint -eq 'accept' -and $status -in @(409,422)){Stop-Check 'E125'}
        if ($status -eq 403) {Stop-Check 'E117'}
        if ($status -eq 0 -and $endpoint -eq 'terms') {Stop-Check 'E125'}
        if ($status -eq 0) {Stop-Check 'E103'}
        if ($status -eq 401) {Stop-Check 'E107'}
        if ($status -in @(402,429)) {Stop-Check 'E109'}
        if ($endpoint -eq 'health' -or $status -ge 500) {Stop-Check 'E104'}
        if($endpoint -in @('status','terms','accept')){Stop-Check 'E125'}
        if ($endpoint -eq 'models') {Stop-Check 'E113'}
        Stop-Check 'E110'
    }
}
function Test-Answer($result) {
    if($result.error -or ($result.status -and $result.status -ne 'completed')){return $false}
    if ($result.output_text -is [string] -and $result.output_text.Trim()){return $true}
    foreach($part in $result.output) {
        foreach($c in $part.content){
            if ($c.type -eq 'output_text' -and $c.text -is [string] -and $c.text.Trim()){return $true}
        }
    }
    return $false
}
function Test-DersNetwork {
    try {[void][Net.Dns]::GetHostAddresses('evren-llmapi.ssyz.org.tr')} catch {Stop-Check 'E103'}
}

$messages=@{
E100='Bu dosya işletim sistemine uygun değil. Diğer başlatıcıyı seç.'
E101='ChatGPT bulunamadı. Masaüstü uygulamasını kur veya güncelle.'
E102='ChatGPT hâlâ açık. Sağ alttaki ^ simgesinden ChatGPT''ye sağ tıkla, Çık seç ve Yeniden dene düğmesine bas. Kapatmadan devam etmek için Codex CLI ile aç seç.'
E103='İnternet bağlantısını kontrol et. EVREN adresine ulaşılamadı.'
E104='EVREN şu anda yanıt vermiyor. Biraz bekleyip yeniden dene.'
E105='Anahtarın biçimi yanlış. EVREN panelindeki iki kareden API anahtarını kopyala.'
E106='Ders ayarları hazırlanamadı. Boş alanı ve yazma iznini kontrol et.'
E107='Anahtar kabul edilmedi. Süresini ve model iznini kontrol et.'
E108='Ajan için uygun model bulunamadı. EVREN panelindeki model izinlerini kontrol et.'
E109='Kota veya istek sınırı var. Kullanımım ekranına bak. Peş peşe deneme yapma.'
E110='Model testinde geçerli yanıt alınamadı. Başka bir model deneyebilirsin.'
E111='Uygulama açılamadı. Güncellemeyi kontrol et ve tekrar dene.'
E112='Uygulamada EVREN görünmedi. Mesaj gönderme. Codex CLI ile aç seçeneğini kullan.'
E113='Model listesi alınamadı. EVREN panelinde erişimini kontrol et.'
E114='Ders ayarlarının kontrolü başarısız oldu. Yeni bir ders oturumu oluştur.'
E115='Ders ayarları hazır. Uygulamadaki bağlantı henüz doğrulanmadı.'
E116='Ders uygulamasının yanında başka bir işlem açık olabilir. Çalışmanı kaydet ve tekrar dene.'
E117='Erişim izni yok. EVREN panelinde model izinlerini ve kullanım koşullarını kontrol et.'
E118='Codex komut satırı bulunamadı veya beklenmedik şekilde kapandı.'
E119='Windows korumalı alanı dosya testini geçemedi. Windows ve ChatGPT güncellemelerini kontrol et. Güvenlik ayarlarını değiştirme.'
E120='Kapanış doğrulanamadı. ChatGPT açık kalmış veya yeniden başlamış olabilir. Bildirim alanından Çık seçip yeniden dene.'
E121='Normal hesap doğrulanamadı. Hesabını ve model menüsünü kontrol et. Ana menüden tekrar geçiş yapabilirsin.'
E123='Yerel anahtar kaydına erişilemedi. Anahtar yönetiminden kaydı değiştir veya unut. Windows hesabını ve klasör izinlerini kontrol et.'
E124='EVREN koşulları hesap sahibi tarafından onaylanmalı. Görsel asistanı aç.'
E125='Koşul metni veya sürümü doğrulanamadı. Yeniden dene. Güncel metni okumadan onay verme.'
E126='Anahtar sahibi uyuşmuyor. Doğru hesabın anahtarını kullan.'
E127='Proje izinleri doğrulanamadı. ChatGPT sürümünü kontrol et ve raporu eğitmenine ilet.'
E199='Kontrol tamamlanmadı. Yalnızca aşağıdaki raporu eğitmenine ilet.'
}
function Get-DersModels($reply) {
    $known = @{}
    $list = @()
    foreach ($m in $reply.data) {
        $id = [string]$m.id
        if ($id -cnotmatch '^[a-zA-Z0-9][a-zA-Z0-9._/-]{0,127}$') {continue}
        if ($m.task -notin @('chat','vision_chat') -or $m.capabilities.tools -isnot [bool] -or !$m.capabilities.tools) {continue}
        if ($known.ContainsKey($id)) { continue }
        $known[$id] = $true
        $line = [ordered]@{
            slug=$id
            display_name="EVREN / $id"
            base_instructions='You are a coding agent on Windows. For file tasks, use the shell_command tool with PowerShell Get-Content and Set-Content -Encoding UTF8 in the project. Verify results. Never ask for secrets. Respond in Turkish unless asked otherwise.'
            supported_reasoning_levels=@()
            shell_type='shell_command'
            visibility='list'
            supported_in_api=$true
            priority=$list.Count
            support_verbosity=$false
            truncation_policy=@{mode='tokens';limit=10000}
            experimental_supported_tools=@()
        }
        if ($m.context_length -ge 4096 -and $m.context_length -le 10000000) {
            $line.context_window=[int]$m.context_length
        }
        $list += $line
    }
    if (!$list.Count) {Stop-Check 'E108'}
    return $list
}
function New-DersConfig($folder, $items, $id) {
    $scope='workspace-write'
    $models=@($items | Where-Object {$_.slug -ceq $id}) + @($items | Where-Object {$_.slug -cne $id})
    for ($i=0; $i -lt $models.Count; $i++) {$models[$i].priority=$i}
    $base = Join-Path $folder 'models.json'
    $tomlPath = $base.Replace('\','/')
    if ($tomlPath.Contains('"') -or $tomlPath.Contains("`n")) {Stop-Check 'E106'}
    $config = @"
model = "$id"
model_provider = "evren"
model_catalog_json = "$tomlPath"
web_search = "disabled"
approval_policy = "never"
sandbox_mode = "$scope"

[windows]
sandbox = "mxc"

[shell_environment_policy]
exclude = ["EVREN_API_KEY"]

[model_providers.evren]
name = "EVREN"
base_url = "https://evren-llmapi.ssyz.org.tr/v1"
env_key = "EVREN_API_KEY"
wire_api = "responses"
requires_openai_auth = false
"@
    Set-DersProfile $folder $config $models
    return $id
}
function Find-DersProfile {
    $root=Join-Path $env:LOCALAPPDATA 'EVREN-Atolye'
    if(![IO.Directory]::Exists($root)){return}
    if(([IO.File]::GetAttributes($root) -band [IO.FileAttributes]::ReparsePoint)){Stop-Check 'E106'}
    $pointer=Join-Path $root 'aktif-profil.txt'
    $active=if([IO.File]::Exists($pointer)){[IO.File]::ReadAllText($pointer).Trim()}else{''}
    $candidates=foreach($dir in Get-ChildItem -LiteralPath $root -Directory -Force){
        if($dir.Name -cnotmatch '^(Ders|Oturum-[0-9a-f]{32})$' -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
        $cfg=Join-Path $dir.FullName 'config.toml'
        $state=Join-Path $dir.FullName '.codex-global-state.sqlite'
        $logs=Join-Path $dir.FullName 'sessions'
        $ready=$false
        if([IO.File]::Exists($cfg)){
            $text=[IO.File]::ReadAllText($cfg)
            $ready=($text -match '(?m)^model_provider\s*=\s*"evren"\s*$' -and $text -match '(?m)^base_url\s*=\s*"https://evren-llmapi\.ssyz\.org\.tr/v1"\s*$' -and [IO.File]::Exists((Join-Path $dir.FullName 'models.json')))
        }
        if(![IO.File]::Exists($state) -and $dir.Name -ne $active -and $dir.Name -ne 'Ders' -and ![IO.Directory]::Exists($logs)){continue}
        $chats=0
        if(!$active -and [IO.Directory]::Exists($logs)){
            $chats=@(Get-ChildItem -LiteralPath $logs -File -Recurse -Filter 'rollout-*.jsonl' -ErrorAction SilentlyContinue).Count
        }
        [pscustomobject]@{Path=$dir.FullName;Pinned=($dir.Name -eq $active);Chats=$chats;Ready=$ready;Modified=$dir.LastWriteTimeUtc}
    }
    return ($candidates | Sort-Object Pinned,Chats,Ready,Modified -Descending | Select-Object -First 1)
}
function Write-DersFile([string]$path,[string]$content){
    $parent=Split-Path $path -Parent
    $tmp=Join-Path $parent ([guid]::NewGuid().ToString('N')+'.tmp')
    $existing=[IO.File]::Exists($path)
    if($existing){
        if([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint){Stop-Check 'E106'}
        if([IO.File]::ReadAllText($path) -ceq $content){return}
    }
    try{
        [IO.File]::WriteAllText($tmp,$content,[Text.UTF8Encoding]::new($false))
        if($existing){
            $backup=Join-Path $parent 'evren-yedek'
            [void][IO.Directory]::CreateDirectory($backup)
            if([IO.File]::GetAttributes($backup) -band [IO.FileAttributes]::ReparsePoint){Stop-Check 'E106'}
            $name=Split-Path $path -Leaf
            $original=Join-Path $backup ($name+'.ilk')
            if(![IO.File]::Exists($original)){[IO.File]::Copy($path,$original)}
            [IO.File]::Replace($tmp,$path,(Join-Path $backup ($name+'.onceki')))
        }else{[IO.File]::Move($tmp,$path)}
    } finally {if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
}
function Set-DersProfile($folder,$config,$models) {
    $root=Join-Path $env:LOCALAPPDATA 'EVREN-Atolye'
    if((Split-Path $folder -Parent) -ne $root -or (Split-Path $folder -Leaf) -cnotmatch '^(Ders|Oturum-[0-9a-f]{32})$'){Stop-Check 'E106'}
    [void][IO.Directory]::CreateDirectory($folder)
    foreach($p in @($root,$folder)){
        if([IO.File]::GetAttributes($p) -band [IO.FileAttributes]::ReparsePoint){Stop-Check 'E106'}
    }
    $cfg=Join-Path $folder 'config.toml'
    if([IO.File]::Exists($cfg)){
        $old=[IO.File]::ReadAllText($cfg)
        $blocks=[regex]::Split($old,'(?m)(?=^\[)')
        $header=[regex]::Replace($blocks[0],'(?m)^(?:model|model_provider|model_catalog_json|web_search|approval_policy|sandbox_mode|default_permissions)\s*=.*(?:\n|$)','').Trim()
        $rest=@($blocks | Select-Object -Skip 1 | Where-Object {$_ -notmatch '^\[(?:windows|shell_environment_policy|model_providers\.evren)\]'})
        if($header){$config=$header+[Environment]::NewLine+$config}
        if($rest.Count){$config=$config.TrimEnd()+[Environment]::NewLine+[Environment]::NewLine+($rest -join '')}
    }
    Write-DersFile (Join-Path $folder 'models.json') (ConvertTo-Json -InputObject @{models=$models} -Depth 9)
    Write-DersFile $cfg $config
    Write-DersFile (Join-Path $root 'aktif-profil.txt') (Split-Path $folder -Leaf)
}
function Set-DersMenu($folder) {
    try{
        if(!('EvrenDesktop5' -as [type])){[void][Reflection.Assembly]::LoadFrom((Join-Path $script:installRoot 'EVREN Asistan.exe'))}
        [EvrenDesktop5]::ProjectMode($folder)
        return $true
    }catch{return $false}
}

function Find-DersApp {
    $bin=Get-Command codex.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($bin -and $bin.Source -like "$env:ProgramFiles\WindowsApps\OpenAI.Codex_*__2p2nqsd0c76g0\app\resources\codex.exe") {
        $desktop=Join-Path (Split-Path (Split-Path $bin.Source -Parent) -Parent) 'ChatGPT.exe'
        if (Test-Path -LiteralPath $desktop -PathType Leaf) {return $desktop}
    }
    $apps = @(Get-AppxPackage | Where-Object { $_.Name -in @('OpenAI.Codex','OpenAI.ChatGPT-Desktop','OpenAI.ChatGPT') } | Sort-Object -Property @{Expression={if ($_.Name -eq 'OpenAI.Codex'){0}else{1}}})
    foreach($app in $apps) {
        $manifest = Get-AppxPackageManifest -Package $app.PackageFullName
        foreach($item in $manifest.Package.Applications.Application) {
            $rel=[string]$item.Executable
            if ($rel -match '(^|[\\/])(ChatGPT|Codex)\.exe$' -and $rel -notmatch '\.\.') {
                $exe=Join-Path $app.InstallLocation $rel
                if (Test-Path -LiteralPath $exe -PathType Leaf) {return $exe}
            }
        }
    }
    return $null
}
function Get-DersDesktopProcesses([string]$exe) {
    $name=[IO.Path]::GetFileNameWithoutExtension($exe)
    $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
    foreach($p in [Diagnostics.Process]::GetProcessesByName($name)){
        $keep=$false
        try {
            if($p.SessionId -ne $session -or $p.Id -eq $PID){continue}
            # Keep a handle to the exact process while checking its path and terminating it.
            [void]$p.Handle
            if($p.HasExited){continue}
            if($p.MainModule.FileName -ne $exe){continue}
            $keep=$true
            $p
        } catch {
            if(!([Diagnostics.Process]::GetProcessesByName($name).Id -contains $p.Id)){continue}
            Stop-Check 'E120'
        } finally {if(!$keep){$p.Dispose()}}
    }
}
function Test-DersDesktopOpen([string]$exe) {
    $ps=@(Get-DersDesktopProcesses $exe)
    foreach($p in $ps){$p.Dispose()}
    return ($ps.Count -gt 0)
}
function Get-DersHelpers($desktop,$parents) {
    $bin=Join-Path (Split-Path $desktop -Parent) 'resources\codex.exe'
    if(!(Test-Path -LiteralPath $bin -PathType Leaf)){return}
    $known=@()
    if(Test-Path -LiteralPath $script:statePath){
        try {$known=@([IO.File]::ReadAllLines($script:statePath))}catch{}
    }
    $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
    $apps=@{}
    foreach($p in $parents){try{$apps[$p.Id]=$p.StartTime.ToUniversalTime().Ticks}catch{}}
    $records=Get-CimInstance Win32_Process -Filter "Name='codex.exe' AND SessionId=$session" -ErrorAction Stop
    foreach($item in $records){
        if($item.ExecutablePath -ne $bin -or $item.CommandLine -notmatch '(?:^|\s)(?:app-server|exec-server)(?:\s|$)'){continue}
        $child=$null;$keep=$false
        try {
            $child=[Diagnostics.Process]::GetProcessById([int]$item.ProcessId)
            [void]$child.Handle
            if($child.HasExited -or $child.SessionId -ne $session -or $child.MainModule.FileName -ne $bin){continue}
            $ticks=$child.StartTime.ToUniversalTime().Ticks
            $parent=[int]$item.ParentProcessId
            if(($apps.ContainsKey($parent) -and $ticks -ge $apps[$parent]) -or $known -contains "$($child.Id) $ticks"){
                $keep=$true
                $child
            }
        }catch{if($child -and !$child.HasExited){Stop-Check 'E120'}}finally{if($child -and !$keep){$child.Dispose()}}
    }
}
function Save-DersHelpers($desktop){
    $apps=@(Get-DersDesktopProcesses $desktop)
    $helpers=@()
    try{
        $helpers=@(Get-DersHelpers $desktop $apps)
        $rows=@(foreach($h in $helpers){if(!$h.HasExited){"$($h.Id) $($h.StartTime.ToUniversalTime().Ticks)"}})
        if($rows.Count){
            [void][IO.Directory]::CreateDirectory((Split-Path $script:statePath -Parent))
            [IO.File]::WriteAllLines($script:statePath,[string[]]$rows)
        }
    }catch{Write-Host 'Yardımcı işlem takibi kullanılamıyor.'}finally{
        foreach($p in ($apps+$helpers)){$p.Dispose()}
    }
}
function Switch-DersDesktop([string]$desktop,[int]$i) {
    Show-DersTask $i 'Açık oturum kontrol ediliyor…'
    $apps=@(Get-DersDesktopProcesses $desktop)
    $helpers=@()
    try{
        $helpers=@(Get-DersHelpers $desktop $apps)
        if(!$apps.Count -and !$helpers.Count){return}
    }finally{foreach($p in ($apps+$helpers)){$p.Dispose()}}
    $answer=Ask-User 'Açık oturum kapatılsın mı?' 'ChatGPT pencereleri ve uygulamaya bağlı Codex işlemleri zorla kapatılacak. Devam eden işler durur, kaydedilmemiş değişiklikler kaybolabilir. Önce çalışmanı kaydet.' @('Vazgeç','Evet, zorla kapat')
    if($answer -ne 'Evet, zorla kapat'){Stop-Check 'HOME'}
    Show-DersTask $i 'Oturum kapatılıyor…' 'Kapanış doğrulanınca seçtiğin uygulama açılacak.'
    $apps=@(Get-DersDesktopProcesses $desktop)
    $helpers=@()
    try{
        $helpers=@(Get-DersHelpers $desktop $apps)
        foreach($p in ($apps+$helpers)){
            try{if(!$p.HasExited){$p.Kill()}}catch{if(!$p.HasExited){Stop-Check 'E120'}}
        }
        $clock=[Diagnostics.Stopwatch]::StartNew()
        $clear=0
        while($clock.ElapsedMilliseconds -lt 2500){
            Invoke-DersEvents
            if(!(@(($apps+$helpers)|Where-Object {!$_.HasExited}).Count) -and !(Test-DersDesktopOpen $desktop)){$clear++}else{$clear=0}
            if($clear -ge 2){return}
            Start-Sleep -Milliseconds 85
        }
        Stop-Check 'E120'
    }finally{foreach($p in ($apps+$helpers)){$p.Dispose()}}
}
function Start-DersDesktop($exe,[string]$folder='',[string]$credential=''){
    if(Test-DersDesktopOpen $exe){Stop-Check 'E120'}
    $info=New-Object Diagnostics.ProcessStartInfo
    $info.FileName=$exe
    $info.WorkingDirectory=Split-Path $exe -Parent
    $info.UseShellExecute=$false
    $info.EnvironmentVariables.Remove('EVREN_API_KEY')
    $info.EnvironmentVariables.Remove('CODEX_HOME')
    if($folder){
        $info.EnvironmentVariables['CODEX_HOME']=$folder
        $info.EnvironmentVariables['EVREN_API_KEY']=$credential
    }else{
        $userHome=[Environment]::GetEnvironmentVariable('CODEX_HOME','User')
        if(!$userHome){$userHome=[Environment]::GetEnvironmentVariable('CODEX_HOME','Machine')}
        if($userHome -and $userHome -notlike '*\EVREN-Atolye\*'){$info.EnvironmentVariables['CODEX_HOME']=$userHome}
    }
    try{
        $launched=[Diagnostics.Process]::Start($info)
        $info.EnvironmentVariables.Remove('EVREN_API_KEY')
        $clock=[Diagnostics.Stopwatch]::StartNew()
        do{
            Invoke-DersEvents
            $launched.Refresh()
            if(!$launched.HasExited -and $launched.MainWindowHandle -ne 0){
                Save-DersHelpers $exe
                return
            }
            Start-Sleep -Milliseconds 140
        }while($clock.Elapsed.TotalSeconds -lt 20)
        if(!(Test-DersDesktopOpen $exe)){Stop-Check 'E111'}
        Save-DersHelpers $exe
    }catch{if($_.Exception.Data['safeCode'] -eq 'QUIT'){throw};Stop-Check 'E111'}finally{
        $info.EnvironmentVariables.Remove('EVREN_API_KEY')
        if($launched){$launched.Dispose()}
    }
}
function Start-NormalMode {
    Show-DersTask 0 'ChatGPT aranıyor…'
    $desktop=Get-Target -FindOnly
    Mark-Step 0
    Switch-DersDesktop $desktop 1
    Mark-Step 1
    Show-DersTask 2 'Normal ChatGPT açılıyor…' 'Normal hesabının yerel ayarları kullanılıyor.'
    Start-DersDesktop $desktop
    Mark-Step 2
    $script:stage=3
    $r=Ask-User 'Normal modeller görünüyor mu?' 'ChatGPT penceresine geç. Hesabını ve Codex model listesini kontrol et. EVREN oturumu açıksa mesaj gönderme.' @('Evet, görünüyor','Görünmüyor')
    if($r -ne 'Evet, görünüyor'){Stop-Check 'E121'}
    Mark-Step 3
    Save-DersHelpers $desktop
    return 'NORMALOK'
}
function Get-Target([switch]$FindOnly) {
    if ($Cli) {
        $cmd=Get-Command codex.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if(!$cmd -or $cmd.Source -notlike "$env:ProgramFiles\WindowsApps\OpenAI.Codex_*__2p2nqsd0c76g0\app\resources\codex.exe"){
            $desktop=Find-DersApp
            if(!$desktop){Stop-Check 'E118'}
            $bundled=Join-Path (Split-Path $desktop -Parent) 'resources\codex.exe'
            if(!(Test-Path -LiteralPath $bundled -PathType Leaf)){Stop-Check 'E118'}
            return $bundled
        }
        return $cmd.Source
    }
    try {$a=Find-DersApp} catch {Stop-Check 'E101'}
    if (!$a){Stop-Check 'E101'}
    if(!$FindOnly -and !$Kontrol -and (Test-DersDesktopOpen $a)){Stop-Check 'E102'}
    return $a
}
function Test-DersSandbox($target,$folder){
    $bin=if($Cli){$target}else{Join-Path (Split-Path $target -Parent) 'resources\codex.exe'}
    if(!(Test-Path -LiteralPath $bin -PathType Leaf)){Stop-Check 'E118'}
    $probe=Join-Path $folder 'Kontrol'
    [void][IO.Directory]::CreateDirectory($probe)
    $psi=New-Object Diagnostics.ProcessStartInfo
    $psi.FileName=$bin
    $psi.Arguments='-c windows.sandbox=mxc sandbox --include-managed-config --permission-profile :workspace -- powershell.exe -NoProfile -Command "Set-Content -Path kontrol.txt -Value EVREN_OK -Encoding ascii"'
    $psi.WorkingDirectory=$probe
    $psi.UseShellExecute=$false
    $psi.CreateNoWindow=$true
    $psi.EnvironmentVariables['CODEX_HOME']=$folder
    $psi.EnvironmentVariables.Remove('EVREN_API_KEY')
    $proc=$null
    try {
        $proc=[Diagnostics.Process]::Start($psi)
        $clock=[Diagnostics.Stopwatch]::StartNew()
        while(!$proc.WaitForExit(50)){
            Invoke-DersEvents
            if($clock.ElapsedMilliseconds -gt 25000){$proc.Kill();Stop-Check 'E119'}
        }
        if($proc.ExitCode -ne 0 -or [IO.File]::ReadAllText("$probe\kontrol.txt").Trim() -cne 'EVREN_OK'){Stop-Check 'E119'}
    } catch {if($_.Exception.Data['safeCode'] -eq 'QUIT'){throw};Stop-Check 'E119'} finally {if($proc){$proc.Dispose()}}
}
function Open-Ders($exe,$folder,$credential) {
    $oldHome=$env:CODEX_HOME
    $oldKey=$env:EVREN_API_KEY
    try {
        $env:CODEX_HOME=$folder
        $env:EVREN_API_KEY=$credential
        if($Cli){
            $project=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'EVREN-Ders'
            [void][IO.Directory]::CreateDirectory($project)
            $proc=Start-Process -FilePath $exe -WorkingDirectory $project -WindowStyle Normal -PassThru
            while(!$proc.WaitForExit(100)){Invoke-DersEvents}
            if($proc.ExitCode -ne 0){throw "CLI"}
        } else {
            Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe -Parent) -ErrorAction Stop
        }
    } catch {if($_.Exception.Data['safeCode'] -eq 'QUIT'){throw};if($Cli){Stop-Check 'E118'};Stop-Check 'E111'} finally {
        $env:CODEX_HOME=$oldHome
        $env:EVREN_API_KEY=$oldKey
    }
}
function Read-DersKey {
    $bytes=$null
    try {
        Add-Type -AssemblyName System.Security
        $cipher=[IO.File]::ReadAllBytes($script:keyPath)
        $bytes=[Security.Cryptography.ProtectedData]::Unprotect($cipher,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
        $value=[Text.Encoding]::UTF8.GetString($bytes)
        if($value -cnotmatch '^evren_llm_[A-Za-z0-9._~-]{8,}$'){Stop-Check 'E123'}
        return $value
    }catch{Stop-Check 'E123'}finally{if($bytes){[array]::Clear($bytes,0,$bytes.Length)}}
}
function Write-DersKey([string]$value) {
    $bytes=$null;$temp=$null
    try {
        Add-Type -AssemblyName System.Security
        $parent=Split-Path $script:keyPath -Parent
        [void][IO.Directory]::CreateDirectory($parent)
        $temp=Join-Path $parent ([guid]::NewGuid().ToString('N')+'.tmp')
        $bytes=[Text.Encoding]::UTF8.GetBytes($value)
        $cipher=[Security.Cryptography.ProtectedData]::Protect($bytes,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
        [IO.File]::WriteAllBytes($temp,$cipher)
        if([IO.File]::Exists($script:keyPath)){
            [IO.File]::Replace($temp,$script:keyPath,[NullString]::Value)
        }else{[IO.File]::Move($temp,$script:keyPath)}
    }catch{Stop-Check 'E123'}finally{
        if($bytes){[array]::Clear($bytes,0,$bytes.Length)}
        if($temp -and [IO.File]::Exists($temp)){[IO.File]::Delete($temp)}
    }
}
function Confirm-DersTerms([string]$token,[int]$index) {
    Show-DersTask $index 'Kullanım koşulları kontrol ediliyor…'
    $status=Invoke-Evren status $token
    if($status.key_owner_mismatch -eq $true){Stop-Check 'E126'}
    if($status.accepted -isnot [bool] -or [int]$status.current_version -lt 1){Stop-Check 'E125'}
    if($status.accepted){return}
    $v=[int]$status.current_version
    $r=Ask-User 'EVREN onay bekliyor' "Anahtar geçerli. Bu hesapta EVREN kullanım koşulları (sürüm $v) henüz kabul edilmemiş. Model erişimi için anahtarın sahibi koşulları okuyup kendisi karar vermeli." @('Koşulları oku','Şimdi değil')
    if($r -ne 'Koşulları oku'){Stop-Check 'HOME'}
    Show-DersTask $index 'Güncel metin alınıyor…'
    $doc=Invoke-Evren terms $token
    if([int]$doc.version -ne $v -or [string]::IsNullOrWhiteSpace($doc.content) -or $doc.content.Contains([char]0xfffd)){Stop-Check 'E125'}
    if(!$gui){Write-Host $doc.content;Stop-Check 'E124'}
    $ui.Terms.Text=$doc.content
    $ui.Terms.ScrollToHome()
    $ui.Review.Visibility='Visible'
    $ui.Owner.IsChecked=$false
    $ui.Note.Text='Onay EVREN hesabına kaydedilir. Başkasının hesabı için onay verme.'
    try{
        $choice=Ask-User "Kullanım koşulları  ·  Sürüm $v" '' @('Vazgeç','Koşulları kabul et')
        if($choice -ne 'Koşulları kabul et' -or $ui.Owner.IsChecked -ne $true){Stop-Check 'HOME'}
    }finally{
        $ui.Review.Visibility='Collapsed'
        $ui.Terms.Clear()
        $ui.Owner.IsChecked=$false
        $ui.Buttons[1].IsEnabled=$true
        $ui.Note.Text='Onay durumu EVREN sunucusundan kontrol edilir.'
    }
    Show-DersTask $index 'Onay doğrulanıyor…'
    $answer=Invoke-Evren accept $token $v
    if([int]$answer.accepted_version -ne $v){Stop-Check 'E125'}
    $after=Invoke-Evren status $token
    if($after.accepted -isnot [bool] -or !$after.accepted -or [int]$after.current_version -ne $v -or $after.key_owner_mismatch){Stop-Check 'E125'}
}
function Get-DersAccess([switch]$Manage,[switch]$Fast) {
    $stored=[IO.File]::Exists($script:keyPath)
    $save=$false
    $useStored=$stored
    if($Manage){
        $script:stage=0
        $msg=if($stored){'Bu Windows hesabında bir anahtar kayıtlı. Yeni anahtar doğrulanana kadar mevcut anahtar korunur.'}else{'Kayıtlı anahtar yok. Buradan bir anahtar ekleyebilir veya kaydetmeden bağlantıyı sınayabilirsin.'}
        $actions=if($stored){@('Kayıtlı anahtarı dene','Anahtarı değiştir','Anahtarı unut','Bir kez dene')}else{@('Anahtar ekle','Bir kez dene')}
        $r=Ask-User 'API anahtarı' $msg $actions
        if($r -eq 'Anahtarı unut'){
            $c=Ask-User 'Kayıt silinsin mi?' 'Sadece bu Windows hesabındaki kayıt silinir. EVREN panelindeki anahtar iptal edilmez. Açık ders uygulamasını kapatana kadar o oturum anahtarı kullanabilir.' @('Vazgeç','Kaydı sil')
            if($c -eq 'Kaydı sil'){
                try{[IO.File]::Delete($script:keyPath)}catch{Stop-Check 'E123'}
                [void](Ask-User 'Kayıt silindi' 'Bir sonraki EVREN açılışında yeniden anahtar girebilirsin.' @('Tamam'))
            }
            Stop-Check 'HOME'
        }
        $useStored=$r -eq 'Kayıtlı anahtarı dene'
        if($r -notin $actions){Stop-Check 'HOME'}
    }
    $index=if($Manage){0}else{2}
    if($useStored){
        $token=Read-DersKey
    }else{
        $once=$Manage -and $r -eq 'Bir kez dene'
        $script:saveKeyChoice=$false
        if($gui){
            $ui.Remember.IsChecked=!$once
            $ui.Remember.IsEnabled=!$once
            $ui.Note.Text=if($once){'Bu deneme kaydedilmez. Kayıtlı anahtar değişmez.'}else{'Paylaşılan Windows hesabında kaydetme seçimini kaldır. Aynı Windows hesabını kullananlar bu anahtarla işlem yapabilir.'}
        }
        $secure=Ask-User 'EVREN anahtarını gir' 'EVREN panelinden aldığın anahtarı yapıştır. e-Devlet şifreni girme.' @('Kontrol et','İptal') -Secret
        if(!$secure){Stop-Check 'HOME'}
        try{$token=[Net.NetworkCredential]::new('', $secure).Password.Trim()}finally{$secure.Dispose()}
        if($token -cnotmatch '^evren_llm_[A-Za-z0-9._~-]{8,}$'){Stop-Check 'E105'}
        $save=$gui -and !$once -and $script:saveKeyChoice
    }
    if($Fast -and $useStored){
        Show-DersTask $index 'Kayıtlı erişim doğrulanıyor…'
        try{
            $result=Invoke-Evren models $token
            $available=@(Get-DersModels $result)
            return [pscustomobject]@{Credential=$token;Models=$available}
        }catch{if($_.Exception.Data['safeCode'] -ne 'E117'){throw}}
    }
    Confirm-DersTerms $token $index
    if($Manage){Mark-Step 0;$index=1}
    Show-DersTask $index 'Model erişimi doğrulanıyor…'
    $data=Invoke-Evren models $token
    if($null -eq $data.data){Stop-Check 'E113'}
    $available=@(Get-DersModels $data)
    if($save){Write-DersKey $token}
    if($Manage){
        Mark-Step 1
        $summary=if($save){'Doğrulanan anahtar bu Windows hesabına kaydedildi.'}elseif($useStored){'Kayıtlı anahtar geçerli.'}else{'Bu deneme kaydedilmedi.'}
        [void](Ask-User 'Erişim doğrulandı' "$summary`n`nKoşullar kabul edilmiş. $($available.Count) uygun model bulundu. Bu kontrol model isteği göndermez." @('Tamam'))
        Stop-Check 'HOME'
    }
    if($gui){$ui.Note.Text=if($save -or $useStored){'Kayıtlı anahtarı ana menüdeki Anahtar yönetimi bölümünden değiştirebilirsin.'}else{'Anahtar yalnızca bu oturumda kullanılıyor.'}}
    return [pscustomobject]@{Credential=$token;Models=$available}
}

function Invoke-Check {
    Show-DersTask 0 'Uygulama aranıyor…'
    $target=Get-Target -FindOnly
    Mark-Step 0
    $profileInfo=Find-DersProfile
    $installed=$profileInfo -and $profileInfo.Ready
    $quick=$installed -and $mode -ne 'Repair' -and !$Cli
    $dir=if($profileInfo){$profileInfo.Path}else{Join-Path $env:LOCALAPPDATA 'EVREN-Atolye\Ders'}
    if($mode -eq 'Repair'){
        $r=Ask-User 'EVREN tekrar kurulsun mu?' 'Model listesi ve proje ayarları yenilenir. Sohbetlerin, projelerin ve kayıtlı anahtarın korunur. Normal ChatGPT ayarların değişmez.' @('Vazgeç','Tekrar kur')
        if($r -ne 'Tekrar kur'){return 'HOME'}
    }
    Show-DersTask 1 'Kurulum kontrol ediliyor…'
    if($Kontrol){$live=Invoke-Evren health;if($live.status -ne 'ok'){Stop-Check 'E104'};Mark-Step 1;return 'PRE'}
    Mark-Step 1
    $script:stage=2
    $access=Get-DersAccess -Fast:$quick
    $key=$access.Credential
    Mark-Step 2
    Show-DersTask 3 'Model listesi hazırlanıyor…'
    $items=@($access.Models | Sort-Object -Property @{Expression={if($_.slug -ceq 'qwen3.8-flash-next'){0}elseif($_.slug -ceq 'deepseek-v4.1-flash'){1}elseif($_.slug -ceq 'glm-5.3'){2}else{3}}},priority)
    $access=$null
    $id=$items[0].slug
    if($quick){
        $old=[IO.File]::ReadAllText((Join-Path $dir 'config.toml'))
        if($old -match '(?m)^model\s*=\s*"([^"]+)"' -and $items.slug -ccontains $Matches[1]){$id=$Matches[1]}
    }
    Mark-Step 3
    Show-DersTask 4 'Proje modu hazırlanıyor…' 'Erişimi daha sonra Codex sohbet kutusunun altındaki menüden değiştirebilirsin.'
    if(!$quick){
        $test=Join-Path $env:LOCALAPPDATA 'EVREN-Atolye\Kontrol'
        Test-DersSandbox $target $test
    }
    Mark-Step 4
    if(!$Cli){Switch-DersDesktop $target 5}
    Show-DersTask 5 'Ders klasörü hazırlanıyor…' 'Önceki sohbetlerin ve proje dosyaların korunuyor.'
    try {
        $chosen=New-DersConfig $dir $items $id
        $cfg=[IO.File]::ReadAllText((Join-Path $dir 'config.toml'))
        $catalog=[IO.File]::ReadAllText((Join-Path $dir 'models.json'))|ConvertFrom-Json
    } catch {Stop-Check 'E106'}
    if (!$cfg.Contains('model_provider = "evren"') -or !$cfg.Contains('model = "'+$id+'"') -or $catalog.models.slug -cnotcontains $id -or $cfg.Contains($key) -or !$cfg.Contains('sandbox_mode = "workspace-write"')){Stop-Check 'E114'}
    Mark-Step 5
    if($Cli){
        Show-DersTask 6 'Codex komut penceresi açılıyor…'
        Open-Ders $target $dir $key
        return 'HOME'
    }
    $script:menuReady=Set-DersMenu $dir
    if(!$script:menuReady){Stop-Check 'E127'}
    Show-DersTask 6 'EVREN açılıyor…' "Seçilen model   /   $id"
    try{Start-DersDesktop $target $dir $key}finally{$key=$null}
    Mark-Step 6
    if(!$script:menuReady -and $gui){$ui.Note.Text='Bu sürümde izin menüsü otomatik gösterilemedi. Codex izinlerini kontrol et.'}
    if(!$quick -or !$script:menuReady){
        $r=Ask-User 'EVREN modelleri görünüyor mu?' 'ChatGPT penceresinde Codex bölümünü aç. Model menüsünde EVREN yazısını ve sohbet kutusunun altında proje izinlerini kontrol et. EVREN görünmüyorsa mesaj gönderme.' @('Evet, görünüyor','Görünmüyor','Normal ChatGPT moduna dön','Sonra bakacağım')
        if ($r -eq 'Normal ChatGPT moduna dön'){return 'Normal'}
        if ($r -eq 'Görünmüyor'){Stop-Check 'E112'}
        if ($r -ne 'Evet, görünüyor'){return 'HOME'}
        Save-DersHelpers $target
    }
    return 'OK'
}

function Start-Assistant {
    if (!$Konsol){
        Add-Type -AssemblyName PresentationFramework
        Add-Type -AssemblyName PresentationCore
        $script:gui=$true
        New-DersWindow
    }
    $mode=if($Cli -or $Kontrol){'Evren'}else{'HOME'}
    while($true){
        try {
            if($mode -eq 'HOME'){
                $script:Cli=$false
                $mode=Select-DersMode
            }
            if($mode -eq 'Help'){
                $ui.Badge.Text='UZAKTAN YARDIM'
                $ui.Note.Text='Ekranın ve dosyaların görünebilir. Kontrol izni komut çalıştırmaya da izin verir. Bitince paylaşımı durdur ve oturumu kapat.'
                $script:labels=@('Eğitmenini doğrula','Özel dosyaları kapat','İzinleri kontrol et')
                Reset-Checks
                $r=Ask-User 'Eğitmeninle bağlantı kur' "Windows için Hızlı Yardım’ı aç ve eğitmeninden aldığın 6 haneli kodu gir. RustDesk kullanıyorsan yalnızca cihaz kimliğini özel olarak ilet. Karşı tarafı doğrula. Ekran paylaşımına ve gerekiyorsa kontrole kendin izin ver. Şifre veya API anahtarı paylaşma." @('Vazgeç','Hızlı Yardım','RustDesk','Yardım rehberi')
                if($r -eq "Hızlı Yardım"){
                    try{Start-Process 'ms-quick-assist:' -ErrorAction Stop}
                    catch{Start-Process 'https://apps.microsoft.com/detail/9p7bp5vnwkx5'}
                }elseif($r -eq 'RustDesk'){
                    $client=Join-Path $env:ProgramFiles 'RustDesk\rustdesk.exe'
                    if([IO.File]::Exists($client)){Start-Process -FilePath $client -WindowStyle Normal}
                    else{Start-Process 'https://rustdesk.com/docs/en/client/'}
                }elseif($r -eq 'Yardım rehberi'){Start-Process 'https://ozanbaskan.github.io/aibootcamp/#destek'}
                $mode='HOME';continue
            }
            if($mode -notin @('Evren','Normal','Keys','Repair')){return}
            $normal=$mode -eq 'Normal'
            $script:labels=if($mode -eq 'Keys'){@('Anahtar ve koşullar','Model erişimi')}elseif($normal){@('ChatGPT bulundu','Önceki oturum kapalı','Normal ChatGPT açıldı','Hesap ve modeller')}else{@('ChatGPT / Codex','Ders profili','API erişimi','Modeller','Proje modu','Ders klasörü','EVREN oturumu')}
            if($gui){
                $ui.Steps.Visibility='Visible';$ui.Welcome.Visibility='Collapsed'
                $ui.Badge.Text=if($mode -eq 'Keys'){'ANAHTAR YÖNETİMİ'}elseif($normal){'NORMAL CHATGPT'}else{'EVREN   /   DERS OTURUMU'}
                $ui.Note.Text=if($mode -eq 'Keys'){'Değişiklikler sonraki EVREN açılışında uygulanır. ChatGPT yeniden başlatılmaz.'}elseif($normal){'Bu modda EVREN anahtarı kullanılmaz. Normal ChatGPT ayarların korunur.'}else{'Ana menüden normal ChatGPT moduna dönebilirsin. Asistanı kapatmak açık ChatGPT oturumunu sonlandırmaz.'}
            }
            Reset-Checks
            try {
                $code=if($mode -eq 'Keys'){Get-DersAccess -Manage}elseif($normal){Start-NormalMode}else{Invoke-Check}
            }catch{
                $code=$_.Exception.Data['safeCode']
                if($code -eq 'QUIT'){return}
                if($code -eq 'HOME'){$mode='HOME';continue}
                if(!$code -or !$messages.ContainsKey($code)){$code='E199'}
                Mark-Step $stage 'HATA'
            }
            if($code -in @('HOME','Normal')){$mode=$code;continue}
            if($code -eq 'QUIT'){return}
            if($code -eq 'PRE'){[void](Ask-User 'İlk kontroller tamam' 'Uygulama ve EVREN sunucusu bulundu.' @('Kapat'));return}
            if($code -in @('OK','NORMALOK')){
                $to=if($normal){'EVREN aç'}else{'Normal ChatGPT moduna dön'}
                $title=if($normal){'Normal ChatGPT hazır'}else{'EVREN hazır'}
                $r=Ask-User $title 'Çalışırken bu pencereyi küçültebilirsin. Diğer moda geçmek için buraya dön. Asistanı kapatırsan EVREN Asistan.exe ile tekrar aç.' @($to,'Asistanı kapat')
                if($r -ne $to){return}
                $mode=if($normal){'Evren'}else{'Normal'}
                continue
            }
            while($true){
                $report=Get-SafeReport $code
                $opts=@('Yeniden dene','Raporu kopyala','Normal ChatGPT moduna dön','Çık')
                if($mode -eq 'Keys' -or $code -in @('E107','E117','E123','E125','E126')){$opts[2]='Anahtar yönetimi'}
                if($normal){$opts[2]='EVREN aç'}
                if($code -eq 'E101'){$opts[2]='İndirme sayfası'}
                if(!$normal -and !$Cli -and $code -in @('E102','E112','E120')){$opts[2]='Codex CLI ile aç'}
                $r=Ask-User ("Yardım  /  "+$code) ($messages[$code]+"`n`n"+$report) $opts
                if($r -eq 'Raporu kopyala'){
                    try{if($gui){[Windows.Clipboard]::SetText($report)}else{Write-Host $report};$msg='Yalnızca EVREN Asistan 5 raporunu eğitmenine ilet.'}
                    catch{$msg='Kopyalanamadı. Yalnızca hata kodunu yaz. Panodaki içeriği paylaşma.'}
                    [void](Ask-User 'Yardım raporu' $msg @('Tamam'));continue
                }
                if($r -eq 'İndirme sayfası'){Start-Process 'https://chatgpt.com/download/';continue}
                if($r -eq 'Çık'){return}
                if($r -eq 'Anahtar yönetimi'){$mode='Keys';$script:Cli=$false}
                if($r -eq 'Codex CLI ile aç'){$script:Cli=$true}
                if($r -eq 'Normal ChatGPT moduna dön'){$mode='Normal';$script:Cli=$false}
                if($r -eq 'EVREN aç'){$mode='Evren'}
                break
            }
        }catch{
            if($_.Exception.Data['safeCode'] -eq 'HOME'){$mode='HOME';continue}
            if($_.Exception.Data['safeCode'] -eq 'QUIT'){return}
            throw
        }
    }
}
try {Start-Assistant} catch {
    if($_.Exception.Data['safeCode'] -ne 'QUIT'){throw 'EVREN Asistan 5.0 | E199'}
} finally {
    if($ui -and $ui.Form){$ui.Form.Close()}
}

