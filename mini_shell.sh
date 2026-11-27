#!/bin/bash
# =====================================================
# Mini Unix Shell - Interactive Prompt + Quick Menu
# =====================================================

HISTORY_FILE="${HOME:-.}/.myshell_history"

# Ensure history file exists
touch "$HISTORY_FILE" 2>/dev/null || HISTORY_FILE="./.myshell_history"

# ANSI colors for interactive prompt
CLR_GREEN=$'\033[1;32m'
CLR_CYAN=$'\033[1;36m'
CLR_RESET=$'\033[0m'

# ---------- Helpers ----------
print_header() {
    echo
    echo "===== $1 ====="
}

trim_whitespace() {
    local text="$1"
    text="${text#"${text%%[![:space:]]*}"}"
    text="${text%"${text##*[![:space:]]}"}"
    printf '%s' "$text"
}

strip_quotes() {
    local val="$1"
    if [[ "$val" == \"*\" && "$val" == *\" ]] || [[ "$val" == \'*\' && "$val" == *\' ]]; then
        val="${val:1:${#val}-2}"
    fi
    printf '%s' "$val"
}

read_menu_choice() {
    local prompt="${1:-Enter your choice: }"
    local input
    if ! IFS= read -r -p "$prompt" input; then
        return 1
    fi
    trim_whitespace "$input"
}

record_history() {
    local cmd="$1"
    if [ -n "$cmd" ]; then
        echo "$cmd" >> "$HISTORY_FILE"
    fi
}

run_external_command() {
    local input="$1"
    local status
    bash -c "$input"
    status=$?
    if [ "$status" -ne 0 ]; then
        echo "[Command exited with status $status]"
    fi
}

# ---------- 1. Built-in Shell Commands ----------
show_help() {
    print_header "MINI UNIX SHELL HELP"
    echo "Built-in commands:"
    echo "  help                Show this help message"
    echo "  cd [dir]            Change directory (supports ~, -, or path)"
    echo "  pwd                 Print current working directory"
    echo "  clear               Clear the terminal screen"
    echo "  history             Show previously executed commands"
    echo "  !n                  Re-run command number n from history"
    echo "  export [VAR=VALUE]  Set or list exported environment variables"
    echo "  env                 Display environment variables"
    echo "  menu                Return to the Quick-Action Menu"
    echo "  exit | quit         Exit the Mini Unix Shell"
    echo
    echo "External Unix commands, pipes (|), and redirection (>, >>, <) are supported."
    echo "Examples:"
    echo "  ls -la"
    echo "  ls -la | grep .sh"
    echo "  echo 'Hello Shell' > note.txt"
    echo "  export PROJECT=MiniShell"
    echo "  !1"
}

builtin_cd() {
    local target
    target="$(strip_quotes "$1")"

    if [ -z "$target" ] || [ "$target" = "~" ]; then
        target="${HOME:-/}"
    fi

    if cd "$target" 2>/dev/null; then
        if [ "$1" = "-" ]; then
            pwd
        fi
    else
        echo "cd: cannot access '$target': No such directory or permission denied."
    fi
}

builtin_export() {
    local arg="$1"
    if [ -z "$arg" ]; then
        export -p
        return
    fi

    if [[ "$arg" == *=* ]]; then
        local key="${arg%%=*}"
        local val
        val="$(strip_quotes "${arg#*=}")"
        if [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
            export "$key=$val"
            echo "Exported $key=$val"
        else
            echo "export: '$key': not a valid identifier"
        fi
    else
        if [[ "$arg" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
            export "$arg"
        else
            echo "export: '$arg': not a valid identifier"
        fi
    fi
}

view_history() {
    print_header "COMMAND HISTORY"
    if [ ! -s "$HISTORY_FILE" ]; then
        echo "No commands in history yet."
        return
    fi
    nl -ba "$HISTORY_FILE" 2>/dev/null || cat -n "$HISTORY_FILE"
}

clear_history() {
    : > "$HISTORY_FILE"
    echo "Command history cleared."
}

# Execute one parsed shell line; returns 2 when user requests 'menu'
execute_shell_line() {
    local input="$1"
    local cmd args

    # If input uses pipes, redirection, chaining, or backgrounding, run via bash -c
    case "$input" in
        *\|*|*\>*|*\<*|*\;*|*\&*)
            run_external_command "$input"
            return 0
            ;;
    esac

    read -r cmd args <<< "$input"

    case "$cmd" in
        help)
            show_help
            ;;
        cd)
            # Run cd in current shell so directory change persists
            builtin_cd "$args"
            ;;
        pwd)
            pwd
            ;;
        clear)
            clear
            ;;
        history)
            view_history
            ;;
        export)
            builtin_export "$args"
            ;;
        env)
            if [ -z "$args" ]; then
                env
            else
                run_external_command "$input"
            fi
            ;;
        menu)
            return 2
            ;;
        exit|quit)
            echo "Thank you for using Mini Unix Shell!"
            exit 0
            ;;
        *)
            run_external_command "$input"
            ;;
    esac
    return 0
}

# ---------- 2. Interactive Shell Prompt ----------
run_interactive_shell() {
    print_header "INTERACTIVE SHELL MODE"
    echo "Type 'help' for commands, 'menu' for Quick-Action Menu, or 'exit' to quit."

    local input prompt_str hist_num hist_cmd rc
    while true; do
        prompt_str="${CLR_GREEN}myshell:${CLR_CYAN}$(pwd)${CLR_RESET}> "
        if ! IFS= read -r -p "$prompt_str" input; then
            echo
            echo "Exiting Mini Unix Shell. Goodbye!"
            exit 0
        fi

        input="$(trim_whitespace "$input")"
        if [ -z "$input" ]; then
            continue
        fi

        # Support !n to re-run command number n from history
        if [[ "$input" =~ ^!([0-9]+)$ ]]; then
            hist_num="${BASH_REMATCH[1]}"
            if [ "$hist_num" -le 0 ] 2>/dev/null || [ ! -s "$HISTORY_FILE" ]; then
                echo "History entry !$hist_num not found."
                continue
            fi
            hist_cmd="$(sed -n "${hist_num}p" "$HISTORY_FILE")"
            hist_cmd="$(trim_whitespace "$hist_cmd")"
            if [ -z "$hist_cmd" ]; then
                echo "History entry !$hist_num not found."
                continue
            fi
            echo "Re-running [!$hist_num]: $hist_cmd"
            input="$hist_cmd"
        fi

        record_history "$input"
        execute_shell_line "$input"
        rc=$?
        if [ "$rc" -eq 2 ]; then
            return
        fi
    done
}

# ---------- 3. File & Directory Operations Menu ----------
file_operations_menu() {
    local sub_choice="" dir_name file_name line_text keyword confirm
    local src_path dest_path perm_mode

    while [ "$sub_choice" != "0" ]; do
        print_header "FILE & DIRECTORY OPERATIONS"
        echo "Current Directory: $(pwd)"
        echo "1.  List Files (ls -la)"
        echo "2.  Create Directory (mkdir)"
        echo "3.  Create or Append to a File"
        echo "4.  View File Contents (cat)"
        echo "5.  Search Text in File (grep)"
        echo "6.  Change Directory (cd)"
        echo "7.  Copy File (cp)"
        echo "8.  Move / Rename File (mv)"
        echo "9.  Change File Permissions (chmod)"
        echo "10. Line, Word & Byte Count (wc)"
        echo "11. Delete a File (rm)"
        echo "0.  Back to Main Menu"
        if ! sub_choice="$(read_menu_choice)"; then
            echo
            return
        fi

        case "$sub_choice" in
            1)
                ls -la
                record_history "ls -la"
                ;;
            2)
                read -r -p "Enter new directory name: " dir_name
                if [ -n "$dir_name" ]; then
                    mkdir -p "$dir_name" && echo "Directory '$dir_name' created."
                    record_history "mkdir -p $dir_name"
                else
                    echo "Directory name cannot be empty."
                fi
                ;;
            3)
                read -r -p "Enter file name: " file_name
                if [ -n "$file_name" ]; then
                    echo "Enter text to save (single line):"
                    read -r line_text
                    echo "$line_text" >> "$file_name"
                    echo "Saved to '$file_name'."
                    record_history "echo ... >> $file_name"
                else
                    echo "File name cannot be empty."
                fi
                ;;
            4)
                read -r -p "Enter file name to view: " file_name
                if [ -f "$file_name" ]; then
                    echo "----- $file_name -----"
                    cat "$file_name"
                    record_history "cat $file_name"
                else
                    echo "File '$file_name' not found."
                fi
                ;;
            5)
                read -r -p "Enter file name: " file_name
                read -r -p "Enter text/pattern to search: " keyword
                if [ -f "$file_name" ] && [ -n "$keyword" ]; then
                    grep -n "$keyword" "$file_name" || echo "No matches found."
                    record_history "grep -n $keyword $file_name"
                else
                    echo "Invalid file name or empty search text."
                fi
                ;;
            6)
                read -r -p "Enter directory path: " dir_name
                builtin_cd "$dir_name"
                record_history "cd $dir_name"
                ;;
            7)
                read -r -p "Enter source file name: " src_path
                read -r -p "Enter destination path/name: " dest_path
                if [ -f "$src_path" ] && [ -n "$dest_path" ]; then
                    cp "$src_path" "$dest_path" && echo "Copied '$src_path' to '$dest_path'."
                    record_history "cp $src_path $dest_path"
                else
                    echo "Source file not found or destination is empty."
                fi
                ;;
            8)
                read -r -p "Enter source file/directory name: " src_path
                read -r -p "Enter new name or destination: " dest_path
                if [ -e "$src_path" ] && [ -n "$dest_path" ]; then
                    mv "$src_path" "$dest_path" && echo "Moved/renamed '$src_path' to '$dest_path'."
                    record_history "mv $src_path $dest_path"
                else
                    echo "Source not found or destination is empty."
                fi
                ;;
            9)
                read -r -p "Enter file/directory name: " file_name
                read -r -p "Enter permission mode (e.g., 755, 644, +x): " perm_mode
                if [ -e "$file_name" ] && [ -n "$perm_mode" ]; then
                    chmod "$perm_mode" "$file_name" && echo "Permissions updated for '$file_name' ($perm_mode)."
                    record_history "chmod $perm_mode $file_name"
                else
                    echo "File not found or permission mode is empty."
                fi
                ;;
            10)
                read -r -p "Enter file name: " file_name
                if [ -f "$file_name" ]; then
                    echo "Lines / Words / Bytes / File:"
                    wc "$file_name"
                    record_history "wc $file_name"
                else
                    echo "File '$file_name' not found."
                fi
                ;;
            11)
                read -r -p "Enter file name to delete: " file_name
                if [ -f "$file_name" ]; then
                    read -r -p "Are you sure you want to delete '$file_name'? (y/n): " confirm
                    if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
                        rm "$file_name" && echo "File '$file_name' deleted."
                        record_history "rm $file_name"
                    else
                        echo "Delete cancelled."
                    fi
                else
                    echo "File '$file_name' not found."
                fi
                ;;
            0)
                ;;
            *)
                echo "Invalid choice. Please try again."
                ;;
        esac
    done
}

# ---------- 4. System & Process Info ----------
system_info_menu() {
    local sub_choice=""

    while [ "$sub_choice" != "0" ]; do
        print_header "SYSTEM & PROCESS INFORMATION"
        echo "1. Current User (whoami)"
        echo "2. Current Date & Time (date)"
        echo "3. Working Directory (pwd)"
        echo "4. System Information (uname -a)"
        echo "5. Running Processes (ps)"
        echo "6. Disk Usage (df -h)"
        echo "7. System Uptime (uptime)"
        echo "0. Back to Main Menu"
        if ! sub_choice="$(read_menu_choice)"; then
            echo
            return
        fi

        case "$sub_choice" in
            1) whoami; record_history "whoami" ;;
            2) date; record_history "date" ;;
            3) pwd; record_history "pwd" ;;
            4) uname -a; record_history "uname -a" ;;
            5) ps; record_history "ps" ;;
            6) df -h; record_history "df -h" ;;
            7)
                if command -v uptime >/dev/null 2>&1; then
                    uptime
                else
                    echo "uptime command is not available in this environment."
                fi
                record_history "uptime"
                ;;
            0) ;;
            *) echo "Invalid choice. Please try again." ;;
        esac
    done
}

# ---------- 5. Main Menu ----------
main_menu() {
    local choice="-1"

    while [ "$choice" != "0" ]; do
        print_header "MINI UNIX SHELL - MAIN MENU"
        echo "1. Launch Interactive Shell Prompt (myshell>)"
        echo "2. File & Directory Operations"
        echo "3. System & Process Information"
        echo "4. View Command History"
        echo "5. Clear Command History"
        echo "6. Help"
        echo "0. Exit"
        if ! choice="$(read_menu_choice)"; then
            echo
            echo "Thank you for using Mini Unix Shell!"
            exit 0
        fi

        case "$choice" in
            1) run_interactive_shell ;;
            2) file_operations_menu ;;
            3) system_info_menu ;;
            4) view_history ;;
            5) clear_history ;;
            6) show_help ;;
            0) echo "Thank you for using Mini Unix Shell!" ;;
            *) echo "Invalid choice. Please try again." ;;
        esac
    done
}

# ---------- Entry Point ----------
if [ "$1" = "--prompt" ] || [ "$1" = "-p" ]; then
    run_interactive_shell
fi

main_menu
