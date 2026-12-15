bits 16
org 0x7C00

main:
    cli
    cld

    xor ax, ax
    mov ss, ax
    mov sp, 0xFFFE
    mov ds, ax
    mov ax, 0xA000
    mov es, ax

    mov ah, 0x00
    mov al, 0x13    ; 320x200, 256-color VGA mode
    int 0x10

    mov byte [es:0], 4


    sti

.hlt:
    cli
    hlt




times 510-($-$$) db 0
dw 0xAA55