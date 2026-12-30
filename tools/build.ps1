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

# The language of the pages being written: Korean at the root, English in en/
$words = Read-Text 'content/text.json' | ConvertFrom-Json
function Get-Url($path) { "$siteUrl/" + ((($path -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/') }
function Write-Page($path, $title, $content, $active, $description, $image) {
  # $path is the folder of the page without the language: '' for home, 'now/', 'portfolio/slug/'
  $full = if ($lang -eq 'en') { "en/$path" } else { $path }
  $depth = ($full.ToCharArray() | Where-Object { $_ -eq '/' } | Measure-Object).Count
  $rel = if ($depth) { '../' * $depth } else { './' }
  $home_ = if ($lang -eq 'en') { "${rel}en/" } else { $rel }
  $escaped = (($path -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
  $name = if ($title) { "$title $dash $($t.name)" } else { $t.name }
  if (!$description) { $description = $t.description }
  if (!$image) { $image = 'og-image.png' }
  if ($path -ne 'search/') { $sitemap.Add((Get-Url $full)) }
  $html = $layout.Replace('{{content}}', $content)
  foreach ($n in 'about', 'now', 'portfolio', 'contact') {
    $html = $html.Replace("{{nav.$n}}", $(if ($n -eq $active) { ' aria-current="page"' } else { '' }))
  }
  foreach ($l in 'ko', 'en') { $html = $html.Replace("{{on.$l}}", $(if ($l -eq $lang) { ' aria-current="true"' } else { '' })) }
  foreach ($p in $t.PSObject.Properties) { $html = $html.Replace("{{t.$($p.Name)}}", $p.Value) }
  $html = $html.Replace('{{lang}}', $lang).Replace('{{to.ko}}', "$rel$escaped").Replace('{{to.en}}', "${rel}en/$escaped")
  $html = $html.Replace('{{url.ko}}', (Get-Url $path)).Replace('{{url.en}}', (Get-Url "en/$path"))
  $html = $html.Replace('{{title}}', (ConvertTo-Safe $name)).Replace('{{ogTitle}}', (ConvertTo-Safe $(if ($title) { $title } else { $t.name })))
  $html = $html.Replace('{{description}}', (ConvertTo-Safe $description)).Replace('{{canonical}}', (Get-Url $full))
  $html = $html.Replace('{{ogImage}}', "$siteUrl/assets/images/$image").Replace('{{home}}', $home_).Replace('{{root}}', $rel)
  Write-Text "${full}index.html" $html
}
function Get-ImageTag($image, $alt, $lazy) {
  $l = if ($lazy) { ' loading="lazy"' } else { '' }
  "<img src=`"{{root}}assets/images/$($image.src)`" width=`"$($image.width)`" height=`"$($image.height)`" alt=`"$(ConvertTo-Safe $alt)`"$l>"
}

# --- Portfolio data, newest first ---
$items = @(Get-ChildItem (Join-Path $root 'content/portfolio') -Filter *.json | ForEach-Object {
    $item = [IO.File]::ReadAllText($_.FullName, $utf8) | ConvertFrom-Json
    $item | Add-Member body ([IO.File]::ReadAllText([IO.Path]::ChangeExtension($_.FullName, '.html'), $utf8))
    $item | Add-Member bodyEn ([IO.File]::ReadAllText([IO.Path]::ChangeExtension($_.FullName, '.en.html'), $utf8))
    if (!$item.titleEn) { throw "No English title (titleEn) in $($_.Name)" }
    $item
  } | Sort-Object { [datetime]$_.date }, { [int]$_.id } -Descending)
$dupes = @($items | Group-Object slug | Where-Object { $_.Count -gt 1 })
if ($dupes) { throw "Duplicate slug: $($dupes[0].Name)" }

# Year of the work: "year" in the JSON file, else the year in the title, else the posting date
foreach ($i in $items) {
  $y = if ($i.year) { [int]$i.year } elseif ($i.title -match '(?<!\d)20\d\d(?!\d)') { [int]$Matches[0] } else { ([datetime]$i.date).Year }
  $i | Add-Member year $y -Force
}

# --- Remove pages of the previous build (generated folders only) ---
foreach ($dir in 'portfolio', 'portfolio-category', 'en') {
  $full = Join-Path $docs $dir
  if (Test-Path -LiteralPath $full) { Remove-Item -LiteralPath $full -Recurse -Force -Confirm:$false }
}

$arrowL = '<svg class="icon" viewBox="0 0 36 24" aria-hidden="true"><path d="M35 12H2M12 2 2 12l10 10"/></svg>'
$arrowR = '<svg class="icon" viewBox="0 0 36 24" aria-hidden="true"><path d="M1 12h33M24 2l10 10-10 10"/></svg>'
$gridIcon = '<svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true"><path d="M0 0h10v10H0zM14 0h10v10H14zM0 14h10v10H0zM14 14h10v10H14z"/></svg>'
$listed = @($items | Where-Object { $_.thumb } | Sort-Object { $_.year }, { [datetime]$_.date }, { [int]$_.id } -Descending)
# The words of an item, a category or a link in the current language
function Get-Title($i) { if ($lang -eq 'en') { $i.titleEn } else { $i.title } }
function Get-Body($i) { if ($lang -eq 'en') { $i.bodyEn } else { $i.body } }
function Get-Name($c) { if ($lang -eq 'en') { $c.nameEn } else { $c.name } }
function Get-Label($label) {
  if ($lang -ne 'en') { return $label }
  if (!$words.links.$label) { throw "No English for the link '$label' in content/text.json" }
  $words.links.$label
}

foreach ($lang in 'ko', 'en') {
$t = $words.$lang
$suffix = if ($lang -eq 'en') { '.en.html' } else { '.html' }

# --- Plain pages ---
Write-Page 'about/' $t.about (Read-Text "templates/about$suffix") 'about'
Write-Page 'contact/' $t.contact (Read-Text "templates/contact$suffix") 'contact'
Write-Page 'search/' $t.search (Read-Text 'templates/search.html') ''
$insta = ($site.instagram | ForEach-Object {
    "    <a href=`"$($_.url)`" target=`"_blank`" rel=`"noopener`"><img src=`"{{root}}assets/images/$($_.image)`" alt=`"$(ConvertTo-Safe $(if ($lang -eq 'en') { $_.altEn } else { $_.alt }))`"></a>"
  }) -join "`n"
Write-Page 'now/' $t.now (Read-Text "templates/now$suffix").Replace('{{instagram}}', $insta) 'now'
# --- Portfolio list and category pages ---
$tiles = ($listed | ForEach-Object {
    $ratio = ([double]$_.thumb.width / [double]$_.thumb.height).ToString('0.###', [Globalization.CultureInfo]::InvariantCulture)
    "<a class=`"tile`" style=`"--r:$ratio`" href=`"{{home}}portfolio/$([uri]::EscapeDataString($_.slug))/`">$(Get-ImageTag $_.thumb '' $true)<span>$(ConvertTo-Safe (Get-Title $_))</span></a>"
  }) -join "`n"
Write-Page '' '' (Read-Text 'templates/home.html').Replace('{{intro}}', (ConvertTo-Safe $t.description)).Replace('{{tiles}}', $tiles) ''
function Get-ListHtml($term) {
  $o = New-Object Collections.Generic.List[string]
  $o.Add("<h1 hidden>{{t.portfolio}}</h1>`n<div class=`"full index`">`n<div class=`"index-side`"><nav class=`"filter`" aria-label=`"{{t.categories}}`"><ul>")
  $on = if ($term) { '' } else { ' class="active" aria-current="true"' }
  $o.Add("<li><a href=`"{{home}}portfolio/`" data-term=`"*`"$on>{{t.all}}</a></li>")
  foreach ($c in $site.categories) {
    $on = if ($c.slug -eq $term) { ' class="active" aria-current="true"' } else { '' }
    $o.Add("<li><a href=`"{{home}}portfolio-category/$($c.slug)/`" data-term=`"$($c.slug)`"$on>$(ConvertTo-Safe (Get-Name $c))</a></li>")
  }
  $o.Add("</ul></nav><img class=`"preview`" alt=`"`" hidden></div>`n<div class=`"years`">")
  foreach ($g in ($listed | Group-Object year | Sort-Object { [int]$_.Name } -Descending)) {
    $rows = @($g.Group | ForEach-Object {
        $hide = if ($term -and $_.categories -notcontains $term) { ' hidden' } else { '' }
        $cats = $_.categories
        $names = @($site.categories | Where-Object { $cats -contains $_.slug } | ForEach-Object { Get-Name $_ }) -join ', '
        "<li data-terms=`"$($cats -join ' ')`"$hide><a href=`"{{home}}portfolio/$([uri]::EscapeDataString($_.slug))/`">$(Get-ImageTag $_.thumb '' $true)<span class=`"name`">$(ConvertTo-Safe (Get-Title $_))</span><span class=`"cats`">$(ConvertTo-Safe $names)</span></a></li>"
      })
    $hide = if (@($rows | Where-Object { $_ -notmatch '" hidden><a' }).Count) { '' } else { ' hidden' }
    $o.Add("<section$hide><h2>$($g.Name)</h2><ul>`n$($rows -join "`n")`n</ul></section>")
  }
  $o.Add("</div>`n</div>")
  $o -join "`n"
}
Write-Page 'portfolio/' $t.portfolio (Get-ListHtml '') 'portfolio'
foreach ($c in $site.categories) { Write-Page "portfolio-category/$($c.slug)/" (Get-Name $c) (Get-ListHtml $c.slug) 'portfolio' }

# --- Portfolio items ---
function Get-GalleryHtml($i) {
  $o = New-Object Collections.Generic.List[string]
  foreach ($g in $i.gallery) {
    switch ($g.type) {
      'video' {
        if ($g.url -notmatch '(?:youtu\.be/|[?&]v=)([\w-]{11})') { throw "Unknown video address in $($i.id): $($g.url)" }
        $o.Add("<div class=`"video`"><iframe src=`"https://www.youtube-nocookie.com/embed/$($Matches[1])`" title=`"$(ConvertTo-Safe (Get-Title $i))`" loading=`"lazy`" allow=`"fullscreen; encrypted-media; picture-in-picture`" allowfullscreen></iframe></div>")
      }
      { $_ -in 'images', 'slider' } {
        $slides = @($g.images | ForEach-Object { "<button type=`"button`" class=`"zoom`">$(Get-ImageTag $_ (Get-Title $i) $true)</button>" })
        if ($_ -eq 'slider') {
          $slides[0] = $slides[0].Replace('class="zoom"', 'class="zoom current"')
          $o.Add("<div class=`"slider`">$($slides -join "`n")<button type=`"button`" class=`"slider-arrow prev`" aria-label=`"{{t.previousImage}}`">$arrowL</button><button type=`"button`" class=`"slider-arrow next`" aria-label=`"{{t.nextImage}}`">$arrowR</button></div>")
        } else { $slides | ForEach-Object { $o.Add($_) } }
      }
      # Many photos: rows of equal height, each photo opens large.
      'photos' {
        $o.Add("<div class=`"photos`">" + ((@($g.images) | ForEach-Object {
          $ratio = ([double]$_.width / [double]$_.height).ToString('0.###', [Globalization.CultureInfo]::InvariantCulture)
          # Small file for small screens, large file where the photo is shown bigger
          $small = [int]($_.width * [Math]::Min([double]1, [Math]::Min([double](480 / $_.height), [double](1000 / $_.width))))
          $set = if ($_.src -like '*.gif' -or $small -ge $_.width) { '' } else { " srcset=`"{{root}}assets/images/$($_.thumb) ${small}w, {{root}}assets/images/$($_.src) $($_.width)w`" sizes=`"(min-width: 992px) 665px, 100vw`"" }
          "<button type=`"button`" class=`"zoom`" style=`"--r:$ratio`" data-full=`"{{root}}assets/images/$($_.src)`"><img src=`"{{root}}assets/images/$($_.thumb)`"$set alt=`"$(ConvertTo-Safe (Get-Title $i))`" loading=`"lazy`"></button>"
        }) -join "`n") + '</div>')
      }
      'file' { $o.Add("<video class=`"video`" controls muted playsinline preload=`"metadata`" src=`"{{root}}assets/images/$($g.src)`"></video>") }
      # The photos of this gallery are still in Google Drive: show the cover image until they are added.
      'drive' { if ($i.image) { $o.Add("<button type=`"button`" class=`"zoom`">$(Get-ImageTag $i.image (Get-Title $i) $false)</button>") } }
    }
  }
  if ($o.Count) { "<div class=`"gallery`">`n$($o -join "`n")`n</div>" } else { '' }
}

for ($n = 0; $n -lt $items.Count; $n++) {
  $i = $items[$n]
  $url = Get-Url "$(if ($lang -eq 'en') { 'en/' })portfolio/$($i.slug)/"
  $head = "<h1>$(ConvertTo-Safe (Get-Title $i))</h1>"
  $text = "<div class=`"project-text`">`n$((Get-Body $i).Trim())`n</div>"
  $links = if (@($i.links).Count) { "<div class=`"project-links`">" + ((@($i.links) | ForEach-Object { "<a href=`"$(ConvertTo-Safe $_.url)`" target=`"_blank`" rel=`"noopener`">$(ConvertTo-Safe (Get-Label $_.label))</a>" }) -join '') + '</div>' } else { '' }
  $share = "<div class=`"share`"><h2>{{t.share}}</h2><a href=`"https://www.facebook.com/sharer.php?u=$([uri]::EscapeDataString($url))`" target=`"_blank`" rel=`"noopener`">Facebook</a></div>"
  $gallery = Get-GalleryHtml $i
  $body = if ($i.layout -eq 'wide') { "$head<div class=`"project-top`">$text$links</div>$share$gallery" }
  else { "<div class=`"project-body`"><div class=`"project-side`">$head$text$links$share</div>$gallery</div>" }
  $prev = if ($n + 1 -lt $items.Count) { "<a href=`"../$([uri]::EscapeDataString($items[$n + 1].slug))/`" rel=`"prev`">$arrowL {{t.previous}}</a>" } else { '<span></span>' }
  $next = if ($n -gt 0) { "<a href=`"../$([uri]::EscapeDataString($items[$n - 1].slug))/`" rel=`"next`">{{t.next}} $arrowR</a>" } else { '<span></span>' }
  $nav = "<nav class=`"project-nav`" aria-label=`"{{t.portfolio}}`"><div>$prev</div><a class=`"all`" href=`"../`" aria-label=`"{{t.allItems}}`">$gridIcon</a><div>$next</div></nav>"
  # Page description: the sentences, without the info lines that start with a square
  $plain = Get-PlainText ([regex]::Replace((Get-Body $i), "<p>$([char]0x25A0).*?</p>", ''))
  if (!$plain) { $plain = (Get-PlainText (Get-Body $i)) -replace "^$([char]0x25A0) [^:]+ : ", '' }
  $desc = if ($plain.Length -gt 150) { $plain.Substring(0, 150) } else { $plain }
  $og = if ($i.image) { $i.image.src } else { '' }
  Write-Page "portfolio/$($i.slug)/" (Get-Title $i) "<article class=`"container project $($i.layout)`">`n$body`n$nav`n</article>" 'portfolio' $desc $og
}

# --- Search index of this language ---
$index = @($items | ForEach-Object {
    [ordered]@{ title = Get-Title $_; url = "$(if ($lang -eq 'en') { 'en/' })portfolio/$([uri]::EscapeDataString($_.slug))/"; thumb = $(if ($_.thumb) { "assets/images/$($_.thumb.src)" } else { '' }); text = Get-PlainText (Get-Body $_) }
  })
Write-Text $(if ($lang -eq 'en') { 'assets/search-index-en.json' } else { 'assets/search-index.json' }) (ConvertTo-Json $index -Compress)
}

# --- Sitemap and GitHub Pages files ---
Write-Text 'sitemap.xml' ("<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`">`n" + (($sitemap | ForEach-Object { "<url><loc>$_</loc></url>" }) -join "`n") + "`n</urlset>`n")
Write-Text 'robots.txt' "User-agent: *`nAllow: /`n`nSitemap: $siteUrl/sitemap.xml`n"
Write-Text '404.html' (Read-Text 'templates/404.html')
Write-Text '.nojekyll' ''
"Built $($sitemap.Count + 2) pages in 2 languages ($($items.Count) portfolio items, $($listed.Count) in the list)."
