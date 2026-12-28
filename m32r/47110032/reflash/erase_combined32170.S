/* SPDX-License-Identifier: GPL-3.0-or-later */
; Erase helper for a single-sweep 512KB reflash. Occupies the bootloader's
; erase slot: exactly 160 bytes, byte sum 0x4486, or the bootloader refuses
; to erase.
;
; The erase trigger always sweeps [0x8000,0x60000), calling this once per
; block with the block's last even address in r0. The first two calls also
; erase one top block each:
;	0x0fffe -> 0x6fffe
;	0x1fffe -> 0x7fffe
;
; bootloader_heartbeat clobbers r0-r6, so the pending address lives in r7.
; The caller keeps live values in r9 and r10. r8 is saved by the
; bootloader's own prologue.
	.text
memfun_erase_page:
	ldi r7,#0		; no second block pending
	seth r4,#0x2
	cmpu r0,r4
	bnc erase_block		; if (r0 >= 0x20000) single block only
	seth r7,#0x6
	add r7,r0		; r7 = r0 + 0x60000

erase_block:
	ldi r4,#0x2020
	sth r4,@r0

	ld24 r4,#0xd0d0
	sth r4,@r0

	ldi r4,#50
wait1us:
	addi r4,#-1
	bnez r4,wait1us

	seth r8,#0x016e
	or3 r8,r8,#0x3600	; 24,000,000 - same limit as the stock helper
waitbusy:
	ld24 r1,#0x805654	; bootloader_heartbeat
	jl r1
	ld24 r1,#0x8007e1
	ldub r1,@r1
	and3 r1,r1,#0x1
	bnez r1,notbusy		; FBUSY
	addi r8,#-1
	bnez r8,waitbusy

	ldi r0,#0		; timed out
	bra exit

notbusy:
	mv r0,r7
	ldi r7,#0
	bnez r0,erase_block

	; Past 350000 accumulated ticks the bootloader restarts the sweep from
	; the first block. Clear time_in_memory_call so that cannot happen.
	ldi r4,#0
	st r4,@(-10200,fp)
	ldi r0,#1
	bra exit

	.balign 4
filler:				; never executed; fixes size and checksum
	.fill 21,1,0xff
	.byte 26
	.fill 30,1,0
exit:
	.end
