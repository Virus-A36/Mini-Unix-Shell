# Mini Unix Shell

A hybrid interactive Unix command interpreter and menu-driven system utility in pure Bash: one script, zero dependencies.

## Table of Contents
- [Overview](#overview)
- [Features](#features)
- [Demo](#demo)
- [Getting Started](#getting-started)
- [How to Use](#how-to-use)
- [Project Structure](#project-structure)
- [How It Works](#how-it-works)
- [Unix Commands Demonstrated](#unix-commands-demonstrated)
- [OS Concepts Demonstrated](#os-concepts-demonstrated)
- [Testing](#testing)
- [Limitations and Future Work](#limitations-and-future-work)
- [Author](#author)

---

## Overview

**Mini Unix Shell** is a lightweight, dual-mode shell utility written entirely as a single Bash shell script (`mini_shell.sh`). It was built for Operating Systems coursework to demonstrate shell command interpretation, process execution, pipelines, I/O redirection, environment management, and standard Unix file/system utilities without a compiler or external packages.

The project offers two ways to work inside one script:
1. **Interactive Shell Mode (`myshell:<dir>> `)** — a colored command-line prompt supporting built-ins, external Unix commands, pipes (`|`), redirection (`>`, `>>`, `<`), and `!n` history replay.
2. **Quick-Action Menu** — guided submenus for file management and system monitoring without having to memorize flags.

---

## Features

| Feature | Description |
| :--- | :--- |
| **Dual-mode interface** | Switch seamlessly between the interactive `myshell>` prompt and the numbered Quick-Action Menu. |
| **Colored prompt** | Displays `myshell:` in bold green and the current working directory in bold cyan using ANSI escape codes. |
| **Session-persistent built-ins** | `cd` (with `~`, `-`, quoted paths) and `export` / `env` run in the parent shell process so state persists. |
| **Pipes & I/O redirection** | Supports pipelines (`\|`), output/append/input redirection (`>`, `>>`, `<`), chaining (`;`), and backgrounding (`&`). |
| **Command history & `!n` replay** | Logs commands to `~/.myshell_history` (fallback `./.myshell_history`), views numbered history, clears history, and re-runs entry `n` via `!n`. |
| **File & directory submenu** | Guided actions for `ls -la`, `mkdir -p`, file append, `cat`, `grep -n`, `cd`, `cp`, `mv`, `chmod`, `wc`, and confirmed `rm`. |
| **System & process submenu** | Quick checks for `whoami`, `date`, `pwd`, `uname -a`, `ps`, `df -h`, and `uptime`. |
| **EOF & input handling** | Trims whitespace/CR (`\r`), validates inputs, and exits cleanly on `Ctrl+D` (EOF) without infinite loops. |
| **Zero dependencies** | Requires only Bash (`#!/bin/bash`). No compiler or third-party libraries needed. |

---

## Demo

```text
===== MINI UNIX SHELL - MAIN MENU =====
1. Launch Interactive Shell Prompt (myshell>)
2. File & Directory Operations
3. System & Process Information
4. View Command History
5. Clear Command History
6. Help
0. Exit
Enter your choice: 1

===== INTERACTIVE SHELL MODE =====
Type 'help' for commands, 'menu' for Quick-Action Menu, or 'exit' to quit.
myshell:/path/to/mini-unix-shell> export COURSE=OS_Lab
Exported COURSE=OS_Lab
myshell:/path/to/mini-unix-shell> env | grep COURSE
COURSE=OS_Lab
myshell:/path/to/mini-unix-shell> ls -la | grep .sh
-rwxr-xr-x 1 Farid 197121 14480 Nov 28 01:22 mini_shell.sh
myshell:/path/to/mini-unix-shell> history
     1	ls -la
     2	export COURSE=OS_Lab
     3	env | grep COURSE
     4	ls -la | grep .sh
     5	history
myshell:/path/to/mini-unix-shell> !1
Re-running [!1]: ls -la
```

---

## Getting Started

### Requirements
- Linux, macOS, WSL, or a Unix-like terminal on Windows such as **Git Bash**
- **Bash** (pre-installed on almost every Unix-like environment)

### 1. Get the project
```bash
git clone https://github.com/Virus-A36/mini-unix-shell.git
cd mini-unix-shell
```

### 2. Make the script executable
```bash
chmod +x mini_shell.sh
```

### 3. Run the shell
Start with the Quick-Action Main Menu:
```bash
./mini_shell.sh
```
*(Or `bash mini_shell.sh`)*

Jump directly into the interactive `myshell>` prompt using `--prompt` (or `-p`):
```bash
./mini_shell.sh --prompt
```

---

## How to Use

### Main Menu Options
- **`1`** — Launch the interactive `myshell:<pwd>> ` command prompt
- **`2`** — Open **File & Directory Operations** (`ls`, `mkdir`, append text, `cat`, `grep`, `cd`, `cp`, `mv`, `chmod`, `wc`, `rm`)
- **`3`** — Open **System & Process Information** (`whoami`, `date`, `pwd`, `uname -a`, `ps`, `df -h`, `uptime`)
- **`4`** — View saved command history
- **`5`** — Clear saved command history
- **`6`** — Display built-in commands and examples
- **`0`** — Exit the program

### Interactive Prompt Built-ins
| Command | Action |
| :--- | :--- |
| `help` | Show built-in commands and usage examples |
| `cd [dir]` | Change directory (supports `~`, `-`, and quoted paths) |
| `pwd` | Print current working directory |
| `clear` | Clear the terminal screen |
| `history` | List numbered commands from the history file |
| `!n` | Re-run command number `n` from history |
| `export [VAR=VALUE]` | Export an environment variable or list exported variables |
| `env` | Display environment variables |
| `menu` | Return to the Main Menu |
| `exit` / `quit` | Exit the Mini Unix Shell |

### History File
Commands are appended to `~/.myshell_history` (or `./.myshell_history` if `$HOME` is not writable). Choose **`5`** in the Main Menu to clear the history file.

---

## Project Structure

```text
mini-unix-shell/
├── mini_shell.sh                    # Complete Mini Unix Shell script (prompt + menus)
├── README.md                        # GitHub project documentation
├── REPORT.md                        # Academic project report (Markdown)
├── Mini_Unix_Shell_Report_Final.docx # Formatted Word report with embedded screenshots
└── .gitignore                       # Ignores history, temporary test files, and Word lock files
```

---

## How It Works

| Function | Purpose |
| :--- | :--- |
| `print_header` | Prints formatted `===== SECTION =====` banners. |
| `trim_whitespace` | Removes leading/trailing whitespace (including `\r`) using Bash parameter expansion. |
| `strip_quotes` | Strips matching surrounding single or double quotes for `cd` and `export` arguments. |
| `read_menu_choice` | Reads menu input safely with EOF detection so menu loops exit cleanly on `Ctrl+D`. |
| `record_history` | Appends non-empty commands to `$HISTORY_FILE`. |
| `run_external_command` | Executes external commands, pipelines, and redirections via `bash -c` and reports non-zero exit statuses. |
| `builtin_cd` | Runs `cd` directly in the parent shell so working directory changes persist across commands. |
| `builtin_export` | Validates variable identifiers (`^[A-Za-z_][A-Za-z0-9_]*$`) and exports variables in the current shell. |
| `view_history` / `clear_history` | Displays numbered entries (`nl -ba` / `cat -n`) or truncates `$HISTORY_FILE`. |
| `execute_shell_line` | Routes operator-based commands (`\|`, `>`, `<`, `;`, `&`) to `bash -c` and dispatches single-word built-ins. |
| `run_interactive_shell` | Runs the colored REPL prompt and handles `!n` history expansion with `sed`. |
| `file_operations_menu` | Implements the 11-option File & Directory Operations submenu. |
| `system_info_menu` | Implements the 7-option System & Process Information submenu. |
| `main_menu` | Top-level `case` menu loop and entry-point dispatcher (`--prompt` / `-p`). |

---

## Unix Commands Demonstrated

```bash
ls -la                 # list files with permissions, owner, size, and timestamps
mkdir -p demo_dir      # create directories safely
cat note.txt           # display file contents
grep -n "OS" note.txt  # search text with line numbers
cp a.txt b.txt         # copy files
mv b.txt c.txt         # move or rename files
chmod 644 c.txt        # update file permissions
wc c.txt               # count lines, words, and bytes
rm c.txt               # remove files (with confirmation in menu)
whoami && date         # inspect current user and timestamp
uname -a && ps         # inspect kernel info and active processes
df -h                  # inspect filesystem disk usage
```

---

## OS Concepts Demonstrated

- **Shell as a command interpreter**: Executes via `#!/bin/bash`, parsing user input into built-ins vs. external commands.
- **Process & subshell isolation**: Demonstrates why `cd` and `export` must execute in the parent shell process while external commands and pipelines run in a child `bash -c` subshell.
- **Standard I/O, pipes, and redirection**: Connects processes via `|` and redirects streams using `>`, `>>`, `<`.
- **File permissions & metadata**: Modifies mode bits with `chmod` and inspects permissions/counts with `ls -la` and `wc`.
- **Persistence & environment state**: Reads/writes `~/.myshell_history` and propagates exported variables to child processes (`env`).
- **Control structures & input validation**: Uses `while`, `case`, `if/elif/else`, regex matching (`=~`), and EOF detection (`read` exit status).

---

## Testing

Verified using Git Bash (`bash -n` syntax check and piped functional runs):

| Test | Expected Result | Result |
| :--- | :--- | :--- |
| Syntax check (`bash -n mini_shell.sh`) | Exit code `0`, no syntax errors | Passed |
| Main Menu exit (`0`) & EOF handling | Clean exit without infinite loop | Passed |
| `export TEST_VAR="HelloShell"` + `env \| grep TEST_VAR` | `TEST_VAR=HelloShell` visible in child process | Passed |
| History replay (`!1`) | Resolves entry `1` from history and re-executes it | Passed |
| Pipe execution (`echo hello \| tr a-z A-Z`) | Outputs `HELLO` | Passed |
| File Operations (`mkdir`, write, `cp`, `mv`, `chmod 644`, `wc`, `rm`) | All operations succeed and report status | Passed |
| System Info (`df -h`, `uptime` fallback) | Displays disk usage; prints fallback message when `uptime` is absent in Git Bash | Passed |

---

## Limitations and Future Work

- Uses `bash -c` for external commands and pipelines rather than implementing a raw C tokenizer with `fork()`/`execvp()`/`pipe()`.
- No custom `alias` command or interactive tab-completion inside `read -r`.
- `uptime` depends on host environment availability (handled with a fallback message in Git Bash on Windows).

**Planned improvements:**
- Custom command aliases (`alias` / `unalias`)
- Interactive line editing and tab auto-completion (`read -e`)
- Background job management (`jobs`, `fg`, `bg`)
- Companion C implementation using `fork()`, `execvp()`, `waitpid()`, and `pipe()` system calls

---

## Author

**Md. Farid Mia**  
GitHub: [@Virus-A36](https://github.com/Virus-A36)  
*Operating Systems Lab Project — Mini Unix Shell*
