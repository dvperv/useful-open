<#
.SYNOPSIS
    Заполняет шаблон данными из TSV-файла и сохраняет результат.
.DESCRIPTION
    Читает файл шаблона, заменяет в нём метки {1}, {2}... на значения из соответствующих колонок
    каждой строки TSV-файла. Результаты объединяются с пустой строкой между ними.
    Для получения справки используйте ключи -Help, --help, -h или /?.
.PARAMETER TemplateFile
    Путь к текстовому файлу с шаблоном.
.PARAMETER DataFile
    Путь к TSV-файлу (разделитель табуляция) без заголовков.
.PARAMETER OutputFile
    (Необязательный) Путь для сохранения результата. Если не указан, вывод идёт в консоль.
.PARAMETER Help
    Показывает эту справочную информацию.
.EXAMPLE
    .\Expand-Template.ps1 -TemplateFile letter.txt -DataFile clients.tsv -OutputFile letters.txt
.EXAMPLE
    .\Expand-Template.ps1 template.txt data.tsv > result.txt
.EXAMPLE
    .\Expand-Template.ps1 -Help
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$TemplateFile,

    [Parameter(Mandatory=$false)]
    [string]$DataFile,

    [string]$OutputFile,

    [Alias("h","/?","--help")]
    [switch]$Help
)

# --- Функция вывода справки ---
function Show-Help {
    Write-Host @"
Формирование заполненных шаблонов на основе TSV-файла.

Использование:
  .\Expand-Template.ps1 -TemplateFile <файл> -DataFile <файл> [-OutputFile <файл>]
  .\Expand-Template.ps1 <файл шаблона> <файл данных> [> файл результата]

Параметры:
  -TemplateFile <путь>   Файл с текстом шаблона, содержащий метки {1}, {2}, ...
  -DataFile      <путь>   TSV-файл (табуляция как разделитель) без заголовков.
                         Каждая строка — набор значений, соответствующих меткам {1}, {2}, ...
  -OutputFile    <путь>   (Необязательно) Файл для сохранения результата.
                         Если не указан, результат выводится в консоль.
  -Help, -h, /?, --help   Показать эту справку.

Примеры:
  1. Базовый вызов:
     .\Expand-Template.ps1 -TemplateFile template.txt -DataFile data.tsv -OutputFile result.txt

  2. Использование короткой формы и перенаправления:
     .\Expand-Template.ps1 template.txt data.tsv > result.txt

  3. Вывод только в консоль:
     .\Expand-Template.ps1 template.txt data.tsv

Формат шаблона:
  Произвольный текст, в котором места подстановки обозначены как {1}, {2}, {3} и т.д.
  Номер соответствует колонке в TSV-файле (нумерация с 1).

Формат данных:
  TSV (Tab-Separated Values) без кавычек, без заголовков. Каждая строка — одна запись.
  Пример (файл data.tsv):
    Иванов Иван	12345	01.03.2025	1500
    Петрова Анна	12346	01.03.2025	2300

Кодировка:
  Входные файлы ожидаются в UTF-8. Выходной файл сохраняется в UTF-8 (с BOM в Windows PowerShell,
  без BOM в PowerShell 7+). При необходимости кодировку можно изменить в скрипте.
"@
    exit 0
}

# --- Если запрошена справка, показать и выйти ---
if ($Help) {
    Show-Help
}

# --- Проверка обязательных параметров ---
if (-not $TemplateFile -or -not $DataFile) {
    Write-Error "Не указаны обязательные параметры: -TemplateFile и -DataFile"
    Show-Help
    exit 1
}

# --- Проверка наличия файлов ---
if (-not (Test-Path -LiteralPath $TemplateFile)) {
    Write-Error "Файл шаблона не найден: $TemplateFile"
    Show-Help
    exit 1
}
if (-not (Test-Path -LiteralPath $DataFile)) {
    Write-Error "Файл данных не найден: $DataFile"
    Show-Help
    exit 1
}

# --- Чтение шаблона (с сохранением переносов строк) ---
try {
    $template = Get-Content -LiteralPath $TemplateFile -Raw -Encoding UTF8
} catch {
    Write-Error "Не удалось прочитать файл шаблона: $_"
    Show-Help
    exit 1
}

# --- Чтение данных TSV построчно ---
$lines = Get-Content -LiteralPath $DataFile -Encoding UTF8
$results = @()
$hasData = $false

foreach ($line in $lines) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    $hasData = $true
    $columns = $line -split "`t"
    $filled = $template

    for ($i = 0; $i -lt $columns.Count; $i++) {
        $placeholder = "{$($i + 1)}"
        $value = $columns[$i]
        $filled = $filled.Replace($placeholder, $value)
    }

    $results += $filled
}

if (-not $hasData) {
    Write-Warning "Файл данных '$DataFile' не содержит ни одной непустой строки. Результат будет пустым."
}

# --- Формирование итогового текста: записи разделены одной пустой строкой ---
$outputText = $results -join "`r`n`r`n"

# --- Сохранение или вывод ---
if ($OutputFile) {
    try {
        # В Windows PowerShell 5.1 -Encoding UTF8 создаёт UTF8 с BOM.
        # Если нужен UTF8 без BOM, используйте (New-Object System.Text.UTF8Encoding $false) и Set-Content.
        $outputText | Out-File -LiteralPath $OutputFile -Encoding UTF8 -Force
        Write-Host "Результат сохранён в файл: $OutputFile"
    } catch {
        Write-Error "Не удалось записать файл: $_"
        exit 1
    }
} else {
    # Просто выводим в стандартный вывод
    $outputText
}