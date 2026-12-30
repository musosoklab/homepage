# Local preview of docs/ at http://localhost:8080 (this computer only). Stop with Ctrl+C.
param([int]$Port = 8080)
$docs = [IO.Path]::GetFullPath((Join-Path (Split-Path $PSScriptRoot -Parent) 'docs'))
$types = @{ '.html' = 'text/html; charset=utf-8'; '.css' = 'text/css; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'; '.json' = 'application/json; charset=utf-8'; '.xml' = 'application/xml'; '.txt' = 'text/plain'; '.png' = 'image/png'; '.jpg' = 'image/jpeg'; '.jpeg' = 'image/jpeg'; '.gif' = 'image/gif' }
$server = New-Object Net.HttpListener
$server.Prefixes.Add("http://localhost:$Port/")
$server.Start()
Write-Host "Preview: http://localhost:$Port/"
try {
  while ($server.IsListening) {
    $task = $server.GetContextAsync()
    while (!$task.Wait(300)) { }
    $ctx = $task.Result
    try {
      $file = [IO.Path]::GetFullPath((Join-Path $docs $ctx.Request.Url.LocalPath.TrimStart('/')))
      $status = 200
      if ([IO.Directory]::Exists($file)) {
        if (!$ctx.Request.Url.AbsolutePath.EndsWith('/')) { $ctx.Response.Redirect($ctx.Request.Url.AbsolutePath + '/'); continue }
        $file = Join-Path $file 'index.html'
      }
      if (!$file.StartsWith($docs) -or ![IO.File]::Exists($file)) { $status = 404; $file = Join-Path $docs '404.html' }
      $bytes = [IO.File]::ReadAllBytes($file)
      $type = $types[[IO.Path]::GetExtension($file).ToLower()]
      if (!$type) { $type = 'application/octet-stream' }
      $ctx.Response.StatusCode = $status
      $ctx.Response.ContentType = $type
      $ctx.Response.Headers['Cache-Control'] = 'no-cache'
      $ctx.Response.ContentLength64 = $bytes.Length
      if ($ctx.Request.HttpMethod -ne 'HEAD') { $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length) }
    } catch { Write-Host "$($ctx.Request.Url.LocalPath): $_" } finally { $ctx.Response.Close() }
  }
} finally { $server.Stop() }
