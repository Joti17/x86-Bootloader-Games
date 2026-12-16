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
    mov es, ax

    mov di, game_ticks
    mov cx, (KEYS_END - game_ticks) / 2
    rep stosw

    mov ax, 0x13    ; 320x200, 256-color VGA mode
    int 0x10

    mov eax, [0x20]
    mov [old_int08], eax
    mov dword [0x20], irq0_handler
    mov dword [0x24], keyboard_handler

    mov al, 0x36            ; PIT setup stays as it is
    out 0x43, al
    mov ax, 9943
    out 0x40, al
    mov al, ah
    out 0x40, al

    mov ax, 0xA000
    mov es, ax
    sti


    


.game_loop:
    mov ax, [game_ticks]
.wait:
    hlt
    cmp ax, [game_ticks]
    je .wait

    mov cx, 1
    call sleep
    call clear_screen

        mov bx, paddle_l
    mov al, [key_s]
    sub al, [key_w]
    call move_paddle
    mov bx, paddle_r
    mov al, [key_down]
    sub al, [key_up]
    call move_paddle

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
    add ax, [ball_dx]
    cmp ax, (SCREEN_WIDTH - BALL_SIZE) << MOVEMENT_SHIFT
    jbe .x_ok         
    neg word [ball_dx]
    mov ax, [ball_x]
.x_ok:
    mov [ball_x], ax
    shr ax, MOVEMENT_SHIFT

    mov dx, [ball_y]
    add dx, [ball_dy]
    cmp dx, (SCREEN_HEIGHT - BALL_SIZE) << MOVEMENT_SHIFT
    jbe .y_ok
    neg word [ball_dy]
    mov dx, [ball_y]
.y_ok:
    mov [ball_y], dx

    call paddle_collision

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

; BX = paddle Y word, AL = -1/0/+1
move_paddle:
    cbw
    imul ax, ax, PADDLE_SPEED
    add ax, [bx]
    jns .pos
    xor ax, ax
.pos:
    cmp ax, PADDLE_MAX_Y
    jbe .ok
    mov ax, PADDLE_MAX_Y
.ok:
    mov [bx], ax
    ret

paddle_collision:
    mov ax, [ball_x]
    shr ax, MOVEMENT_SHIFT
    mov dx, [ball_y]
    shr dx, MOVEMENT_SHIFT
    mov bx, [paddle_l]
    mov si, PADDLE_OFFSET
    cmp word [ball_dx], 0
    jl .test
    mov bx, [paddle_r]
    mov si, PADDLE_RIGHT_OFFSET
.test:
    sub ax, si
    add ax, BALL_SIZE - 1
    cmp ax, PADDLE_WIDTH + BALL_SIZE - 1
    jae .done
    sub dx, bx
    add dx, BALL_SIZE - 1
    cmp dx, PADDLE_HEIGHT + BALL_SIZE - 1
    jae .done
    neg word [ball_dx]
.done:
    ret

clear_screen:
    xor di, di
    xor ax, ax
    mov cx, 32000
    rep stosw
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

.done:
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
    and bl, 0x7F        ; scancode without release bit
    rol al, 1
    and al, 1           ; 1 = break (released)
    xor al, 1           ; 1 = pressed, 0 = released

    cmp bl, 0x11
    je .w
    cmp bl, 0x1F
    je .s
    cmp bl, 0x48
    je .up
    cmp bl, 0x50
    je .down
    jmp .done

.w:    mov [cs:key_w], al
       jmp .done
.s:    mov [cs:key_s], al
       jmp .done
.up:   mov [cs:key_up], al
       jmp .done
.down: mov [cs:key_down], al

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


PADDLE_SPEED                EQU 2
paddle_l:                   dw 85
paddle_r:                   dw 85
BALL_SPEED                  EQU 2 * 128
ball_x:                     dw 158 * 128
ball_y:                     dw 98 * 128
ball_dx:                    dw 110
ball_dy:                    dw 130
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
KEYS                        EQU old_int08 + 4
KEYS_END                    EQU KEYS + 128
key_w                       EQU KEYS + 0x11
key_s                       EQU KEYS + 0x1F
key_up                      EQU KEYS + 0x48
key_down                    EQU KEYS + 0x50