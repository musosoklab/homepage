# Builds the site: content/ + templates/ -> docs/
# Keep this file ASCII only (Windows PowerShell 5.1 misreads other text without a BOM).
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$docs = Join-Path $root 'docs'
$utf8 = New-Object Text.UTF8Encoding($false)
$dash = [string][char]0x2013

function Read-Text($path) { [IO.File]::ReadAllText((Join-Path $root $path), $utf8) }
function Write-Text($path, $text) {
  $full = Join-Path $docs $path
  New-Item -ItemType Directory -Force (Split-Path $full -Parent) | Out-Null
  [IO.File]::WriteAllText($full, ($text -replace "`r`n", "`n"), $utf8)
}
function ConvertTo-Safe($text) { [Net.WebUtility]::HtmlEncode([string]$text) }
function Get-PlainText($html) { ([Net.WebUtility]::HtmlDecode(($html -replace '<[^>]+>', ' ')) -replace '\s+', ' ').Trim() }

$site = Read-Text 'content/site.json' | ConvertFrom-Json
$layout = Read-Text 'templates/layout.html'
$siteUrl = $site.siteUrl.TrimEnd('/')
$sitemap = New-Object Collections.Generic.List[string]

function Write-Page($path, $title, $content, $active, $description, $image) {
  # $path is the folder of the page: '' for home, 'now/', 'portfolio/slug/'
  $depth = ($path.ToCharArray() | Where-Object { $_ -eq '/' } | Measure-Object).Count
  $rel = if ($depth) { '../' * $depth } else { './' }
  $encoded = (($path -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
  $full = if ($title) { "$title $dash $($site.name)" } else { $site.name }
  if (!$description) { $description = $site.description }
  if (!$image) { $image = 'og-image.png' }
  if ($path -ne 'search/') { $sitemap.Add("$siteUrl/$encoded") }
  $html = $layout.Replace('{{content}}', $content)
  foreach ($n in 'about', 'now', 'portfolio', 'contact') {
    $html = $html.Replace("{{nav.$n}}", $(if ($n -eq $active) { ' aria-current="page"' } else { '' }))
  }
  $html = $html.Replace('{{title}}', (ConvertTo-Safe $full)).Replace('{{ogTitle}}', (ConvertTo-Safe $(if ($title) { $title } else { $site.name })))
  $html = $html.Replace('{{description}}', (ConvertTo-Safe $description)).Replace('{{canonical}}', "$siteUrl/$encoded")
  $html = $html.Replace('{{ogImage}}', "$siteUrl/assets/images/$image").Replace('{{root}}', $rel)
  Write-Text "${path}index.html" $html
}

function Get-ImageTag($image, $alt, $lazy) {
  $l = if ($lazy) { ' loading="lazy"' } else { '' }
  "<img src=`"{{root}}assets/images/$($image.src)`" width=`"$($image.width)`" height=`"$($image.height)`" alt=`"$(ConvertTo-Safe $alt)`"$l>"
}

# --- Portfolio data, newest first ---
$items = @(Get-ChildItem (Join-Path $root 'content/portfolio') -Filter *.json | ForEach-Object {
    $item = [IO.File]::ReadAllText($_.FullName, $utf8) | ConvertFrom-Json
    $item | Add-Member body ([IO.File]::ReadAllText([IO.Path]::ChangeExtension($_.FullName, '.html'), $utf8)) -PassThru
  } | Sort-Object { [datetime]$_.date }, { [int]$_.id } -Descending)
$dupes = @($items | Group-Object slug | Where-Object { $_.Count -gt 1 })
if ($dupes) { throw "Duplicate slug: $($dupes[0].Name)" }

# Year of the work: "year" in the JSON file, else the year in the title, else the posting date
foreach ($i in $items) {
  $y = if ($i.year) { [int]$i.year } elseif ($i.title -match '(?<!\d)20\d\d(?!\d)') { [int]$Matches[0] } else { ([datetime]$i.date).Year }
  $i | Add-Member year $y -Force
}

# --- Remove pages of the previous build (generated folders only) ---
foreach ($dir in 'portfolio', 'portfolio-category') {
  $full = Join-Path $docs $dir
  if (Test-Path -LiteralPath $full) { Remove-Item -LiteralPath $full -Recurse -Force -Confirm:$false }
}

# --- Plain pages ---
Write-Page 'about/' 'About us' (Read-Text 'templates/about.html') 'about'
Write-Page 'contact/' 'Contact' (Read-Text 'templates/contact.html') 'contact'
Write-Page 'search/' 'Search' (Read-Text 'templates/search.html') ''
$insta = ($site.instagram | ForEach-Object {
    "    <a href=`"$($_.url)`" target=`"_blank`" rel=`"noopener`"><img src=`"{{root}}assets/images/$($_.image)`" alt=`"$(ConvertTo-Safe $_.alt)`"></a>"
  }) -join "`n"
Write-Page 'now/' 'Now' (Read-Text 'templates/now.html').Replace('{{instagram}}', $insta) 'now'

# --- Portfolio list and category pages ---
$listed = @($items | Where-Object { $_.thumb } | Sort-Object { $_.year }, { [datetime]$_.date }, { [int]$_.id } -Descending)
$tiles = ($listed | ForEach-Object {
    $ratio = ([double]$_.thumb.width / [double]$_.thumb.height).ToString('0.###', [Globalization.CultureInfo]::InvariantCulture)
    "<a class=`"tile`" style=`"--r:$ratio`" href=`"{{root}}portfolio/$([uri]::EscapeDataString($_.slug))/`">$(Get-ImageTag $_.thumb '' $true)<span>$(ConvertTo-Safe $_.title)</span></a>"
  }) -join "`n"
Write-Page '' '' (Read-Text 'templates/home.html').Replace('{{intro}}', (ConvertTo-Safe $site.description)).Replace('{{tiles}}', $tiles) ''
function Get-ListHtml($term) {
  $o = New-Object Collections.Generic.List[string]
  $o.Add("<h1 hidden>Portfolio</h1>`n<div class=`"full index`">`n<div class=`"index-side`"><nav class=`"filter`" aria-label=`"Portfolio categories`"><ul>")
  $on = if ($term) { '' } else { ' class="active" aria-current="true"' }
  $o.Add("<li><a href=`"{{root}}portfolio/`" data-term=`"*`"$on>All</a></li>")
  foreach ($c in $site.categories) {
    $on = if ($c.slug -eq $term) { ' class="active" aria-current="true"' } else { '' }
    $o.Add("<li><a href=`"{{root}}portfolio-category/$($c.slug)/`" data-term=`"$($c.slug)`"$on>$(ConvertTo-Safe $c.name)</a></li>")
  }
  $o.Add("</ul></nav><img class=`"preview`" alt=`"`" hidden></div>`n<div class=`"years`">")
  foreach ($g in ($listed | Group-Object year | Sort-Object { [int]$_.Name } -Descending)) {
    $rows = @($g.Group | ForEach-Object {
        $hide = if ($term -and $_.categories -notcontains $term) { ' hidden' } else { '' }
        # Only the Korean part of the category names
        $cats = $_.categories
        $names = @($site.categories | Where-Object { $cats -contains $_.slug } | ForEach-Object { ($_.name -replace '[A-Za-z].*$', '').Trim() }) -join ', '
        "<li data-terms=`"$($cats -join ' ')`"$hide><a href=`"{{root}}portfolio/$([uri]::EscapeDataString($_.slug))/`">$(Get-ImageTag $_.thumb '' $true)<span class=`"name`">$(ConvertTo-Safe $_.title)</span><span class=`"cats`">$(ConvertTo-Safe $names)</span></a></li>"
      })
    $hide = if (@($rows | Where-Object { $_ -notmatch '" hidden><a' }).Count) { '' } else { ' hidden' }
    $o.Add("<section$hide><h2>$($g.Name)</h2><ul>`n$($rows -join "`n")`n</ul></section>")
  }
  $o.Add("</div>`n</div>")
  $o -join "`n"
}
Write-Page 'portfolio/' 'Portfolio' (Get-ListHtml '') 'portfolio'
foreach ($c in $site.categories) { Write-Page "portfolio-category/$($c.slug)/" $c.name (Get-ListHtml $c.slug) 'portfolio' }

# --- Portfolio items ---
$arrowL = '<svg class="icon" viewBox="0 0 36 24" aria-hidden="true"><path d="M35 12H2M12 2 2 12l10 10"/></svg>'
$arrowR = '<svg class="icon" viewBox="0 0 36 24" aria-hidden="true"><path d="M1 12h33M24 2l10 10-10 10"/></svg>'
$gridIcon = '<svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true"><path d="M0 0h10v10H0zM14 0h10v10H14zM0 14h10v10H0zM14 14h10v10H14z"/></svg>'

function Get-GalleryHtml($i) {
  $o = New-Object Collections.Generic.List[string]
  foreach ($g in $i.gallery) {
    switch ($g.type) {
      'video' {
        if ($g.url -notmatch '(?:youtu\.be/|[?&]v=)([\w-]{11})') { throw "Unknown video address in $($i.id): $($g.url)" }
        $o.Add("<div class=`"video`"><iframe src=`"https://www.youtube-nocookie.com/embed/$($Matches[1])`" title=`"$(ConvertTo-Safe $i.title)`" loading=`"lazy`" allow=`"fullscreen; encrypted-media; picture-in-picture`" allowfullscreen></iframe></div>")
      }
      { $_ -in 'images', 'slider' } {
        $slides = @($g.images | ForEach-Object { "<button type=`"button`" class=`"zoom`">$(Get-ImageTag $_ $i.title $true)</button>" })
        if ($_ -eq 'slider') {
          $slides[0] = $slides[0].Replace('class="zoom"', 'class="zoom current"')
          $o.Add("<div class=`"slider`">$($slides -join "`n")<button type=`"button`" class=`"slider-arrow prev`" aria-label=`"Previous image`">$arrowL</button><button type=`"button`" class=`"slider-arrow next`" aria-label=`"Next image`">$arrowR</button></div>")
        } else { $slides | ForEach-Object { $o.Add($_) } }
      }
      # Many photos: rows of equal height, each photo opens large.
      'photos' {
        $o.Add("<div class=`"photos`">" + ((@($g.images) | ForEach-Object {
          $ratio = ([double]$_.width / [double]$_.height).ToString('0.###', [Globalization.CultureInfo]::InvariantCulture)
          # Small file for small screens, large file where the photo is shown bigger
          $small = [int]($_.width * [Math]::Min([double]1, [Math]::Min([double](480 / $_.height), [double](1000 / $_.width))))
          $set = if ($_.src -like '*.gif' -or $small -ge $_.width) { '' } else { " srcset=`"{{root}}assets/images/$($_.thumb) ${small}w, {{root}}assets/images/$($_.src) $($_.width)w`" sizes=`"(min-width: 992px) 665px, 100vw`"" }
          "<button type=`"button`" class=`"zoom`" style=`"--r:$ratio`" data-full=`"{{root}}assets/images/$($_.src)`"><img src=`"{{root}}assets/images/$($_.thumb)`"$set alt=`"$(ConvertTo-Safe $i.title)`" loading=`"lazy`"></button>"
        }) -join "`n") + '</div>')
      }
      'file' { $o.Add("<video class=`"video`" controls muted playsinline preload=`"metadata`" src=`"{{root}}assets/images/$($g.src)`"></video>") }
      # The photos of this gallery are still in Google Drive: show the cover image until they are added.
      'drive' { if ($i.image) { $o.Add("<button type=`"button`" class=`"zoom`">$(Get-ImageTag $i.image $i.title $false)</button>") } }
    }
  }
  if ($o.Count) { "<div class=`"gallery`">`n$($o -join "`n")`n</div>" } else { '' }
}

for ($n = 0; $n -lt $items.Count; $n++) {
  $i = $items[$n]
  $url = "$siteUrl/portfolio/$([uri]::EscapeDataString($i.slug))/"
  $sub = if ($i.subtitle) { "<p class=`"subtitle`">$(ConvertTo-Safe $i.subtitle)</p>" } else { '' }
  $head = "<h1>$(ConvertTo-Safe $i.title)</h1>$sub"
  $text = "<div class=`"project-text`">`n$($i.body.Trim())`n</div>"
  $links = if (@($i.links).Count) { "<div class=`"project-links`">" + ((@($i.links) | ForEach-Object { "<a href=`"$(ConvertTo-Safe $_.url)`" target=`"_blank`" rel=`"noopener`">$(ConvertTo-Safe $_.label)</a>" }) -join '') + '</div>' } else { '' }
  $share = "<div class=`"share`"><h2>Share</h2><a href=`"https://www.facebook.com/sharer.php?u=$([uri]::EscapeDataString($url))`" target=`"_blank`" rel=`"noopener`">Facebook</a></div>"
  $gallery = Get-GalleryHtml $i
  $body = if ($i.layout -eq 'wide') { "$head<div class=`"project-top`">$text$links</div>$share$gallery" }
  else { "<div class=`"project-body`"><div class=`"project-side`">$head$text$links$share</div>$gallery</div>" }
  $prev = if ($n + 1 -lt $items.Count) { "<a href=`"../$([uri]::EscapeDataString($items[$n + 1].slug))/`" rel=`"prev`">$arrowL Previous</a>" } else { '<span></span>' }
  $next = if ($n -gt 0) { "<a href=`"../$([uri]::EscapeDataString($items[$n - 1].slug))/`" rel=`"next`">Next $arrowR</a>" } else { '<span></span>' }
  $nav = "<nav class=`"project-nav`" aria-label=`"Portfolio`"><div>$prev</div><a class=`"all`" href=`"../`" aria-label=`"All portfolio items`">$gridIcon</a><div>$next</div></nav>"
  # Page description: the sentences, without the info lines that start with a square
  $plain = Get-PlainText ([regex]::Replace($i.body, "<p>$([char]0x25A0).*?</p>", ''))
  if (!$plain) { $plain = (Get-PlainText $i.body) -replace "^$([char]0x25A0) Role : ", '' }
  $desc = if ($plain.Length -gt 150) { $plain.Substring(0, 150) } else { $plain }
  $og = if ($i.image) { $i.image.src } else { '' }
  Write-Page "portfolio/$($i.slug)/" $i.title "<article class=`"container project $($i.layout)`">`n$body`n$nav`n</article>" 'portfolio' $desc $og
}

# --- Search index, sitemap and GitHub Pages files ---
$index = @($items | ForEach-Object {
    [ordered]@{ title = $_.title; url = "portfolio/$([uri]::EscapeDataString($_.slug))/"; thumb = $(if ($_.thumb) { "assets/images/$($_.thumb.src)" } else { '' }); text = Get-PlainText $_.body }
  })
Write-Text 'assets/search-index.json' (ConvertTo-Json $index -Compress)
Write-Text 'sitemap.xml' ("<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`">`n" + (($sitemap | ForEach-Object { "<url><loc>$_</loc></url>" }) -join "`n") + "`n</urlset>`n")
Write-Text 'robots.txt' "User-agent: *`nAllow: /`n`nSitemap: $siteUrl/sitemap.xml`n"
Write-Text '404.html' (Read-Text 'templates/404.html')
Write-Text '.nojekyll' ''
"Built $($sitemap.Count + 1) pages ($($items.Count) portfolio items, $($listed.Count) in the list)."
