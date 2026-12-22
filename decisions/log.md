# Журнал решений тулинга — хронология

Полная история до 2026-10-28 — в журнале данных (`$CLAUDE_DATA/decisions/log.md`).

## [2026-10-28] tooling-data-layout | тулинг выделен из каталога данных в git-репозиторий
Нейтральное перенесено копией: `link.sh` (два корня, `CLAUDE_DATA`/`CLAUDE_PROJECTS`), `home/CLAUDE.md`, шаблон `home/settings.json`, `projects/_template` (плейсхолдеры `<DataRoot>`/`<ToolingRoot>`), `memory/_template`, схема `decisions/`. Allowlist-`.gitignore`, pre-commit-хук с общими и личными паттернами.

## [2026-10-29] tooling-data-layout | leak guard: авторство не скрывается (решение 6)
Убрана проверка автора на noreply, свой `user.email` в содержимом разрешён; `CLAUDE.md` — «не проектозависимый», а не «обезличенный».

## [2026-10-31] tooling-data-layout | репозиторий публичный, MIT (решение 7)
Перед `--visibility public` — скан утечек по всей истории и PR-рефам. В истории нашлись следы приватного проекта — репо пересоздан с историей без них, старый — private `claude-tooling-old`. Добавлены `LICENSE` (MIT) и строка в allowlist `.gitignore`.

## [2026-11-17] tooling-data-layout | убраны AGENTS.md-симлинки из link.sh (решение 8)
Других агентов, кроме Claude Code, больше нет. Из `link.sh` удалены глобальный `~/.agents/AGENTS.md` (`--home`) и `AGENTS.md` в воркtree. Подробно — в журнале данных.


## [2026-11-17] tooling-data-layout | личные правила — импортом из данных (решение 9)
Глобальный `CLAUDE.md` в конце импортирует `~/.claude/CLAUDE.personal.md`; `link.sh --home` линкует туда `$CLAUDE_DATA/home/CLAUDE.md`, если он есть.

## [2026-11-18] tooling-data-layout | ворктри-линк AGENTS.md возвращён (решение 10)
Глобальный `~/.agents/AGENTS.md` остаётся снятым (Cline выпилен вместе с `rec`, `pi`); `<worktree>/AGENTS.md` в `link.sh` и README возвращён — пересматривает решение 8 в части ворктри.

## [2026-11-18] installer | ИИ-инсталлятор: INSTALL.md, onboard-project, tooling-review
Промпт-инсталлятор поверх `link.sh`, скилл подключения проекта (минимальный `CLAUDE.md` по файлам), скилл разбора истории с предложениями без автоприменения.

## [2026-11-18] project-template | RU/EN деревья, нейтральные памяти (решения 9–11)
`home/`, `projects/_template/`, `memory/_template/` разбиты на `ru/` и `en/`; из памятей убраны личные даты и вкусы, две коммитные памяти удалены. Сверку проекта с шаблоном решили не заводить.

## [2026-11-18] tooling-data-layout | local.env, ключ памяти, Windows (решения 11–13)
`link.sh` читает `local.env`, линкует память по реальному пути воркtree, под Git Bash делает нативные симлинки; `sed -i` убран.

## [2026-11-18] tooling-data-layout | скрипты шаблона без Python, пробелы в путях (решение 14)
`research_edit_guard.sh` на bash, линт ссылок — `scripts/lint_links.sh`; `awk` в хуках не режет путь воркtree на пробеле. Найдено тестом на Windows.

## [2026-11-18] tooling-data-layout | отслеживаемые пути и пути Windows (решения 15–16)
`link.sh` не линкует поверх файлов из git проекта (`CLAUDE.local.md`, `settings.local.json` или пропуск), `onboard-project` это учитывает; guard research-агента сравнивает пути в форме `C:/x/y`. Найдено прогоном `INSTALL.md` на клоне самого тулинга.

## [2026-11-18] installer | установка — из папки проекта (решение 8)
`cd <проект>` и `claude "Install https://github.com/krotghar/claude-tooling following its INSTALL.md"`: Claude клонирует тулинг, ставит и подключает текущий проект; если уже установлен — только подключает. README переписан для людей.

## [2026-11-18] tooling-data-layout | `CLAUDE_PROJECTS` без дефолта (решение 17)
Убрана привязка к `~/StudioProjects`: не задана — `--home` не линкует память, её линкует `link.sh <воркtree>`.

## [2026-11-18] tooling-data-layout | Windows без Developer Mode (решение 18)
Без права на симлинки `link.sh` ставит junction для каталогов, импорт `@<путь>` для `CLAUDE*.md` и hardlink для остальных файлов; PowerShell-версию отвергли — та же привилегия. Порванный правкой hardlink повторный прогон чинит.

## [2026-11-18] tooling-data-layout | `AGENTS.md` в воркtree снят (решение 19)
Других агентов нет, а без симлинков его hardlink рвался от каждой правки `CLAUDE.md`. `link.sh` убирает оставшиеся ссылки прежних версий; командный `AGENTS.md` из git не трогается.

## [2026-11-18] installer | язык — первым вопросом (решение 9)
Команда запуска английская, и прогон установки целиком прошёл на английском. `INSTALL.md` теперь первым сообщением спрашивает ru/en на двух языках и дальше говорит только на выбранном; он же — `CLAUDE_TOOLING_LANG`.

## [2026-11-18] installer | UPDATE.md — обновление уже установленного тулинга (решение 10)
Промпт для старых установок, запуск по URL из любой папки: локальные правки, переклон при несвязанной истории, `pull`, `local.env`, `additionalDirectories`, `link.sh --home`, битые симлинки, перелинковка проектов. `INSTALL.md` на старой установке уходит в него. Обвязку проектов не трогает.
## [2026-11-19] statusline, name-session-hook | скрипты машинного уровня переехали из данных в тулинг (`home/scripts/` → `~/.claude/scripts/`)
По решению пользователя: такие доработки — общий тулинг, место им в git. `link.sh --home` теперь линкует `home/scripts/*` в `~/.claude/scripts/`; live settings переведены на эти пути; в нейтральный шаблон `home/settings.json` добавлены `statusLine` и хук `UserPromptSubmit`. Журнал: страницы из `decisions/` данных переехали сюда.

## [2026-11-19] project-template | вики задач: один тикет = одна папка (решение 12)
`tasks/<номер>/<номер>.md` вместо `pages/<номер>.md`; рабочие артефакты (план, отчёты ревью, исследования, доказательства) — в той же папке тикета, корни plans/reports/research/handoff запрещены. Причина — расползание на четыре корня в реальном проекте. Рядом: линт считает слацами только каталоги тикетов, `research_edit_guard.sh` получил разрешённые каталоги аргументами, `orchestrate` пишет в папку тикета (`.claude/orchestrate/` отвергнут), глобальные правила переведены на новый путь.

## [2026-11-23] tooling-data-layout | `link.sh`: `/.ai-tmp` в exclude ворктри (п. 21)
Каталог тяжёлых доказательств агентов `<ворктри>/.ai-tmp/<номер>/` (tmp, вне iCloud;
проектная конвенция: `$CLAUDE_DATA/decisions/pages/ai-tmp-artifacts.md`) добавляется
`ensure_excluded` при проводке каждого ворктри — в общий на все ворктри
`.git/info/exclude`, без правки проектного gitignore.

## [2026-11-24] orchestrate | планировщик пишет plan.md сам (п. 1)
Read-only `Plan` возвращал план текстом — длинный план обрезается лимитом сообщения и
пересылка частями засоряет контекст оркестратора (refac-задача репо pi). Фаза 1 скилла
переведена на `general-purpose` (opus) с Write: планировщик сам пишет `<задача>/plan.md`
(по частям через `Edit`, если не влезает), возвращает только сводку. Шаблон поправлен в
ru и en; `[[project-template]]` не касался.

## [2026-11-25] tooling-data-layout | данные по умолчанию — `~/Documents/ai-config` (решение 20)
Каталог данных переименован из `claude-config`: он общий для Claude Code и pi-тулинга. Переменная `CLAUDE_DATA` не менялась; старый путь — симлинк на переходный период.

## [2026-11-25] tooling-data-layout | симлинк `claude-config` удалён (решение 20)
Переходный период закрыт; на другой машине симлинк, если есть, удаляется отдельно.

## [2026-11-26] knowledge-routing | журналов решений три: тулинг, общий в данных, по проекту
Глобальный `home/{ru,en}/CLAUDE.md`, `CLAUDE.md`, схема и каталог журнала указывают на `$CLAUDE_DATA/projects/<проект>/decisions/` для проектных решений.

## [2026-11-27] project-template | соавтор в коммитах — `COAUTHOR` в `commit.sh`, вопрос в `onboard-project`
Шаблон `commit.sh` пишет `Co-Authored-By` трейлером только при `COAUTHOR=yes` (дефолт `no`); скилл `commit` и ревьюер смотрят на `CLAUDE.md` проекта; `onboard-project` спрашивает пользователя (новый шаг 3).

## [2026-11-30] project-manager | новый скилл менеджера проекта (п. 1–5)
Собран по сессиям, где агент вёл проект целиком: интервью → требования → роадмап с волнами
параллельности → этапы дочерними сессиями с `/orchestrate` → приёмка → пауза и хэндофф; плюс
тексты задач для трекера. Глобальный (`home/{ru,en}/skills/`), только ручной вызов.

## [2026-12-02] knowledge-routing | документы задач — по ходу работы (правка home/{ru,en}/CLAUDE.md)
Раздел «Задача по номеру»: документ тикета и промежуточные материалы ведутся агентом по ходу
сессии (синк ai-config), `/save-task-context` — финализация по вызову из материалов папки тикета.
Причина — синхронизация доков между машинами ломалась. Страница — [[general:knowledge-routing]] п. 9.

## [2026-12-09] project-template | перенос из pi-обвязки: planner, device-checker, finish-task, правки агентов
Сравнили шаблоны pi и Claude; в шаблон (ru и en) взято: новые `planner`, `device-checker`,
`finish-task`; в `bug-investigator` — запрет записи через Bash, гейт против лишнего репро,
трекер не в браузере; отчёт ревью — в папку задачи. Что не взято — [[project-template]] п. 14.

## [2026-12-22] stack-layers | слои под стек, первый — Android
`projects/_stacks/<стек>/<язык>/` и `$CLAUDE_DATA/stacks/`, `link.sh --stack/--stacks/--replace`, шаг со
стеком в `onboard-project`. Пересмотрены [[project-template]] п. 2 и [[installer]] п. 4. Заодно по той же
постановке: `orchestrate` вызывает и модель ([[orchestrate]] п. 3), «скоуп = постановка» у всех ролей и
`cleanup-branches` ([[project-template]] п. 16–17), декомпозиция из `architect` — в [[project-manager]] п. 6.
