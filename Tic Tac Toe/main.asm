
bits 16
org 0x7C00

start:
    jmp main


; char in al
putc:
    pusha
    mov ah, 0x0E
    mov bh, 0
    int 0x10
    popa
    ret

puts:
.loop:
    lodsb
    or al, al
    jz .done
    call putc
    jmp .loop
.done:
    ret


main:
    cli
    cld

    xor ax, ax
    mov ss, ax
    mov sp, 0xFFFE
    mov ds, ax

    sti

reset_game:
    push ds
    pop es
    cld
    mov di, moves_played
    xor al, al
    stosb
    mov al, ' '
    mov cx, 9
    rep stosb
    xor al, al
    mov cx, 8
    rep stosb
    mov byte [current_player], 'X'

main_loop:
    call print_board
    mov al, [current_player]
    call putc
    mov si, move
    call puts
    mov byte [selected_move], 0

.read_key:
    mov ah, 0x00
    int 0x16                    ; keyboard interrupt
    test al, al                 ; al: ASCII character
    jz .read_key                 ; no character to print

    cmp al, 'c'
    je reset_game
    cmp al, 0x0D                ; new line feed
    je handle_enter
    cmp al, 0x08
    je .backspace

    cmp al, '1'
    jb .read_key
    cmp al, '9'
    ja .read_key

    cmp byte [selected_move], 0
    jne .read_key

    mov [selected_move], al
    call putc
    jmp .read_key

.backspace:
    cmp byte [selected_move], 0
    je .read_key
    mov al, 0x08
    call putc
    mov al, ' '
    call putc
    mov al, 0x08
    call putc
    mov byte [selected_move], 0
    jmp .read_key

handle_enter:
    mov dl, [selected_move]
    cmp dl, '1'
    jb invalid_input
    cmp dl, '9'
    ja invalid_input

    sub dl, '1'
    movzx di, dl
    cmp byte [game_board+di], ' '
    jne invalid_input
    mov bl, [current_player]
    mov [game_board+di], bl
    inc byte [moves_played]

    pusha

    mov ax, di
    mov bl, 3
    div bl
    ; quotient in al, remainder in ah
    cmp byte [current_player], 'X'
    je .add_value
.sub_value:
    mov cx, -1
    jmp .continue
.add_value:
    mov cx, 1

.continue:
    movzx di, al
    add [row_counter+di], cl
    movzx di, ah
    add [row_counter+di+3], cl
    cmp al, ah
    jne .check_anti
    add [row_counter+6], cl
.check_anti:
    add al, ah
    cmp al, 2
    jne .add_done
    add [row_counter+7], cl

.add_done:
    mov di, 8
.add_loop:
    dec di
    mov cl, [row_counter+di]
    cmp cl, 3
    je .x_wins
    cmp cl, -3
    je .o_wins
    test di, di
    jnz .add_loop
    
.loop_check:
    popa

    cmp byte [moves_played], 9
    jne .continue_game
    call print_board
    mov si, draw_message
    call puts
    jmp halt

.continue_game:
    xor byte [current_player], 0x17
    jmp main_loop

.x_wins:
    mov al, 'X'
    jmp .show_win

.o_wins:
    mov al, 'O'
.show_win:
    call print_board
    call putc
    mov si, wins
    call puts
    jmp halt

invalid_input:
    mov si, retry
    call puts
    mov ah, 0x00
    int 0x16
    jmp main_loop


clear_screen:
    mov ax, 0x0003
    int 0x10
    ret


print_board:
    pusha
    call clear_screen
    xor di, di
    mov bp, 3
.row:
    mov cx, 3
.cell:
    mov al, [game_board+di]
    call putc
    inc di
    dec cx
    jz .end_row
    mov si, middle_string
    call puts
    jmp .cell
.end_row:
    mov al, 0x0D
    call putc
    mov al, 0x0A
    call putc
    dec bp
    jz .done
    mov si, separator
    call puts
    jmp .row

.done:
    popa
    ret

halt:
    mov ah, 0x00
    int 0x16
    cmp al, 'c'
    jne halt
    jmp reset_game

moves_played:               db 0
game_board: times 9         db ' '
row_counter: times 8 db 0                   ; 0-2: rows (top to bottom)
                                            ; 3-5: columns (left to right)
                                            ; 6: main diagonal (top-left to bottom-right)
                                            ; 7: anti-diagonal (top-right to bottom-left)
                                            ; If any counter reaches 3, X wins; if it reaches -3, O wins.
middle_string:              db " | ", 0
separator:                  db "---------", 0x0D, 0x0A, 0
move:                       db "'s turn: (1-9)", 0
retry:                      db 0x0D, "Invalid input. Please try again.", 0
current_player:             db 'X'
selected_move:              db 0
wins:                       db " Wins", 0
draw_message:               db "Draw", 0

%assign USED ($-$$)
%assign REMAINING (510-USED)
%warning Remaining bytes: REMAINING

times 510-($-$$) db 0
dw 0xAA55