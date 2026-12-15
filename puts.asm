; char in al
putc:
    pusha
    mov ah, 0x07
    mov di, [current_idx]
    shl di, 1
    mov [es:di], ax
    inc word [current_idx]

global_done:
    popa
    ret

puts:
    pusha
.loop:
    lodsb
    or al, al
    jz global_done
    cmp al, 0x0A
    je .lf
    cmp al, 0x0D
    je .print_cr
    call putc
    jmp .loop


.print_cr:
    mov ax, [current_idx]
    xor dx, dx
    mov bx, 80
    div bx
    sub [current_idx], dx
    jmp .loop

.lf:
    add word [current_idx], 80
    jmp .loop


backspace:
    pusha
    mov ax, [current_idx]
    cmp ax, [stop_backspace_idx]
    je global_done

    dec word [current_idx]
    mov di, [current_idx]
    shl di, 1
    mov ax, 0x0720
    stosw
    jmp global_done


stop_backspace_idx: dw 0
current_idx: dw 0
VGA_OFFSET EQU 0xB800