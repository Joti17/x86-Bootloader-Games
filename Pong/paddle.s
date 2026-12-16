	.file	"draw_paddle.c"
	.code16gcc
	.intel_syntax noprefix
	.text
	.globl	_draw_paddle
	.def	_draw_paddle;	.scl	2;	.type	32;	.endef
_draw_paddle:
LFB2:
	pusha
	imul	ax, WORD PTR [ebp+8], 320
	add	eax, 10
	movzx	eax, ax
	lea	edx, [eax+655360]
	add	eax, 655365
L2:
	mov	ebx, edx
	xor	ecx, ecx
L3:
	inc	ecx
	mov	BYTE PTR [ebx], 1
	add	ebx, 320
	cmp	cl, 30
	jne	L3
	inc	edx
	cmp	edx, eax
	jne	L2
	popa
	ret
	.cfi_endproc
LFE2:
	.ident	"GCC: (MinGW-W64 x86_64-ucrt-posix-seh, built by Brecht Sanders, r8) 13.2.0"
