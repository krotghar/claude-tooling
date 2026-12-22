#!/usr/bin/env bash
#
# Расставляет симлинки в ~/.claude (домашние) или в конкретный git-воркtree
# (проектные). Идемпотентен — можно гонять повторно на уже размеченном месте.
#
# Два корня:
#   тулинг — каталог этого скрипта (git): home/<язык>/, шаблоны;
#   данные — $CLAUDE_DATA (без git): projects/<П>/, memory/<П>/, home/skills/*,
#            home/CLAUDE.md, fish/*.fish, stacks/<стек>/.
#
# Настройки — переменные окружения или файл local.env рядом со скриптом (его пишет
# инсталлятор, в git он не попадает):
#   CLAUDE_DATA          корень данных (по умолчанию ~/Documents/ai-config)
#   CLAUDE_TOOLING_LANG  язык шаблонов: ru | en (по умолчанию ru)
#   CLAUDE_PROJECTS      папка, где лежат проекты, — необязательна. Если задана,
#                        --home перелинковывает и память проектов оттуда; без неё
#                        память линкует `link.sh <воркtree>`
#
# Использование:
#   link.sh --home
#   link.sh <путь-к-воркtree>
#   link.sh --init <путь-к-воркtree>   # нет обвязки проекта — завести из шаблона
#   link.sh --stacks                   # какие слои под стек есть и что в них
#   link.sh [--init] --stack <стек> [--replace] <путь-к-воркtree> [skills/<имя> agents/<имя> ...]
#                                      # поставить слой: перечисленное или всё
#
# Слой стека — projects/_stacks/<стек>/<язык>/ тулинга и $CLAUDE_DATA/stacks/<стек>/;
# одноимённое берётся из данных. Файл, который в обвязке уже есть, не меняется: строка
# `conflict:`. --replace ставит его поверх, прежний — в .stack-backup/ обвязки. Обвязка,
# созданная этим же вызовом (--init), получает файлы стека вместо общих сразу.
# agents/<имя>.extra.md — не агент, а добавка в конец общего агента <имя>.
#
# Папки с `_` в начале имени (projects/_template, memory/_template) — заготовки,
# а не проекты: их не линкуем.
#
# Windows: запускать из Git Bash. Симлинки там нативные — нужен Developer Mode или
# права администратора. Без них скрипт ставит то, что прав не требует: каталог —
# junction, CLAUDE*.md — файл-импорт `@<путь>`, прочий файл (settings.json) — hardlink
# (не тот диск — копия). Hardlink рвётся, когда файл переписывают заменой (так правит Claude Code):
# повторный запуск это видит и ставит заново, а разошедшийся файл уводит в .bak.
# CLAUDE_TOOLING_NO_SYMLINKS=1 — обходы и при праве на симлинки (для проверки).
#
set -euo pipefail

TOOLING="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# local.env — дефолты; заданные в окружении переменные берут верх.
if [[ -f "$TOOLING/local.env" ]]; then
  env_data="${CLAUDE_DATA:-}" env_projects="${CLAUDE_PROJECTS:-}" env_lang="${CLAUDE_TOOLING_LANG:-}"
  # shellcheck source=/dev/null
  source "$TOOLING/local.env"
  CLAUDE_DATA="${env_data:-${CLAUDE_DATA:-}}"
  CLAUDE_PROJECTS="${env_projects:-${CLAUDE_PROJECTS:-}}"
  CLAUDE_TOOLING_LANG="${env_lang:-${CLAUDE_TOOLING_LANG:-}}"
fi
DATA="${CLAUDE_DATA:-$HOME/Documents/ai-config}"
PROJECTS="${CLAUDE_PROJECTS:-}"
TOOLING_LANG="${CLAUDE_TOOLING_LANG:-ru}"

if [[ ! -d "$TOOLING/home/$TOOLING_LANG" ]]; then
  echo "link.sh: unknown CLAUDE_TOOLING_LANG='$TOOLING_LANG' (no $TOOLING/home/$TOOLING_LANG)" >&2
  exit 1
fi

IS_WINDOWS=""
SYMLINKS=1
case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    IS_WINDOWS=1
    export MSYS=winsymlinks:nativestrict CYGWIN=winsymlinks:nativestrict
    if [[ -n "${CLAUDE_TOOLING_NO_SYMLINKS:-}" ]]; then
      SYMLINKS=""
    else
      probe="$(mktemp -d)"
      touch "$probe/f"
      ln -s "$probe/f" "$probe/l" 2>/dev/null || SYMLINKS=""
      rm -rf "$probe"
    fi
    [[ -n "$SYMLINKS" ]] || echo "No symlink privilege (Developer Mode is off): using junctions, @-imports and hardlinks."
    ;;
esac

# Путь из git (на Windows вида C:/x/y) → путь для операций с файлами (/c/x/y).
to_posix() {
  if [[ -n "$IS_WINDOWS" ]]; then cygpath -u "$1"; else echo "$1"; fi
}

# Ключ проекта в ~/.claude/projects/ — так его считает Claude Code: абсолютный путь
# главного воркtree, все символы кроме [A-Za-z0-9] заменены на '-'. На Windows путь
# берётся в форме C:/x/y.
memory_key() {
  local path="$1"
  [[ -n "$IS_WINDOWS" ]] && path="$(cygpath -m "$path")"
  echo "$path" | sed 's/[^A-Za-z0-9]/-/g'
}

# Содержимое файла-импорта: одна строка `@<путь>`, путь под домашним — через `~`.
# Claude Code раскрывает импорт при загрузке CLAUDE.md; импорт извне проекта он один раз
# спрашивает подтвердить.
import_line() {
  local path home
  path="$(cygpath -m "$1")"
  home="$(cygpath -m "$HOME")"
  [[ "$path" == "$home"/* ]] && path="~${path#"$home"}"
  echo "@${path// /\\ }"
}

# Файл-импорт, поставленный нами (на что бы он ни указывал): ровно одна строка с `@`.
is_import_file() {
  local content
  [[ -f "$1" ]] || return 1
  content="$(cat "$1")"
  [[ "$content" == @* && "$content" != *$'\n'* ]]
}

# На месте цели — то, что поставил обход без симлинков, и оно указывает на target.
is_fallback_link() {
  local target="$1" link_name="$2"
  [[ "$link_name" -ef "$target" ]] && return 0
  is_import_file "$link_name" && [[ "$(cat "$link_name")" == "$(import_line "$target")" ]]
}

# Существующий реальный файл/каталог на месте цели не затираем молча —
# переименовываем в .bak рядом и говорим об этом. Исключение — файл, совпадающий с
# target по содержимому (копия или порванный hardlink): его просто заменяем.
link_one() {
  local target="$1" link_name="$2"
  if [[ -z "$SYMLINKS" && ! -L "$link_name" ]] && is_fallback_link "$target" "$link_name"; then
    echo "  ok: $link_name"
    return
  fi
  if [[ -L "$link_name" ]]; then
    local current target_cmp
    current="$(readlink "$link_name")"
    # На Windows readlink может вернуть другую форму того же пути (/tmp вместо
    # /c/Users/<u>/AppData/Local/Temp) — сравниваем в одной.
    if [[ -n "$IS_WINDOWS" ]]; then
      current="$(cygpath -m "$current")"
      target_cmp="$(cygpath -m "$target")"
    else
      target_cmp="$target"
    fi
    if [[ "$current" == "$target_cmp" ]]; then
      echo "  ok: $link_name"
      return
    fi
    rm "$link_name"
  elif [[ -f "$link_name" ]] && { [[ "$link_name" -ef "$target" ]] || is_import_file "$link_name" ||
    cmp -s "$link_name" "$target"; }; then
    rm "$link_name"
  elif [[ -e "$link_name" ]]; then
    local bak="${link_name}.bak"
    echo "  backup of a real file: $link_name -> $bak"
    mv "$link_name" "$bak"
  fi
  mkdir -p "$(dirname "$link_name")"
  if [[ -n "$SYMLINKS" ]]; then
    ln -s "$target" "$link_name"
    echo "  link: $link_name -> $target"
  elif [[ -d "$target" ]]; then
    # Без конвертации аргументов MSYS иначе примет ключ /J за путь.
    MSYS2_ARG_CONV_EXCL='*' cmd /c mklink /J "$(cygpath -w "$link_name")" "$(cygpath -w "$target")" >/dev/null
    echo "  junction: $link_name -> $target"
  elif [[ "$(basename "$link_name")" == CLAUDE*.md ]]; then
    import_line "$target" >"$link_name"
    echo "  import: $link_name -> $target"
  elif ln "$target" "$link_name" 2>/dev/null; then
    echo "  hardlink: $link_name -> $target"
  else
    cp "$target" "$link_name"
    echo "  copy (hardlink failed — another drive?), re-run after editing: $link_name <- $target"
  fi
}

# Дописывает /<путь> в .git/info/exclude (общий на все воркtree), если строки
# там ещё нет.
ensure_excluded() {
  local worktree="$1" rel="$2"
  local common_dir
  common_dir="$(git -C "$worktree" rev-parse --git-common-dir 2>/dev/null)" || return 0
  case "$common_dir" in
    /* | [A-Za-z]:/*) common_dir="$(to_posix "$common_dir")" ;;
    *) common_dir="$worktree/$common_dir" ;;
  esac
  local exclude_file="$common_dir/info/exclude"
  mkdir -p "$(dirname "$exclude_file")"
  touch "$exclude_file"
  if ! grep -qxF "/$rel" "$exclude_file"; then
    echo "/$rel" >>"$exclude_file"
    echo "  exclude: /$rel"
  fi
}

is_tracked() {
  [[ -n "$(git -C "$1" ls-files -- "$2" 2>/dev/null)" ]]
}

# Прежние версии ставили симлинк и поверх отслеживаемого пути. Такой симлинк, если git
# хранит там не симлинк, убираем и возвращаем путь из git; старая копия — в <путь>.bak.
restore_tracked() {
  local worktree="$1" rel="$2"
  [[ -L "$worktree/$rel" ]] || return 0
  [[ "$(git -C "$worktree" ls-files -s -- "$rel" | head -1)" == 120000* ]] && return 0
  rm "$worktree/$rel"
  git -C "$worktree" checkout -- "$rel"
  echo "  restored from git: $worktree/$rel"
}

link_home() {
  echo "Home symlinks (language: $TOOLING_LANG):"
  link_one "$TOOLING/home/$TOOLING_LANG/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
  # Личные правила — из данных; глобальный CLAUDE.md подключает их импортом.
  [[ -f "$DATA/home/CLAUDE.md" ]] && link_one "$DATA/home/CLAUDE.md" "$HOME/.claude/CLAUDE.personal.md"

  local fish_file
  for fish_file in "$DATA/fish"/*.fish; do
    [[ -f "$fish_file" ]] || continue
    link_one "$fish_file" "$HOME/.config/fish/functions/$(basename "$fish_file")"
  done

  # Скиллы — поштучно: ~/.claude/skills уже занят каталогом приложения. Сначала
  # скиллы тулинга, потом личные из данных.
  local skill_dir
  for skill_dir in "$TOOLING/home/$TOOLING_LANG/skills"/*/ "$DATA/home/skills"/*/; do
    [[ -d "$skill_dir" ]] || continue
    link_one "${skill_dir%/}" "$HOME/.claude/skills/$(basename "$skill_dir")"
  done

  # Скрипты машинного уровня (статус-бар, хуки из live settings) — в ~/.claude/scripts.
  if [[ -d "$TOOLING/home/scripts" ]]; then
    mkdir -p "$HOME/.claude/scripts"
    local script_file
    for script_file in "$TOOLING/home/scripts"/*; do
      [[ -f "$script_file" ]] || continue
      link_one "$script_file" "$HOME/.claude/scripts/$(basename "$script_file")"
    done
  fi

  # Память проектов, чей главный воркtree лежит в $CLAUDE_PROJECTS (если задана).
  # Остальные проекты линкуют память сами, при `link.sh <воркtree>`.
  if [[ -n "$PROJECTS" && -d "$DATA/memory" ]]; then
    local proj_dir proj_name main_worktree
    for proj_dir in "$DATA/memory"/*/; do
      [[ -d "$proj_dir" ]] || continue
      proj_name="$(basename "$proj_dir")"
      [[ "$proj_name" == _* ]] && continue
      main_worktree="$PROJECTS/$proj_name"
      [[ -d "$main_worktree" ]] || continue
      link_one "${proj_dir%/}" "$HOME/.claude/projects/$(memory_key "$main_worktree")/memory"
    done
  fi
}

# Путь в файлы шаблона — через $HOME, если он под домашним каталогом: так строка
# верна и в shell-скрипте, и в markdown.
home_form() {
  local path="$1"
  if [[ "$path" == "$HOME"/* ]]; then
    echo "\$HOME${path#"$HOME"}"
  else
    echo "$path"
  fi
}

# <Project>, <DataRoot>, <ToolingRoot> во всех файлах каталога → имя проекта и корни.
fill_placeholders() {
  local proj_name="$1" dir="$2" data_root tooling_root f
  data_root="$(home_form "$DATA")"
  tooling_root="$(home_form "$TOOLING")"
  # Без sed -i: у BSD и GNU sed он несовместим.
  { grep -rlE '<Project>|<DataRoot>|<ToolingRoot>' "$dir" || true; } | while IFS= read -r f; do
    sed -e "s|<Project>|$proj_name|g" -e "s|<DataRoot>|$data_root|g" \
      -e "s|<ToolingRoot>|$tooling_root|g" "$f" >"$f.tmp"
    cat "$f.tmp" >"$f" && rm "$f.tmp"
  done
}

# Корни слоя стека, главный — первым: данные, потом тулинг.
stack_roots() {
  local root
  for root in "$DATA/stacks/$1" "$TOOLING/projects/_stacks/$1/$TOOLING_LANG"; do
    if [[ -d "$root" ]]; then echo "$root"; fi
  done
}

# Элементы стека: `skills/<имя>`, `agents/<имя>`, `scripts/<файл>` — по строке, без повторов.
stack_items() {
  local root path name
  stack_roots "$1" | while IFS= read -r root; do
    for path in "$root"/skills/*/ "$root"/agents/*.md "$root"/scripts/*; do
      [[ -e "$path" ]] || continue
      path="${path%/}"
      name="${path#"$root"/}"
      case "$name" in agents/*) name="${name%.md}"; name="${name%.extra}" ;; esac
      echo "$name"
    done
  done | sort -u
}

# Файл или каталог элемента в первом корне, где он есть.
stack_source() {
  local stack="$1" item="$2" root path
  while IFS= read -r root; do
    for path in "$root/$item" "$root/$item.md" "$root/$item.extra.md"; do
      if [[ -e "$path" ]]; then
        echo "$path"
        return
      fi
    done
  done < <(stack_roots "$stack")
}

list_stacks() {
  local dir stack item found=""
  while IFS= read -r stack; do
    [[ -n "$stack" ]] || continue
    found=1
    echo "$stack"
    stack_roots "$stack" | while IFS= read -r dir; do
      if [[ -f "$dir/STACK.md" ]]; then echo "  about: $dir/STACK.md"; fi
    done
    stack_items "$stack" | while IFS= read -r item; do
      echo "  $item <- $(stack_source "$stack" "$item")"
    done
  done < <(for dir in "$TOOLING"/projects/_stacks/*/ "$DATA"/stacks/*/; do
    if [[ -d "$dir" ]]; then basename "$dir"; fi
  done | sort -u)
  [[ -n "$found" ]] || echo "No stacks."
}

# Проверка до любых изменений: опечатка не должна оставить обвязку наполовину готовой.
check_stack() {
  local stack="$1" item known
  shift
  if [[ ! "$stack" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || [[ -z "$(stack_roots "$stack")" ]]; then
    echo "link.sh: unknown stack '$stack' (see link.sh --stacks)" >&2
    exit 1
  fi
  known="$(stack_items "$stack")"
  for item in "$@"; do
    if ! grep -qxF -- "$item" <<<"$known"; then
      echo "link.sh: no '$item' in stack '$stack' (see link.sh --stacks)" >&2
      exit 1
    fi
  done
}

# Ставит элементы стека в обвязку проекта. fresh — обвязка создана этим же вызовом:
# одноимённое общее заменяется без вопросов.
install_stack() {
  local proj_name="$1" proj_dir="$2" stack="$3" fresh="$4" replace="$5"
  shift 5
  local items item src rel target staged stage extra marker base origin backup
  origin="$proj_dir/.template-origin"
  marker="<!-- stack: $stack -->"
  backup="$proj_dir/.stack-backup/$(date +%Y%m%d-%H%M%S)"
  if (($#)); then items="$(printf '%s\n' "$@")"; else items="$(stack_items "$stack")"; fi
  stage="$(mktemp -d)"
  echo "Stack '$stack' -> $proj_dir:"
  while IFS= read -r item; do
    [[ -n "$item" ]] || continue
    src="$(stack_source "$stack" "$item")"
    rel="$item" extra=""
    case "$src" in
      *.extra.md) rel="$item.md" extra=1 ;;
      */agents/*.md) rel="$item.md" ;;
    esac
    target="$proj_dir/$rel"
    staged="$stage/$rel"
    mkdir -p "$(dirname "$staged")"

    if [[ -n "$extra" ]]; then
      if [[ -f "$target" ]] && grep -qF -- "$marker" "$target"; then
        echo "  ok: $rel (has the $stack section)"
        continue
      fi
      base="$target"
      [[ -f "$base" ]] || base="$TOOLING/projects/_template/$TOOLING_LANG/$rel"
      if [[ ! -f "$base" ]]; then
        echo "  skip: $rel (no agent to extend)"
        continue
      fi
      { cat "$base"; printf '\n%s\n\n' "$marker"; cat "$src"; } >"$staged"
    else
      cp -R "$src" "$staged"
    fi
    fill_placeholders "$proj_name" "$staged"

    if [[ -e "$target" ]]; then
      if diff -r "$staged" "$target" >/dev/null 2>&1; then
        echo "  ok: $rel"
        continue
      fi
      if [[ -z "$fresh" && -z "$replace" ]]; then
        if grep -qF -- "stack $stack $item " "$origin" 2>/dev/null; then
          echo "  keep: $rel (installed earlier, adapted in the project)"
        else
          echo "  conflict: $rel (already in the project) <- $src"
        fi
        continue
      fi
      if [[ -z "$fresh" ]]; then
        mkdir -p "$(dirname "$backup/$rel")"
        cp -R "$target" "$backup/$rel"
        echo "  backup: $backup/$rel"
      fi
      rm -r "$target"
    fi
    mkdir -p "$(dirname "$target")"
    cp -R "$staged" "$target"
    printf 'stack %s %s %s\n' "$stack" "$item" "$(date +%F)" >>"$origin"
    echo "  installed: $rel <- $src"
  done <<<"$items"
  rm -rf "$stage"
}

# Новая обвязка проекта — копия (не симлинк) projects/_template/<язык>, дальше проект
# специализирует её у себя. В файлах шаблона <Project> заменяется на имя проекта,
# <DataRoot> — на корень данных, <ToolingRoot> — на корень тулинга.
init_project() {
  local proj_name="$1" proj_dir="$2"
  local tpl="$TOOLING/projects/_template/$TOOLING_LANG"
  echo "Project setup '$proj_name' from template ($TOOLING_LANG):"
  mkdir -p "$(dirname "$proj_dir")"
  cp -R "$tpl" "$proj_dir"

  local area
  for area in wiki tasks; do
    mkdir -p "$proj_dir/$area/pages"
    mv "$proj_dir/$area-CLAUDE.md" "$proj_dir/$area/CLAUDE.md"
  done
  local today
  today="$(date +%F)"
  if [[ "$TOOLING_LANG" == ru ]]; then
    printf '# Index\n\nКаталог страниц wiki проекта %s. Схема — `CLAUDE.md` рядом.\n' "$proj_name" >"$proj_dir/wiki/index.md"
    printf '# Log\n\n## [%s] ingest | Заведена wiki\nСхема из шаблона. Страниц пока нет.\n' "$today" >"$proj_dir/wiki/log.md"
    printf '# Tasks index\n\nКаталог документов по задачам проекта %s. Схема — [CLAUDE.md](CLAUDE.md), журнал — [log.md](log.md).\n' "$proj_name" >"$proj_dir/tasks/index.md"
  else
    printf '# Index\n\nCatalog of wiki pages for project %s. Schema — `CLAUDE.md` next to this file.\n' "$proj_name" >"$proj_dir/wiki/index.md"
    printf '# Log\n\n## [%s] ingest | Wiki created\nSchema from the template. No pages yet.\n' "$today" >"$proj_dir/wiki/log.md"
    printf '# Tasks index\n\nCatalog of task documents for project %s. Schema — [CLAUDE.md](CLAUDE.md), log — [log.md](log.md).\n' "$proj_name" >"$proj_dir/tasks/index.md"
  fi
  printf '# Tasks log\n' >"$proj_dir/tasks/log.md"

  fill_placeholders "$proj_name" "$proj_dir"
  printf '%s %s\n' "$today" "$TOOLING_LANG" >"$proj_dir/.template-origin"
  echo "  created: $proj_dir"
}

link_worktree() {
  local worktree="$1" init="$2" stack="$3" replace="$4" fresh=""
  shift 4
  worktree="$(cd "$worktree" && pwd)"

  local main_worktree
  main_worktree="$(git -C "$worktree" worktree list --porcelain | awk '/^worktree /{sub(/^worktree /, ""); print; exit}')"
  if [[ -z "$main_worktree" ]]; then
    echo "link.sh: cannot find the main worktree for $worktree (not a git repository?)" >&2
    exit 1
  fi
  main_worktree="$(to_posix "$main_worktree")"

  local proj_name proj_dir
  proj_name="$(basename "$main_worktree")"
  proj_dir="$DATA/projects/$proj_name"
  if [[ "$proj_name" == _* ]]; then
    echo "link.sh: '$proj_name' is a template name, not a project" >&2
    exit 1
  fi
  [[ -z "$stack" ]] || check_stack "$stack" "$@"
  if [[ ! -d "$proj_dir" ]]; then
    if [[ -z "$init" ]]; then
      echo "link.sh: no project setup for '$proj_name' in $DATA/projects/ (create from template: link.sh --init $worktree)" >&2
      exit 1
    fi
    init_project "$proj_name" "$proj_dir"
    fresh=1
  fi
  [[ -z "$stack" ]] || install_stack "$proj_name" "$proj_dir" "$stack" "$fresh" "$replace" "$@"

  echo "Project symlinks in $worktree (setup: $proj_name):"
  # AGENTS.md прежних версий — ссылку на наш CLAUDE.md — убираем: других агентов нет.
  if [[ "$worktree/AGENTS.md" -ef "$proj_dir/CLAUDE.md" ]] && ! is_tracked "$worktree" AGENTS.md; then
    rm "$worktree/AGENTS.md"
    echo "  removed old link: $worktree/AGENTS.md"
  fi

  # Источник в обвязке : путь в воркtree : локальный двойник, если путь занят git.
  local entry src rel fallback
  for entry in \
    "CLAUDE.md:CLAUDE.md:CLAUDE.local.md" \
    "skills:.claude/skills:" \
    "agents:.claude/agents:" \
    "scripts:.claude/scripts:" \
    "settings.json:.claude/settings.json:.claude/settings.local.json"; do
    IFS=: read -r src rel fallback <<<"$entry"
    # Путь, который проект держит в git, не трогаем: симлинк поверх него git видит как
    # правку (typechange), и её легко закоммитить вместе с личным путём. Claude Code
    # читает CLAUDE.local.md и settings.local.json рядом с основными файлами.
    if is_tracked "$worktree" "$rel"; then
      restore_tracked "$worktree" "$rel"
      if [[ -n "$fallback" ]] && ! is_tracked "$worktree" "$fallback"; then
        echo "  tracked in git, using $fallback: $worktree/$rel"
        rel="$fallback"
      else
        echo "  skip (tracked in git): $worktree/$rel"
        continue
      fi
    fi
    link_one "$proj_dir/$src" "$worktree/$rel"
    ensure_excluded "$worktree" "$rel"
  done

  # .ai-tmp — каталог тяжёлых артефактов агентов (tmp в локальном ворктри,
  # вне iCloud-синк; скилл finish-task его чистит) — только в exclude.
  ensure_excluded "$worktree" ".ai-tmp"

  # Память — по реальному пути главного воркtree, где бы он ни лежал.
  if [[ -d "$DATA/memory/$proj_name" ]]; then
    link_one "$DATA/memory/$proj_name" "$HOME/.claude/projects/$(memory_key "$main_worktree")/memory"
  fi
}

usage() {
  echo "Usage: link.sh --home | --stacks | [--init] [--stack <stack> [--replace]] <worktree-path> [skills/<name> agents/<name> ...]" >&2
  exit 1
}

case "${1:-}" in
  --home)
    link_home
    exit
    ;;
  --stacks)
    list_stacks
    exit
    ;;
esac

init="" stack="" replace=""
while [[ "${1:-}" == --* ]]; do
  case "$1" in
    --init) init=1 ;;
    --stack)
      [[ -n "${2:-}" ]] || usage
      stack="$2"
      shift
      ;;
    --replace) replace=1 ;;
    *) usage ;;
  esac
  shift
done
[[ -n "${1:-}" ]] || usage
worktree="$1"
shift
# Список элементов и --replace имеют смысл только вместе со стеком.
[[ -n "$stack" ]] || { (($# == 0)) && [[ -z "$replace" ]]; } || usage
link_worktree "$worktree" "$init" "$stack" "$replace" "$@"
