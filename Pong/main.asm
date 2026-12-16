bits 16
org 0x7C00

jmp 0x0000:main
main:
    cli
    cld

    xor ax, ax
    mov ss, ax
    mov sp, 0xFFFE
    mov ds, ax

    mov di, game_ticks
    mov cx, (key_down + 1 - game_ticks) / 2
    rep stosw

    mov ax, 0x13    ; 320x200, 256-color VGA mode
    int 0x10

.init_timer:
    xor ax, ax
    mov es, ax

    ; Save original INT 08h handler
    mov ax, [es:0x20]
    mov [old_int08], ax
    mov ax, [es:0x22]
    mov [old_int08 + 2], ax

    ; Install our IRQ0 handler
    mov word [es:0x20], irq0_handler
    mov word [es:0x22], 0


    ; Configure PIT channel 0, mode 3
    mov al, 0x36
    out 0x43, al

    mov ax, 9943
    out 0x40, al
    mov al, ah
    out 0x40, al

.init_irq1:
    ; Save original INT 09h handler
    mov ax, [es:0x24]
    mov [old_int09], ax
    mov ax, [es:0x26]
    mov [old_int09 + 2], ax

    ; Install IRQ1 handler
    mov word [es:0x24], keyboard_handler
    mov word [es:0x26], 0

    
    ; Restore framebuffer segment
    mov ax, 0xA000
    mov es, ax

;.init_DAC:
;    mov dx, 0x3C8       ; port
;    xor al, al
;    out dx, al          ; start at palette entry 0
;
;    mov dx, 0x3C9
;    mov si, palette
;    mov cx, 5*3         ; 5 colors, 3components
;
;.load:
;    lodsb
;    out dx, al
;    loop .load
;
    sti

.game_loop:
    mov cx, 1
    call sleep
    call clear_screen

    cmp byte [key_w], 0
    je .check_s
    sub byte [paddle_l], PADDLE_SPEED
    jnc .check_s
    mov byte [paddle_l], 0

.check_s:
    cmp byte [key_s], 0
    je .check_up
    add byte [paddle_l], PADDLE_SPEED

.check_up:
    cmp byte [key_up], 0
    je .check_down
    sub byte [paddle_r], PADDLE_SPEED
    jnc .check_down
    mov byte [paddle_r], 0

.check_down:
    cmp byte [key_down], 0
    je .continue_all
    add byte [paddle_r], PADDLE_SPEED



.continue_all:
.clamp_paddles:
    cmp byte [paddle_l], PADDLE_MAX_Y
    jbe .right

    mov byte [paddle_l], PADDLE_MAX_Y

.right: 
    cmp byte [paddle_r], PADDLE_MAX_Y
    jbe .clamp_done

    mov byte [paddle_r], PADDLE_MAX_Y

.clamp_done:

    call draw_paddle
    ; Draws a filled rectangle.
    ; AX = X position
    ; DX = Y position
    ; BX = Width
    ; CX = Height
    ; ES = 0xA000
    ; Color = 0xF
    mov ax, [ball_x]
    shr ax, MOVEMENT_SHIFT
    mov dx, [ball_y]
    shr dx, MOVEMENT_SHIFT
    mov bx, BALL_SIZE
    mov cx, BALL_SIZE
    call draw_rectangle

    jmp .game_loop

.hlt:
    cli
    hlt



clear_screen:
    mov ax, 0x0013
    int 0x10
    ret


draw_paddle:
	pusha

	mov dx, [paddle_l]
	mov ax, PADDLE_OFFSET
	mov bx, PADDLE_WIDTH
	mov cx, PADDLE_HEIGHT
	call draw_rectangle

	mov dx, [paddle_r]
	mov ax, PADDLE_RIGHT_OFFSET
	mov bx, PADDLE_WIDTH
	mov cx, PADDLE_HEIGHT
	call draw_rectangle

	popa
	ret


; Draws a filled rectangle.
; AX = X position
; DX = Y position
; BX = Width
; CX = Height
; ES = 0xA000
; Color = 1
draw_rectangle:
	pusha

	mov bp, bx
	mov si, cx
	mov di, ax

	mov ax, dx
	mov dx, SCREEN_WIDTH
	mul dx
	add di, ax

.row:
	xor bx, bx

.column:
	mov byte [es:di], COLOR
	inc di
	inc bx
	cmp bx, bp
	jb .column

	add di, SCREEN_WIDTH
	sub di, bp
	dec si
	jnz .row

	popa
	ret


.done:
    popa
    ret

; Input: CX = number of PIT ticks to sleep
sleep:
    pusha

    mov bx, [cs:game_ticks]

.wait:
    hlt

    mov ax, [cs:game_ticks]
    sub ax, bx
    cmp ax, cx
    jb .wait

    popa
    ret

irq0_handler:
    push ax

    inc word [cs:game_ticks]

    ; Maintain BIOS clock at approximately 18.2 Hz
    add word [cs:bios_accum], 9943
    jc .chain

    ; Send EOI to master PIC
    mov al, 0x20
    out 0x20, al

    pop ax
    iret

.chain:
    pop ax
    jmp far [cs:old_int08]

keyboard_handler:
    pusha

    in al, 0x60

    mov bl, al
    and bl, 0x7F

    cmp bl, 0x11
    je .w
    cmp bl, 0x1F
    je .s
    cmp bl, 0x48
    je .up
    cmp bl, 0x50
    je .down
    jmp .done

.w:
    xor al, 0x80
    mov [cs:key_w], al
    jmp .done

.s:
    xor al, 0x80
    mov [cs:key_s], al
    jmp .done

.up:
    xor al, 0x80
    mov [cs:key_up], al
    jmp .done

.down:
    xor al, 0x80
    mov [cs:key_down], al

.done:
    mov al, 0x20
    out 0x20, al

    popa
    iret

; palette:
;     db 0, 0, 0      ; Black
;     db 63, 63, 63   ; White
;     db 63, 0, 0     ; red
;     db 0, 63, 0     ; green
;     db 0, 0, 63     ; blue

MOVEMENT_SHIFT              EQU 7
MOVEMENT_PER_PIXEL          EQU 1 << MOVEMENT_SHIFT
PADDLE_WIDTH                EQU 5
PADDLE_HEIGHT               EQU 40
PADDLE_OFFSET               EQU 10          ; offset from screen
PADDLE_RIGHT_OFFSET         EQU SCREEN_WIDTH - PADDLE_OFFSET - PADDLE_WIDTH
PADDLE_MAX_Y                EQU SCREEN_HEIGHT - PADDLE_HEIGHT


PADDLE_SPEED                EQU 9
paddle_l:                   dw 85
paddle_r:                   dw 85
BALL_SPEED                  EQU 2 * 128
ball_x:                     dw 158 * 128
ball_y:                     dw 98 * 128
ball_dx:                    db 128
ball_dy:                    db 128
SCREEN_WIDTH                EQU 320
SCREEN_HEIGHT               EQU 200

BALL_SIZE                   EQU 5
COLOR                       EQU 0xF



%assign USED ($-$$)
%assign REMAINING (510-USED)
%warning Remaining bytes: REMAINING

times 510-($-$$) db 0
dw 0xAA55

game_ticks:                 dw 0
bios_accum:                 dw 0
old_int08:                  dw 0, 0
old_int09:                  dw 0, 0
key_w:                      db 0
key_s:                      db 0
key_up:                     db 0
key_down:                   db 0