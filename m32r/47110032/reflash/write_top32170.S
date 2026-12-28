/* SPDX-License-Identifier: GPL-3.0-or-later */
; Page-program helper that lands logical [0x8000,0x28000) in
; [0x60000,0x80000). Occupies the bootloader's write slot: exactly 176
; bytes, byte sum 0x4c41, or the bootloader refuses TransferData.
;
; After this returns, the bootloader compares flash with the received data
; and sums the block, both through l_dest: a local in
; cobd_complete_transfer_data, at sp+88 here (its sp+36, plus 44 bytes of
; memory_flasher_program_data frame, plus 8 of this slot's prologue).
; Pointing l_dest at the real target makes both checks read the top region.
; If the slot does not hold the address being programmed, the frame layout
; is not the expected one: fail without touching flash or the stack.
	.text
memfun_program_page:
	ld r4,@(88,sp)
	bne r4,r0,reject

	seth r2,#0x5
	or3 r2,r2,#0x8000
	add r0,r2		; r0 += 0x58000
	seth r4,#0x8
	cmpu r0,r4
	bnc reject		; if (r0 >= 0x80000) past the end of flash
	st r0,@(88,sp)		; l_dest = physical target

	ldi r4,#0x4141
	sth r4,@r0

	add3 r5,r0,#256
program_loop:
	lduh r4,@r1
	sth r4,@r0
	addi r0,#2
	addi r1,#2
	bne r0,r5,program_loop

	bra settle

reject:
	ldi r0,#0
	bra exit

	.balign 4
filler:				; never executed; fixes size and checksum
	.fill 23,1,0xff
	.byte 98
	.fill 24,1,0

settle:				; stock runs 8 ld24 + 34 nops before polling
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

notbusy:
	ldi r0,#1
	bnez r8,exit
	ldi r0,#0
exit:
	.end
