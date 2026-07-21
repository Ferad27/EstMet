$ErrorActionPreference = 'Stop'
Remove-Item Alias:HtmlEncodeText -ErrorAction SilentlyContinue

$workspaceRoot = 'c:\Users\User\Desktop\EstMet Resources_under10MB_resized\EstMet Resources\EstMet'
$productsRoot = Join-Path $workspaceRoot 'products'
$jsonPath = "$env:TEMP\estmet_products_report.json"
$allEntries = Get-Content -Raw -Encoding UTF8 $jsonPath | ConvertFrom-Json
$data = @()
foreach ($entry in $allEntries) {
  if ($entry.images -and $entry.images.Count -gt 0) {
    $data += $entry
  }
}

function HtmlEncodeText([string]$value) { [System.Net.WebUtility]::HtmlEncode($value) }
function U([string]$value) { [System.Uri]::EscapeUriString($value) }
function Normalize([string]$value) { (($value -replace '\s+', ' ').Trim()) }
function Truncate([string]$value, [int]$length = 170) {
  $clean = Normalize $value
  if ($clean.Length -le $length) { return $clean }
  return ($clean.Substring(0, $length).TrimEnd() + '…')
}
function Indent([string]$text, [string]$prefix) {
  $lines = @()
  foreach ($line in ($text -split "`r?`n")) {
    if ($line.Length -gt 0) {
      $lines += $prefix + $line
    }
    else {
      $lines += $line
    }
  }
  return $lines -join "`n"
}
function Get-InfoData([string]$infoPath) {
  $content = Get-Content -Raw -Encoding UTF8 $infoPath
  $lines = $content -split "`r?`n"
  $title = ($lines | Where-Object { $_.Trim() -and $_.Trim() -notmatch '^(По поръчка|Срок на изпълнение|Категория:|Изработка:|Описание)$' } | Select-Object -First 1).Trim()
  $timeLine = ($lines | Where-Object { $_ -match '^Срок на изпълнение' } | Select-Object -First 1)
  $categoryLine = ($lines | Where-Object { $_ -match '^Категория:' } | Select-Object -First 1)
  $makeLine = ($lines | Where-Object { $_ -match '^Изработка:' } | Select-Object -First 1)
  $descIndex = [Array]::IndexOf($lines, 'Описание')
  $description = ''
  if ($descIndex -ge 0) {
    $description = Normalize (($lines[($descIndex + 1)..($lines.Length - 1)] | Where-Object { $_.Trim() }) -join ' ')
  }
  elseif ($lines.Length -gt 1) {
    $metaLines = @($title, $timeLine, $categoryLine, $makeLine) | Where-Object { $_ }
    $metaIndices = @()
    foreach ($metaLine in $metaLines) {
      $metaIndices += [Array]::IndexOf($lines, $metaLine)
    }
    $descStart = ($metaIndices | Measure-Object -Maximum).Maximum
    if ($descStart -ge 0 -and $descStart -lt ($lines.Length - 1)) {
      $description = Normalize (($lines[($descStart + 1)..($lines.Length - 1)] | Where-Object { $_.Trim() -and $_.Trim() -notmatch '^(По поръчка|Срок на изпълнение|Категория:|Изработка:|Описание)$' }) -join ' ')
    }
  }
  [pscustomobject]@{
    raw = $content
    title = $title
    timeLine = $timeLine
    categoryLine = $categoryLine
    makeLine = $makeLine
    description = $description
  }
}

$grouped = $data | Group-Object category
$catalogSections = @()

foreach ($group in $grouped) {
  $sectionKey = if ($group.Name -eq 'Екстериор') { 'exterior' } else { 'interior' }
  $sectionTitle = if ($group.Name -eq 'Екстериор') { 'Екстериорни продукти' } else { 'Интериорни продукти' }
  $sectionLead = if ($group.Name -eq 'Екстериор') {
    'Входни врати, стълбища, арки, тераси, оградни пана и декоративни решения за външна среда.'
  } else {
    'Стълбища, декоративни пейки, свещници, стелажи и мебели с характер за дом, хотел и общи части.'
  }

  $cardBlocks = @()
  foreach ($item in $group.Group | Sort-Object name) {
    $relativeFolder = ($item.path -replace [regex]::Escape($productsRoot + '\'), '')
    $pageHref = U ((Join-Path ('products/' + $relativeFolder) 'index.html') -replace '\\', '/')
    $coverImage = if ($item.images.Count -gt 0) { U ((Join-Path ('products/' + $relativeFolder) $item.images[0]) -replace '\\', '/') } else { '' }
    $info = Get-InfoData (Join-Path $item.path 'Инфо.txt')
    $summary = Truncate $info.description 175
    $chips = @()
    if ($info.makeLine) { $chips += (($info.makeLine -replace '^Изработка:\s*', '') -replace '\s+', ' ').Trim() }
    if ($info.timeLine) { $chips += (($info.timeLine -replace '^Срок на изпълнение:\s*', '') -replace '\s+', ' ').Trim() }
    $chipItems = @()
    foreach ($chip in ($chips | Sort-Object -Unique)) {
      if ($chip) {
        $chipItems += '<li>' + (HtmlEncodeText $chip) + '</li>'
      }
    }
    $chipsHtml = $chipItems -join "`n"
    $meta = '{0} · {1} снимки' -f $group.Name, $item.imageCount
    $search = Normalize (($item.name, $group.Name, $info.timeLine, $info.makeLine, $info.description, ($item.images -join ' '), $relativeFolder) -join ' ')

    $card = @"
<article class="catalog-card" data-product-card data-product-category="$sectionKey" data-product-search="$(HtmlEncodeText $search)">
  <a class="catalog-card__media" href="$pageHref" aria-label="$(HtmlEncodeText $item.name)">
    <img src="$coverImage" alt="$(HtmlEncodeText $item.name)">
  </a>
  <div class="catalog-card__body">
    <p class="catalog-card__meta">$(HtmlEncodeText $meta)</p>
    <h3 class="catalog-card__title"><a href="$pageHref">$(HtmlEncodeText $item.name)</a></h3>
    <p class="catalog-card__text">$(HtmlEncodeText $summary)</p>
    <ul class="catalog-card__chips">
$([string](Indent $chipsHtml '      '))
    </ul>
    <div class="catalog-card__actions">
      <a class="button button--small" href="$pageHref">Отвори продукта</a>
    </div>
  </div>
</article>
"@
    $cardBlocks += $card
  }

  $section = @"
<section id="$sectionKey" class="catalog-section catalog-section--$sectionKey" data-catalog-section data-section-category="$sectionKey">
  <div class="container">
    <header class="catalog-section__header">
      <p class="section-kicker">$(HtmlEncodeText $group.Name)</p>
      <h2>$(HtmlEncodeText $sectionTitle)</h2>
      <p class="section-text">$(HtmlEncodeText $sectionLead)</p>
    </header>
    <p class="catalog-empty" data-section-empty>Няма намерени продукти по избраните критерии.</p>
    <div class="catalog-grid">
$([string](Indent ($cardBlocks -join "`n") '      '))
    </div>
  </div>
</section>
"@
  $catalogSections += $section
}

$catalogHtml = @"
<!DOCTYPE html>
<html lang="bg">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta name="description" content="Пълен продуктов каталог на EstMet с екстериорни и интериорни метални изделия по поръчка.">
  <meta name="robots" content="index, follow">
  <title>EstMet | Продукти</title>
  <link rel="stylesheet" href="css/style.css">
</head>
<body class="catalog-page">
  <!-- Header -->
  <header class="site-header">
    <div class="site-header__top">
      <div class="container site-header__top-inner">
        <p class="site-header__tagline">Пълен каталог с реални продукти</p>
        <ul class="site-header__meta" aria-label="Кратка информация за контакт">
          <li><a href="tel:+359894291754">089 429 1754</a></li>
          <li><a href="tel:+359892964066">089 296 4066</a></li>
          <li>Понеделник - Петък 08:00 - 16:30</li>
        </ul>
      </div>
    </div>
    <div class="container site-header__bar">
      <a class="brand" href="index.html" aria-label="EstMet начална страница">
        <img src="logo/logo.png" alt="Лого на EstMet">
        <span class="brand__copy">
          <strong>ESTMET</strong>
          <small>ESTHETICS OF METAL</small>
        </span>
      </a>
      <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="primary-navigation">
        <span class="nav-toggle__label">Меню</span>
        <span class="nav-toggle__icon" aria-hidden="true"></span>
      </button>
      <nav id="primary-navigation" class="site-nav" aria-label="Основна навигация">
        <a href="index.html#hero">Начало</a>
        <a href="index.html#presentation">За фирмата</a>
        <a href="products.html">Продукти</a>
        <a href="index.html#featured-products">Представени</a>
        <a href="index.html#contact">Контакт</a>
      </nav>
      <a class="button button--ghost site-header__cta" href="index.html#contact">Запитване</a>
    </div>
  </header>

  <main>
    <!-- Catalog Hero -->
    <section class="catalog-hero section-shell">
      <div class="container catalog-hero__grid">
        <div class="catalog-hero__copy">
          <p class="section-kicker">Продуктов каталог</p>
          <h1>Каталогът на EstMet е структуриран като корпоративно портфолио, не като обикновена галерия.</h1>
          <p class="catalog-hero__lead">Използваме реалните папки в products, за да разделим екстериорните и интериорните изделия, да улесним търсенето и да подадем директен път към всяка отделна продуктова страница.</p>
          <p class="catalog-summary" data-catalog-summary>Показани са всички 32 продукта.</p>
        </div>
        <div class="catalog-toolbar">
          <div class="catalog-search">
            <label for="catalog-search">Търсене по продукт, материал или описание</label>
            <input id="catalog-search" data-catalog-search type="search" placeholder="Например: врата, ковано желязо, стълбище">
          </div>
          <div>
            <p class="catalog-filter-label">Филтър по категория</p>
            <div class="catalog-filters" role="tablist" aria-label="Категории продукти">
              <button class="catalog-filter is-active" type="button" data-catalog-filter="all">Всички</button>
              <button class="catalog-filter" type="button" data-catalog-filter="exterior">Екстериор</button>
              <button class="catalog-filter" type="button" data-catalog-filter="interior">Интериор</button>
            </div>
          </div>
        </div>
      </div>
    </section>

$([string](Indent ($catalogSections -join "`n") '  '))

    <!-- Empty state -->
    <section class="catalog-section">
      <div class="container">
        <p class="catalog-empty" data-catalog-empty>Не са намерени продукти с тези критерии.</p>
      </div>
    </section>
  </main>

  <!-- Footer -->
  <footer class="site-footer">
    <div class="container footer-grid">
      <a class="brand brand--footer" href="index.html" aria-label="EstMet начална страница">
        <img src="logo/logo.png" alt="Лого на EstMet">
        <span class="brand__copy">
          <strong>ESTMET</strong>
          <small>ESTHETICS OF METAL</small>
        </span>
      </a>
      <nav class="footer-nav" aria-label="Бързи връзки">
        <a href="index.html#presentation">За фирмата</a>
        <a href="index.html#categories">Категории</a>
        <a href="index.html#featured-products">Продукти</a>
        <a href="index.html#contact">Контакт</a>
      </nav>
      <div class="footer-contact">
        <a href="tel:+359894291754">089 429 1754</a>
        <a href="tel:+359892964066">089 296 4066</a>
        <span>гр. Гоце Делчев, ул. Драма 50</span>
      </div>
      <p class="footer-copy">© 2026 EstMet. Всички права запазени.</p>
    </div>
  </footer>

  <script src="js/main.js" defer></script>
  <script src="js/products.js" defer></script>
</body>
</html>
"@

[System.IO.File]::WriteAllText((Join-Path $workspaceRoot 'products.html'), $catalogHtml, (New-Object System.Text.UTF8Encoding($false)))

foreach ($item in $data | Sort-Object category, name) {
  $infoPath = Join-Path $item.path 'Инфо.txt'
  $info = Get-InfoData $infoPath
  $images = Get-ChildItem -Path $item.path -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png|webp|gif)$' } | Sort-Object Name
  if (-not $images) { continue }

  $relativeFolder = ($item.path -replace [regex]::Escape($productsRoot + '\'), '')
  $pagePath = Join-Path $item.path 'index.html'
  $categoryLabel = $item.category
  $folderLink = if ($item.category -eq 'Екстериор') { '../../../products.html#exterior' } else { '../../../products.html#interior' }
  $pageUp = '../../../'
  $productHref = U ((Join-Path ('../../../products/' + $relativeFolder) 'index.html') -replace '\\', '/')
  $coverImage = U ($images[0].FullName.Substring($item.path.Length + 1) -replace '\\', '/')

  $slideItems = @()
  $thumbItems = @()
  foreach ($image in $images) {
    $relativeImage = U ($image.FullName.Substring($item.path.Length + 1) -replace '\\', '/')
    $slideItems += @"
        <figure class="product-panel__slide" data-gallery-slide>
          <img src="$relativeImage" alt="$(HtmlEncodeText $info.title)">
        </figure>
"@
    $thumbItems += @"
        <li>
          <button type="button" class="product-panel__thumb" data-gallery-thumb aria-label="Покажи снимка $(HtmlEncodeText $image.BaseName)">
            <img src="$relativeImage" alt="$(HtmlEncodeText $info.title)">
          </button>
        </li>
"@
  }

  $related = $data | Where-Object { $_.category -eq $item.category -and $_.path -ne $item.path } | Sort-Object name | Select-Object -First 3
  $relatedHtml = @()
  foreach ($rel in $related) {
    $relRelative = ($rel.path -replace [regex]::Escape($productsRoot + '\'), '')
    $relHref = U ((Join-Path ('../../../products/' + $relRelative) 'index.html') -replace '\\', '/')
    $relInfo = Get-InfoData (Join-Path $rel.path 'Инфо.txt')
    $relImages = Get-ChildItem -Path $rel.path -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png|webp|gif)$' } | Sort-Object Name
    $relCover = U ($relImages[0].FullName.Substring($rel.path.Length + 1) -replace '\\', '/')
    $relatedHtml += @"
        <article class="product-related__card">
          <a href="$relHref"><img src="$relCover" alt="$(HtmlEncodeText $relInfo.title)"></a>
          <div>
            <h3><a href="$relHref">$(HtmlEncodeText $relInfo.title)</a></h3>
            <p>$(HtmlEncodeText (Truncate $relInfo.description 120))</p>
          </div>
        </article>
"@
  }

  $descriptionLines = $info.raw -split "`r?`n"
  $descIndex = [Array]::IndexOf($descriptionLines, 'Описание')
  $descriptionHtml = @()
  if ($descIndex -ge 0) {
    $descriptionText = ($descriptionLines[($descIndex + 1)..($descriptionLines.Length - 1)] | Where-Object { $_.Trim() }) -join "`n`n"
    $paragraphs = $descriptionText -split "`n\s*`n"
    foreach ($paragraph in $paragraphs) {
      $descriptionHtml += '<p>' + (HtmlEncodeText (Normalize $paragraph)) + '</p>'
    }
  }

  $specItems = @()
  if ($info.timeLine) { $specItems += '<li><span>Срок</span><strong>' + (HtmlEncodeText (($info.timeLine -replace '^Срок на изпълнение:\s*', '') -replace '\s+', ' ').Trim()) + '</strong></li>' }
  if ($info.categoryLine) { $specItems += '<li><span>Категория</span><strong>' + (HtmlEncodeText (($info.categoryLine -replace '^Категория:\s*', '') -replace '\s+', ' ').Trim()) + '</strong></li>' }
  if ($info.makeLine) { $specItems += '<li><span>Изработка</span><strong>' + (HtmlEncodeText (($info.makeLine -replace '^Изработка:\s*', '') -replace '\s+', ' ').Trim()) + '</strong></li>' }
  $specItems += '<li><span>Размер</span><strong>По поръчка</strong></li>'
  $specItems += '<li><span>Персонализация</span><strong>Детайл, цвят и технология по желание</strong></li>'

  $productHtml = @"
<!DOCTYPE html>
<html lang="bg">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta name="description" content="$(HtmlEncodeText (Truncate $info.description 150))">
  <meta name="robots" content="index, follow">
  <title>$(HtmlEncodeText $info.title) | EstMet</title>
  <link rel="stylesheet" href="${pageUp}css/style.css">
</head>
<body class="product-page">
  <!-- Header -->
  <header class="site-header">
    <div class="site-header__top">
      <div class="container site-header__top-inner">
        <p class="site-header__tagline">$(HtmlEncodeText $categoryLabel) продукт от каталога EstMet</p>
        <ul class="site-header__meta" aria-label="Кратка информация за контакт">
          <li><a href="tel:+359894291754">089 429 1754</a></li>
          <li><a href="tel:+359892964066">089 296 4066</a></li>
          <li>Понеделник - Петък 08:00 - 16:30</li>
        </ul>
      </div>
    </div>
    <div class="container site-header__bar">
      <a class="brand" href="${pageUp}index.html" aria-label="EstMet начална страница">
        <img src="${pageUp}logo/logo.png" alt="Лого на EstMet">
        <span class="brand__copy">
          <strong>ESTMET</strong>
          <small>ESTHETICS OF METAL</small>
        </span>
      </a>
      <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="primary-navigation">
        <span class="nav-toggle__label">Меню</span>
        <span class="nav-toggle__icon" aria-hidden="true"></span>
      </button>
      <nav id="primary-navigation" class="site-nav" aria-label="Основна навигация">
        <a href="${pageUp}index.html#hero">Начало</a>
        <a href="${pageUp}index.html#presentation">За фирмата</a>
        <a href="${pageUp}products.html">Продукти</a>
        <a href="${pageUp}index.html#contact">Контакт</a>
      </nav>
      <a class="button button--ghost site-header__cta" href="${pageUp}index.html#contact">Запитване</a>
    </div>
  </header>

  <main>
    <!-- Breadcrumb -->
    <section class="section section-shell product-page__hero">
      <div class="container">
        <nav aria-label="Breadcrumb">
          <ol class="product-breadcrumb">
            <li><a href="${pageUp}index.html">Начало</a></li>
            <li><a href="${pageUp}products.html">Продукти</a></li>
            <li><a href="$folderLink">$(HtmlEncodeText $categoryLabel)</a></li>
            <li aria-current="page">$(HtmlEncodeText $info.title)</li>
          </ol>
        </nav>
        <div class="product-layout">
          <section class="product-panel" data-product-gallery>
            <figure class="product-panel__main">
              <img data-gallery-main src="$coverImage" alt="$(HtmlEncodeText $info.title)">
            </figure>
            <div class="product-panel__slider" hidden>
              <div class="product-panel__slider-track">
$([string](Indent ($slideItems -join "`n") '                '))
              </div>
            </div>
            <ul class="product-panel__thumbs">
$([string](Indent ($thumbItems -join "`n") '              '))
            </ul>
            <div class="product-panel__controls" aria-label="Управление на галерията">
              <button type="button" class="button button--small" data-gallery-prev>Предишна снимка</button>
              <button type="button" class="button button--small" data-gallery-next>Следваща снимка</button>
            </div>
          </section>

          <aside class="product-info">
            <header class="product-info__header">
              <p class="section-kicker">$(HtmlEncodeText $categoryLabel) продукт</p>
              <h1 class="product-info__title">$(HtmlEncodeText $info.title)</h1>
              <div class="product-info__meta">
                <span>$(HtmlEncodeText $item.imageCount) снимки</span>
                <span>$(HtmlEncodeText $categoryLabel)</span>
              </div>
            </header>

            <div class="product-copy">
              <article class="product-copy__section">
                <h2>Описание</h2>
$([string](Indent ($descriptionHtml -join "`n") '                '))
              </article>

              <article class="product-specs">
                <h2 class="product-specs__title">Характеристики</h2>
                <ul>
$([string](Indent ($specItems -join "`n") '                  '))
                </ul>
              </article>

              <article class="product-contact">
                <h2>Запитване</h2>
                <p class="product-contact__text">Всеки артикул се изработва по поръчка и по договорка. При запитване приложете избрания продукт и желаните изменения по размер, цвят или материал.</p>
                <div class="product-contact__actions">
                  <a class="button" href="${pageUp}index.html#contact">Изпрати запитване</a>
                  <a class="button button--outline" href="tel:+359894291754">089 429 1754</a>
                </div>
              </article>
            </div>
          </aside>
        </div>
      </div>
    </section>

    <!-- Similar products -->
    <section class="section section--light product-related">
      <div class="container">
        <div class="section-heading">
          <p class="section-kicker">Подобни продукти</p>
          <h2>Сходни изделия от същата категория</h2>
          <p class="section-text">Подбор от реални продукти в същото направление, за да се движи потребителят естествено между близки решения.</p>
        </div>
        <div class="product-related__grid">
$([string](Indent ($relatedHtml -join "`n") '          '))
        </div>
      </div>
    </section>
  </main>

  <!-- Footer -->
  <footer class="site-footer">
    <div class="container footer-grid">
      <a class="brand brand--footer" href="${pageUp}index.html" aria-label="EstMet начална страница">
        <img src="${pageUp}logo/logo.png" alt="Лого на EstMet">
        <span class="brand__copy">
          <strong>ESTMET</strong>
          <small>ESTHETICS OF METAL</small>
        </span>
      </a>
      <nav class="footer-nav" aria-label="Бързи връзки">
        <a href="${pageUp}index.html#presentation">За фирмата</a>
        <a href="${pageUp}products.html">Каталог</a>
        <a href="${pageUp}index.html#contact">Контакт</a>
      </nav>
      <div class="footer-contact">
        <a href="tel:+359894291754">089 429 1754</a>
        <a href="tel:+359892964066">089 296 4066</a>
        <span>гр. Гоце Делчев, ул. Драма 50</span>
      </div>
      <p class="footer-copy">© 2026 EstMet. Всички права запазени.</p>
    </div>
  </footer>

  <script src="${pageUp}js/main.js" defer></script>
  <script src="${pageUp}js/product-page.js" defer></script>
</body>
</html>
"@

  [System.IO.File]::WriteAllText($pagePath, $productHtml, (New-Object System.Text.UTF8Encoding($false)))
}

Write-Output "Generated products.html and $($data.Count) product pages."