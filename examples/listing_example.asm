; listing produced by avrdis with -l flag
; addresses at line beginning (after "C:") are double of what avrdis produces to match the hex file.

; Reset and Interrupt and vectors:
C:00000 940C         jmp Lreset ; Reset
C:00002 2526
C:00004 940C         jmp Ixalt ; INT0 External Interrupt (XALERT)
C:00006 0CFA
C:00008 940C         jmp Ieco ; INT1 External Interrupt (Power level Eco)
C:0000A 0D05
C:0000C 9518         reti
C:0000E 9518         reti
C:00010 9518         reti
C:00012 9518         reti
C:00014 9518         reti
C:00016 9518         reti
C:00018 940C         jmp Iwdto ; Watchdog timeout interrupt
C:0001A 19FE
C:0001C 9518         reti
C:0001E 9518         reti
C:00020 9518         reti
C:00022 9518         reti
C:00024 940C         jmp L1251 ; TIMER2 OVF
C:00026 22BC
C:00028 9518         reti
C:0002A 9518         reti
C:0002C 9518         reti
C:0002E 9518         reti
C:00030 9518         reti
C:00032 9518         reti
C:00034 9518         reti
C:00036 9518         reti
C:00038 940C         jmp Lit0 ; TIMER0 COMPA
C:0003A 22A1
C:0003C 9518         reti
C:0003E 9518         reti
C:00040 9518         reti
C:00042 9518         reti
C:00044 9518         reti
C:00046 9518         reti
C:00048 940C         jmp L1283 ; USART RX complete
C:0004A 2395
C:0004C 9518         reti
C:0004E 9518         reti
C:00050 940C         jmp L1280 ; USART TX complete
C:00052 236B
C:00054 9518         reti
C:00056 9518         reti
C:00058 9518         reti
C:0005A 9518         reti
C:0005C 9518         reti
C:0005E 9518         reti
C:00060 9518         reti
C:00062 9518         reti
C:00064 9518         reti ; last interrupt vector
C:00066 9518         reti

; probably irrelevant
C:00068 0000         nop
C:0006A 0000         nop
C:0006C 0000         nop
C:0006E 2042         and r4, r2
C:00070 000A         .dw 0x000A
C:00072 1F72         adc r23, r18
C:00074 1F74         adc r23, r20
C:00076 1F76         adc r23, r22
C:00078 1F7A         adc r23, r26
C:0007A 1F84         adc r24, r20
C:0007C 1F8C         adc r24, r28
C:0007E 1F8F         adc r24, r31
C:00080 1FE5         adc r30, r21
C:00082 2009         and r0, r9
C:00084 2033         tst r3



; Read ADC
C:00086 9100 Fadcr:  lds r16, 0x7A ; ADCSRA (ADC Status and Control)
C:00088 007A
C:0008A 6400         ori r16, 64 ; 0b(0100 0000) set ADSC, e.g. start A2D conversion
C:0008C 9300         sts 0x7A, r16
C:0008E 007A
C:00090 9100 Sadw:   lds r16, 0x7A
C:00092 007A
C:00094 FF04         sbrs r16, 4 ; ADIF (ADC Interrupt flag) is set when conversion result is available
C:00096 CFFC         rjmp Sadw
C:00098 9100         lds r16, 0x7A
C:0009A 007A
C:0009C 6100         ori r16, 16 0b(0001 0000) ; set ADIF bit
C:0009E 9300         sts 0x7A, r16 ; Clear ADIF (by writing 1)
C:000A0 007A
C:000A2 9100         lds r16, 0x78 ; ADCL
C:000A4 0078
C:000A6 9110         lds r17, 0x79 ; ADCH
C:000A8 0079
C:000AA 7013         andi r17, 3 ; only bits 0:1 are meaningful. This sets all others to 0.
C:000AC 9508         ret


; Set ADC Multiplexer to value from r16
; Wait for some time with no-ops
C:000AE 9300 Fadmx:  sts 0x7C, r16 ; ADMUX
C:000B0 007C
C:000B2 EF0A         ldi r16, 250
C:000B4 0000 L3:     nop
C:000B6 950A         dec r16
C:000B8 F7E9         brne L3
C:000BA 9508         ret


; Setup ADC
C:000BC 9100 Fadstp: lds r16, 0x7C
C:000BE 007C
C:000C0 6400         ori r16, 64 ; 0b(0100 0000)
C:000C2 9300         sts 0x7C, r16
C:000C4 007C
C:000C6 E800         ldi r16, 128
C:000C8 9300         sts 0x7A, r16 ; ADCSRA: Enable ADC, No interrupt, Prescaler division factor 2 (will be overriden in the next instructions)
C:000CA 007A
C:000CC 9100         lds r16, 0x7A
C:000CE 007A
C:000D0 6002         ori r16, 2
C:000D2 9300         sts 0x7A, r16 ; ADC clock prescaler division factor = 4
C:000D4 007A
C:000D6 9508         ret


; L5 - L11 (Entry point is L5)
; Decode 2 ASCII characters into a byte.
; Input: r16, r17 = Each is a ASCII character [0-9,A-F,a-f]. r16 is the high nibble.
;        r19:r18 = pointer where the decoded byte should be stored.
; Output: r16 = 1 on success, 0 on invalid character.
C:000D8 2F40 Fdcby:  mov r20, r16
C:000DA 5340         subi r20, 48 ; 48 = ASCII 0
C:000DC 304A         cpi r20, 10 ; [0-9] -> Carry set -> Branch L7
C:000DE F058         brcs L7
C:000E0 2F40         mov r20, r16
C:000E2 5441         subi r20, 65 ; 65 = ASCII A
C:000E4 3046         cpi r20, 6 ; [A-F] -> Carry set -> Dont branch L6
C:000E6 F410         brcc L6
C:000E8 5307         subi r16, 55 ; Here, r16 is [A-F], i.e. 65...70. This converts Hex digits A-F to their numerical value (10-15)
C:000EA C005         rjmp L7
C:000EC 2F40 L6:     mov r20, r16 ; test for small a-f
C:000EE 5641         subi r20, 97 ; 97 = ASCII a
C:000F0 3046         cpi r20, 6
C:000F2 F4D8         brcc L11 ; not a valid hex character
C:000F4 5507         subi r16, 87 ; transform a-f to 10-15
C:000F6 9502 L7:     swap r16 ; r16 is 0-15 here
C:000F8 7F00         andi r16, 240 ; 240 = 0b(1111 0000)
C:000FA 01F9         movw r31:r30, r19:r18
C:000FC 8300         st Z, r16
C:000FE 2F01         mov r16, r17
C:00100 5300         subi r16, 48
C:00102 300A         cpi r16, 10 ; r16 in ASCII [0-9] -> carry set -> no branch
C:00104 F430         brcc L9
C:00106 5310         subi r17, 48
C:00108 8100 L8:     ld r16, Z ; r17 is 0-15 here
C:0010A 0F01         add r16, r17 ; r16 has its 0-15 in the high nibble, r17 in the low one
C:0010C 8300         st Z, r16
C:0010E E001         ldi r16, 1
C:00110 9508         ret                         ; return success
C:00112 2F01 L9:     mov r16, r17
C:00114 5401         subi r16, 65
C:00116 3006         cpi r16, 6 ; r16 in ASCII [A-F] -> carry set -> no branch
C:00118 F410         brcc L10
C:0011A 5317         subi r17, 55
C:0011C CFF5         rjmp L8
C:0011E 2F01 L10:    mov r16, r17
C:00120 5601         subi r16, 97
C:00122 3006         cpi r16, 6 ; r16 in ASCII [a-f] -> carry set -> no branch
C:00124 F410         brcc L11
C:00126 5517         subi r17, 87
C:00128 CFEF         rjmp L8
C:0012A E000 L11:    ldi r16, 0
C:0012C 9508         ret                         ; return fail




; Finishes a UART response started by the read/write command handlers
; (tail target of L184 and friends) [Unverified]
C:0012E E5E1 L12:    ldi r30, 81
C:00130 E0F7         ldi r31, 7
C:00132 E002         ldi r16, 2
C:00134 8302         std Z+2, r16
C:00136 8301         std Z+1, r16
C:00138 8300         st Z, r16
C:0013A E003         ldi r16, 3
C:0013C 9300         sts 0x77A, r16
C:0013E 077A
C:00140 9508         ret



C:00142 E003 L13:    ldi r16, 3
C:00144 D4FB         rcall L194
C:00146 9100         lds r16, 0x77A
C:00148 077A
C:0014A 9503         inc r16
C:0014C 9300         sts 0x77B, r16
C:0014E 077B
C:00150 E000         ldi r16, 0
C:00152 9300         sts 0x77A, r16
C:00154 077A
C:00156 E001         ldi r16, 1
C:00158 9300         sts 0x779, r16
C:0015A 0779
C:0015C 9100         lds r16, 0xC1
C:0015E 00C1
C:00160 6400         ori r16, 64
C:00162 9300         sts 0xC1, r16
C:00164 00C1
C:00166 9100         lds r16, 0x751
C:00168 0751
C:0016A D4DA         rcall L189
C:0016C C1ED         rjmp L72
C:0016E 011D L14:    movw r3:r2, r27:r26
C:00170 E000         ldi r16, 0
C:00172 EEE4         ldi r30, 228
C:00174 E0F6         ldi r31, 6
C:00176 8300         st Z, r16
C:00178 8301         std Z+1, r16
C:0017A E010 L15:    ldi r17, 0
C:0017C E024         ldi r18, 4
C:0017E 9F02         mul r16, r18
C:00180 0190         movw r19:r18, r1:r0
C:00182 E042 L16:    ldi r20, 2
C:00184 9F14         mul r17, r20
C:00186 EBE8         ldi r30, 184
C:00188 E0F5         ldi r31, 5
C:0018A D048         rcall L20
C:0018C 8160         ld r22, Z
C:0018E 8171         ldd r23, Z+1
C:00190 D040         rcall L19
C:00192 ECE0         ldi r30, 192
C:00194 E0F5         ldi r31, 5
C:00196 D042         rcall L20
C:00198 D03C         rcall L19
C:0019A 9513         inc r17
C:0019C 3012         cpi r17, 2
C:0019E F388         brcs L16
C:001A0 9503         inc r16
C:001A2 3002         cpi r16, 2
C:001A4 F350         brcs L15
C:001A6 E000         ldi r16, 0
C:001A8 E010 L17:    ldi r17, 0
C:001AA E024 L18:    ldi r18, 4
C:001AC 9F02         mul r16, r18
C:001AE ECE8         ldi r30, 200
C:001B0 E0F5         ldi r31, 5
C:001B2 D089         rcall L32
C:001B4 E022         ldi r18, 2
C:001B6 9F12         mul r17, r18
C:001B8 D086         rcall L32
C:001BA 8120         ld r18, Z
C:001BC 8131         ldd r19, Z+1
C:001BE EEE4         ldi r30, 228
C:001C0 E0F6         ldi r31, 6
C:001C2 8140         ld r20, Z
C:001C4 8151         ldd r21, Z+1
C:001C6 0F42         add r20, r18
C:001C8 1F53         adc r21, r19
C:001CA 8340         st Z, r20
C:001CC 8351         std Z+1, r21
C:001CE 9513         inc r17
C:001D0 3012         cpi r17, 2
C:001D2 F358         brcs L18
C:001D4 9503         inc r16
C:001D6 300A         cpi r16, 10
C:001D8 F338         brcs L17
C:001DA EFE0         ldi r30, 240
C:001DC E0F5         ldi r31, 5
C:001DE 8100         ld r16, Z
C:001E0 8111         ldd r17, Z+1
C:001E2 EEA4         ldi r26, 228
C:001E4 E0B6         ldi r27, 6
C:001E6 912D         ld r18, X+
C:001E8 2F35         mov r19, r21
C:001EA 0F20         add r18, r16
C:001EC 1F31         adc r19, r17
C:001EE 933C         st X, r19
C:001F0 932E         st -X, r18
C:001F2 8102         ldd r16, Z+2
C:001F4 8113         ldd r17, Z+3
C:001F6 D01C         rcall L22
C:001F8 EDEC         ldi r30, 220
C:001FA E0F6         ldi r31, 6
C:001FC D017         rcall L21
C:001FE EDEE         ldi r30, 222
C:00200 E0F6         ldi r31, 6
C:00202 D014         rcall L21
C:00204 0189         movw r17:r16, r19:r18
C:00206 E34C         ldi r20, 60
C:00208 D118         rcall L56
C:0020A E34E         ldi r20, 62
C:0020C D116         rcall L56
C:0020E 01D1         movw r27:r26, r3:r2
C:00210 9508         ret



C:00212 0F64 L19:    add r22, r20
C:00214 1F75         adc r23, r21
C:00216 8360         st Z, r22
C:00218 8371         std Z+1, r23
C:0021A 9508         ret



C:0021C 0FE2 L20:    add r30, r18
C:0021E 1FF3         adc r31, r19
C:00220 D052         rcall L32
C:00222 8140         ld r20, Z
C:00224 8151         ldd r21, Z+1
C:00226 EEE4         ldi r30, 228
C:00228 E0F6         ldi r31, 6
C:0022A 9508         ret



C:0022C 8100 L21:    ld r16, Z
C:0022E 8111         ldd r17, Z+1
C:00230 01FD L22:    movw r31:r30, r27:r26
C:00232 0F20         add r18, r16
C:00234 1F31         adc r19, r17
C:00236 8320         st Z, r18
C:00238 8331         std Z+1, r19
C:0023A 9508         ret



; UART command 17/18 handler: measures the BQ77 output voltage (L760, ADC7)
; and sends the result as ASCII over UART [Unverified]
C:0023C 940E L23:    call Fprlg
C:0023E 2899
C:00240 9764         sbiw r29:r28, 20
C:00242 01D8         movw r27:r26, r17:r16
C:00244 E080         ldi r24, 0
C:00246 C00A         rjmp L25
C:00248 2F08 L24:    mov r16, r24
C:0024A 940E         call L760
C:0024C 1614
C:0024E 01FE         movw r31:r30, r29:r28
C:00250 E022         ldi r18, 2
C:00252 9F82         mul r24, r18
C:00254 D038         rcall L32
C:00256 D0F3         rcall L57
C:00258 95A8         wdr
C:0025A 9583         inc r24
C:0025C D037 L25:    rcall L33
C:0025E F3A0         brcs L24
C:00260 EFE0         ldi r30, 240
C:00262 E0F5         ldi r31, 5
C:00264 38A0         cpi r26, 128
C:00266 E00C         ldi r16, 12
C:00268 07B0         cpc r27, r16
C:0026A F4A0         brcc L27
C:0026C 83A0         st Z, r26
C:0026E 83B1         std Z+1, r27
C:00270 E080         ldi r24, 0
C:00272 D02C L26:    rcall L33
C:00274 F510         brcc L30
C:00276 D038         rcall L38
C:00278 01F0         movw r31:r30, r1:r0
C:0027A 53E8         subi r30, 56
C:0027C 4FFA         sbci r31, 250
C:0027E D0DF         rcall L57
C:00280 E04A         ldi r20, 10
C:00282 D028         rcall L34
C:00284 2FE2         mov r30, r18
C:00286 2DF1         mov r31, r1
C:00288 55E0         subi r30, 80
C:0028A 4FF9         sbci r31, 249
C:0028C D0D8         rcall L57
C:0028E E140         ldi r20, 16
C:00290 D026         rcall L37
C:00292 CFEF         rjmp L26
C:00294 83A2 L27:    std Z+2, r26
C:00296 83B3         std Z+3, r27
C:00298 E080         ldi r24, 0
C:0029A C00D         rjmp L29
C:0029C D025 L28:    rcall L38
C:0029E ECE8         ldi r30, 200
C:002A0 E0F5         ldi r31, 5
C:002A2 0DE0         add r30, r0
C:002A4 D455         rcall L197
C:002A6 E04C         ldi r20, 12
C:002A8 D015         rcall L34
C:002AA EBE0         ldi r30, 176
C:002AC E0F6         ldi r31, 6
C:002AE 0FE2         add r30, r18
C:002B0 D44F         rcall L197
C:002B2 E142         ldi r20, 18
C:002B4 D014         rcall L37
C:002B6 D00A L29:    rcall L33
C:002B8 F388         brcs L28
C:002BA DF59 L30:    rcall L14
C:002BC E001         ldi r16, 1
C:002BE 9664         adiw r29:r28, 20
C:002C0 E0E4 L31:    ldi r30, 4
C:002C2 940C         jmp L1516
C:002C4 28AA
C:002C6 0DE0 L32:    add r30, r0
C:002C8 1DF1         adc r31, r1
C:002CA 9508         ret



C:002CC 9100 L33:    lds r16, 0x4FC
C:002CE 04FC
C:002D0 1780         cp r24, r16
C:002D2 9508         ret



C:002D4 E051 L34:    ldi r21, 1
C:002D6 0D40         add r20, r0
C:002D8 1D51 L35:    adc r21, r1
C:002DA 940C L36:    jmp Feew2
C:002DC 2560
C:002DE E052 L37:    ldi r21, 2
C:002E0 0F42         add r20, r18
C:002E2 DFFA         rcall L35
C:002E4 9583         inc r24
C:002E6 9508         ret



C:002E8 01FE L38:    movw r31:r30, r29:r28
C:002EA E002         ldi r16, 2
C:002EC 9F80         mul r24, r16
C:002EE DFEB         rcall L32
C:002F0 8100         ld r16, Z
C:002F2 8111         ldd r17, Z+1
C:002F4 E024         ldi r18, 4
C:002F6 9F82         mul r24, r18
C:002F8 2D20         mov r18, r0
C:002FA 9508         ret



C:002FC E060 L39:    ldi r22, 0
C:002FE E070         ldi r23, 0
C:00300 E030         ldi r19, 0
C:00302 E020 L40:    ldi r18, 0
C:00304 E004         ldi r16, 4
C:00306 9F30         mul r19, r16
C:00308 0110         movw r3:r2, r1:r0
C:0030A E002 L41:    ldi r16, 2
C:0030C 9F20         mul r18, r16
C:0030E EF4A         ldi r20, 250
C:00310 E050         ldi r21, 0
C:00312 0D42         add r20, r2
C:00314 1D53         adc r21, r3
C:00316 D02B         rcall L46
C:00318 E042         ldi r20, 2
C:0031A E051         ldi r21, 1
C:0031C 0D42         add r20, r2
C:0031E 1D53         adc r21, r3
C:00320 D022         rcall L45
C:00322 F398         brcs L41
C:00324 9533         inc r19
C:00326 3032         cpi r19, 2
C:00328 F360         brcs L40
C:0032A E030         ldi r19, 0
C:0032C E020 L42:    ldi r18, 0
C:0032E E004 L43:    ldi r16, 4
C:00330 9F30         mul r19, r16
C:00332 E04A         ldi r20, 10
C:00334 E051         ldi r21, 1
C:00336 0D40         add r20, r0
C:00338 1D51         adc r21, r1
C:0033A E002         ldi r16, 2
C:0033C 9F20         mul r18, r16
C:0033E D013         rcall L45
C:00340 F3B0         brcs L43
C:00342 9533         inc r19
C:00344 303A         cpi r19, 10
C:00346 F390         brcs L42
C:00348 E342         ldi r20, 50
C:0034A D00B         rcall L44
C:0034C E344         ldi r20, 52
C:0034E D009         rcall L44
C:00350 E440         ldi r20, 64
C:00352 D014         rcall L48
C:00354 0F60         add r22, r16
C:00356 1F71         adc r23, r17
C:00358 E442         ldi r20, 66
C:0035A D010         rcall L48
C:0035C 0F06         add r16, r22
C:0035E 1F17         adc r17, r23
C:00360 9508         ret



C:00362 E051 L44:    ldi r21, 1
C:00364 C006         rjmp L47
C:00366 D003 L45:    rcall L46
C:00368 9523         inc r18
C:0036A 3022         cpi r18, 2
C:0036C 9508         ret



C:0036E 0D40 L46:    add r20, r0
C:00370 1D51         adc r21, r1
C:00372 940E L47:    call Feer2
C:00374 2545
C:00376 0F60         add r22, r16
C:00378 1F71         adc r23, r17
C:0037A 9508         ret



C:0037C E052 L48:    ldi r21, 2
C:0037E 940C         jmp Feer2
C:00380 2545
; Motor test support (UART commands 19/20/23): switches the 12V LDO (PD6) on,
; runs the brush motor, waits (L183), measures the motor current (L763/L736)
; and reports it [Unverified]
C:00382 939A L49:    st -Y, r25
C:00384 938A         st -Y, r24
C:00386 01C8         movw r25:r24, r17:r16
C:00388 940E         call L763
C:0038A 1626
C:0038C ECE0         ldi r30, 192
C:0038E E0F5         ldi r31, 5
C:00390 2F48         mov r20, r24
C:00392 2B49         or r20, r25
C:00394 F4A1         brne L50
C:00396 D053         rcall L57
C:00398 E000         ldi r16, 0
C:0039A 8304         std Z+4, r16
C:0039C 8305         std Z+5, r16
C:0039E 8100         ld r16, Z
C:003A0 E042         ldi r20, 2
C:003A2 E051         ldi r21, 1
C:003A4 D046         rcall L55
C:003A6 D04B         rcall L57
C:003A8 E048         ldi r20, 8
C:003AA D07F         rcall L62
C:003AC E000         ldi r16, 0
C:003AE E010         ldi r17, 0
C:003B0 E046         ldi r20, 6
C:003B2 E051         ldi r21, 1
C:003B4 DF92         rcall L36
C:003B6 8304         std Z+4, r16
C:003B8 8305         std Z+5, r16
C:003BA E04C         ldi r20, 12
C:003BC C018         rjmp L51
C:003BE 3E88 L50:    cpi r24, 232
C:003C0 E043         ldi r20, 3
C:003C2 0794         cpc r25, r20
C:003C4 F4B1         brne L52
C:003C6 D3C5         rcall L198
C:003C8 EE08         ldi r16, 232
C:003CA 8306         std Z+6, r16
C:003CC 8347         std Z+7, r20
C:003CE 8102         ldd r16, Z+2
C:003D0 E051         ldi r21, 1
C:003D2 E044         ldi r20, 4
C:003D4 D02E         rcall L55
C:003D6 D3BD         rcall L198
C:003D8 E052         ldi r21, 2
C:003DA E04A         ldi r20, 10
C:003DC DF7E         rcall L36
C:003DE EE08         ldi r16, 232
C:003E0 E013         ldi r17, 3
C:003E2 E048         ldi r20, 8
C:003E4 E051         ldi r21, 1
C:003E6 DF79         rcall L36
C:003E8 8306         std Z+6, r16
C:003EA 8317         std Z+7, r17
C:003EC E04E         ldi r20, 14
C:003EE E052 L51:    ldi r21, 2
C:003F0 C01E         rjmp L53
C:003F2 308C L52:    cpi r24, 12
C:003F4 EF2E         ldi r18, 254
C:003F6 4F9E         sbci r25, 254
C:003F8 F4D9         brne L54
C:003FA EDEC         ldi r30, 220
C:003FC E0F6         ldi r31, 6
C:003FE D01F         rcall L57
C:00400 E00C         ldi r16, 12
C:00402 EDEE         ldi r30, 222
C:00404 E0F6         ldi r31, 6
C:00406 8300         st Z, r16
C:00408 8321         std Z+1, r18
C:0040A 9100         lds r16, 0x6DC
C:0040C 06DC
C:0040E E440         ldi r20, 64
C:00410 D014         rcall L56
C:00412 EEE0         ldi r30, 224
C:00414 E0F6         ldi r31, 6
C:00416 D013         rcall L57
C:00418 E444         ldi r20, 68
C:0041A D00F         rcall L56
C:0041C E00C         ldi r16, 12
C:0041E EF1E         ldi r17, 254
C:00420 E442         ldi r20, 66
C:00422 D00B         rcall L56
C:00424 EEE2         ldi r30, 226
C:00426 E0F6         ldi r31, 6
C:00428 D00A         rcall L57
C:0042A E446         ldi r20, 70
C:0042C E052         ldi r21, 2
C:0042E DF55 L53:    rcall L36
C:00430 C037 L54:    rjmp L61
C:00432 DF53 L55:    rcall L36
C:00434 EAE8         ldi r30, 168
C:00436 E0F6         ldi r31, 6
C:00438 9508         ret



C:0043A E052 L56:    ldi r21, 2
C:0043C CF4E         rjmp L36
C:0043E 8300 L57:    st Z, r16
C:00440 8311         std Z+1, r17
C:00442 9508         ret



; Charge/PWM test support (UART commands 21/22): starts Timer1 PWM (L1264)
; and sets the vacuum motor duty cycle (L1256) [Unverified]
C:00444 939A L58:    st -Y, r25
C:00446 938A         st -Y, r24
C:00448 01C8         movw r25:r24, r17:r16
C:0044A 940E         call L736
C:0044C 1561
C:0044E 3B89         cpi r24, 185
C:00450 E04B         ldi r20, 11
C:00452 0794         cpc r25, r20
C:00454 EBE8         ldi r30, 184
C:00456 E0F5         ldi r31, 5
C:00458 F488         brcc L59
C:0045A DFF1         rcall L57
C:0045C 8384         std Z+4, r24
C:0045E 8395         std Z+5, r25
C:00460 EF4A         ldi r20, 250
C:00462 E050         ldi r21, 0
C:00464 D024         rcall L63
C:00466 DFEB         rcall L57
C:00468 E040         ldi r20, 0
C:0046A D01F         rcall L62
C:0046C 018C         movw r17:r16, r25:r24
C:0046E EF4E         ldi r20, 254
C:00470 E050         ldi r21, 0
C:00472 DF33         rcall L36
C:00474 8384         std Z+4, r24
C:00476 8395         std Z+5, r25
C:00478 E044         ldi r20, 4
C:0047A C011         rjmp L60
C:0047C D36A L59:    rcall L198
C:0047E 8386         std Z+6, r24
C:00480 8397         std Z+7, r25
C:00482 E050         ldi r21, 0
C:00484 EF4C         ldi r20, 252
C:00486 D013         rcall L63
C:00488 D364         rcall L198
C:0048A E052         ldi r21, 2
C:0048C E042         ldi r20, 2
C:0048E DF25         rcall L36
C:00490 018C         movw r17:r16, r25:r24
C:00492 E040         ldi r20, 0
C:00494 E051         ldi r21, 1
C:00496 DF21         rcall L36
C:00498 8386         std Z+6, r24
C:0049A 8397         std Z+7, r25
C:0049C E046         ldi r20, 6
C:0049E D005 L60:    rcall L62
C:004A0 DE66 L61:    rcall L14
C:004A2 E001         ldi r16, 1
C:004A4 9189         ld r24, Y+
C:004A6 9199         ld r25, Y+
C:004A8 9508         ret



C:004AA E052 L62:    ldi r21, 2
C:004AC CF16         rjmp L36
C:004AE DF15 L63:    rcall L36
C:004B0 EAE0         ldi r30, 160
C:004B2 E0F6         ldi r31, 6
C:004B4 9508         ret



C:004B6 E000 L64:    ldi r16, 0
C:004B8 E012 L65:    ldi r17, 2
C:004BA 9F01         mul r16, r17
C:004BC 01F0         movw r31:r30, r1:r0
C:004BE 5FE6         subi r30, 246
C:004C0 4FFB         sbci r31, 251
C:004C2 8110         ld r17, Z
C:004C4 8141         ldd r20, Z+1
C:004C6 D038         rcall L67
C:004C8 8310         st Z, r17
C:004CA D031         rcall L66
C:004CC D035         rcall L67
C:004CE 8340         st Z, r20
C:004D0 D02E         rcall L66
C:004D2 9503         inc r16
C:004D4 300A         cpi r16, 10
C:004D6 F380         brcs L65
C:004D8 9100         lds r16, 0x41E
C:004DA 041E
C:004DC D037         rcall L73
C:004DE 9100         lds r16, 0x41F
C:004E0 041F
C:004E2 D034         rcall L73
C:004E4 9120         lds r18, 0x499
C:004E6 0499
C:004E8 D322         rcall L192
C:004EA D02D         rcall L71
C:004EC 9100         lds r16, 0x442
C:004EE 0442
C:004F0 D02D         rcall L73
C:004F2 9100         lds r16, 0x443
C:004F4 0443
C:004F6 D02A         rcall L73
C:004F8 9100         lds r16, 0x388
C:004FA 0388
C:004FC D027         rcall L73
C:004FE 9100         lds r16, 0x389
C:00500 0389
C:00502 D024         rcall L73
C:00504 9100         lds r16, 0x42B
C:00506 042B
C:00508 D021         rcall L73
C:0050A 9100         lds r16, 0x42C
C:0050C 042C
C:0050E D01E         rcall L73
C:00510 9120         lds r18, 0x4BB
C:00512 04BB
C:00514 D017         rcall L70
C:00516 9120         lds r18, 0x4BC
C:00518 04BC
C:0051A D014         rcall L70
C:0051C 9120         lds r18, 0x4BD
C:0051E 04BD
C:00520 D011         rcall L70
C:00522 9120         lds r18, 0x4BE
C:00524 04BE
C:00526 D00E         rcall L70
C:00528 9120         lds r18, 0x4BF
C:0052A 04BF
C:0052C C00B         rjmp L70
C:0052E D2C9 L66:    rcall L178
C:00530 8110         ld r17, Z
C:00532 9513         inc r17
C:00534 8310         st Z, r17
C:00536 9508         ret



C:00538 91E0 L67:    lds r30, 0x77A
C:0053A 077A
C:0053C E0F0 L68:    ldi r31, 0
C:0053E 5AEF L69:    subi r30, 175
C:00540 4FF8         sbci r31, 248
C:00542 9508         ret



C:00544 D2F1 L70:    rcall L191
C:00546 D2BA L71:    rcall L177
C:00548 D2BC L72:    rcall L178
C:0054A C316         rjmp L200
C:0054C D2B4 L73:    rcall L176
C:0054E C32E         rjmp L207
C:00550 D31B L74:    rcall L203
C:00552 DFF8         rcall L70
C:00554 CDF6 L75:    rjmp L13
C:00556 D2D1 L76:    rcall L184
C:00558 EF0F         ser r16
C:0055A D331         rcall L209
C:0055C EF0F         ser r16
C:0055E DFF6         rcall L73
C:00560 CFF9         rjmp L75
; UART command dispatcher.
; Called from the main loop (L697) when the RX ISR has assembled a complete
; command (0x6F0 == 1). Input: command code in 0x71E, parsed hex arguments in
; 0x71F..0x724 / 0x382 (filled by the RX ISR via L5/L187). No return value;
; effects are UART replies (L73/L184/L921..L924), motor/PWM actions and
; EEPROM/BQ77 writes - see the cpi/branch chains below. Known command codes
; (partly [Unverified]):
;   16 banner, 17/18 voltage readback, 19/20/23 motor test, 21/22 charge test,
;   24..31/63 EEPROM-mirror read/write, 32..38 EEPROM reads, 33 halt loop,
;   35 BQ77 dump (L953), 45 factory reset (L626), 48..51 power level,
;   54..58 threshold dump, 59..62 flags, 64..71 EEPROM block 2 read/write,
;   80/81 calibration mode.
C:00562 940E L77:    call Fprlg
C:00564 2899
C:00566 9723         sbiw r29:r28, 3
C:00568 E080         ldi r24, 0
C:0056A 9100         lds r16, 0x71E
C:0056C 071E
C:0056E 3100         cpi r16, 16
C:00570 F439         brne L78
C:00572 D2C3         rcall L184
C:00574 E100         ldi r16, 16
C:00576 DFEA         rcall L73
C:00578 E202         ldi r16, 34
C:0057A DFE8         rcall L73
C:0057C DF9C         rcall L64
C:0057E C295         rjmp L174
C:00580 9110 L78:    lds r17, 0x382
C:00582 0382
C:00584 3101         cpi r16, 17
C:00586 F011         breq L79
C:00588 3102         cpi r16, 18
C:0058A F461         brne L82
C:0058C 2311 L79:    tst r17
C:0058E F5A9         brne L90
C:00590 3101         cpi r16, 17
C:00592 F419         brne L80
C:00594 EF00         ldi r16, 240
C:00596 E01A         ldi r17, 10
C:00598 C002         rjmp L81
C:0059A E608 L80:    ldi r16, 104
C:0059C E110         ldi r17, 16
C:0059E DE4E L81:    rcall L23
C:005A0 2F80         mov r24, r16
C:005A2 C029         rjmp L89
C:005A4 3103 L82:    cpi r16, 19
C:005A6 F021         breq L83
C:005A8 3104         cpi r16, 20
C:005AA F011         breq L83
C:005AC 3107         cpi r16, 23
C:005AE F539         brne L91
C:005B0 2311 L83:    tst r17
C:005B2 F519         brne L90
C:005B4 9A5E         sbi 0x0B, 6 ; PORTD6 12VLDO
C:005B6 9A2A         sbi 0x05, 2 ; PORTB2 Brush Motor
C:005B8 9100         lds r16, 0x4BD
C:005BA 04BD
C:005BC FD04         sbrc r16, 4
C:005BE C002         rjmp L84
C:005C0 E044         ldi r20, 4
C:005C2 D2BE         rcall L195
C:005C4 D293 L84:    rcall L183
C:005C6 3103         cpi r16, 19
C:005C8 F419         brne L85
C:005CA E000         ldi r16, 0
C:005CC E010         ldi r17, 0
C:005CE C009         rjmp L87
C:005D0 3104 L85:    cpi r16, 20
C:005D2 F419         brne L86
C:005D4 EE08         ldi r16, 232
C:005D6 E013         ldi r17, 3
C:005D8 C004         rjmp L87
C:005DA 3107 L86:    cpi r16, 23
C:005DC F421         brne L88
C:005DE E00C         ldi r16, 12
C:005E0 EF1E         ldi r17, 254
C:005E2 DECF L87:    rcall L49
C:005E4 2F80         mov r24, r16
C:005E6 982A L88:    cbi 0x05, 2 ; PORTB2 Brush motor
C:005E8 985E         cbi 0x0B, 6 ; PORTD6 12VLDO
C:005EA 9100         lds r16, 0x4BD
C:005EC 04BD
C:005EE FD04         sbrc r16, 4
C:005F0 C002         rjmp L89
C:005F2 E040         ldi r20, 0
C:005F4 D2A5         rcall L195
C:005F6 2388 L89:    tst r24
C:005F8 F4F9         brne L95
C:005FA DFAD L90:    rcall L76
C:005FC C257         rjmp L175
C:005FE 3105 L91:    cpi r16, 21
C:00600 F011         breq L92
C:00602 3106         cpi r16, 22
C:00604 F4D9         brne L96
C:00606 2311 L92:    tst r17
C:00608 F7C1         brne L90
C:0060A 9A5E         sbi 0x0B, 6 ; PORTD6 12VLDO
C:0060C 940E         call L1264
C:0060E 2326
C:00610 E000         ldi r16, 0
C:00612 E010         ldi r17, 0
C:00614 EC28         ldi r18, 200
C:00616 E432         ldi r19, 66
C:00618 940E         call L1256
C:0061A 22E9
C:0061C D267         rcall L183
C:0061E 3105         cpi r16, 21
C:00620 F419         brne L93
C:00622 ED00         ldi r16, 208
C:00624 E017         ldi r17, 7
C:00626 C002         rjmp L94
C:00628 E100 L93:    ldi r16, 16
C:0062A E217         ldi r17, 39
C:0062C DF0B L94:    rcall L58
C:0062E 2F80         mov r24, r16
C:00630 940E         call L1266
C:00632 232E
C:00634 985E         cbi 0x0B, 6 ; PORTD6 12VLDO
C:00636 CFDF         rjmp L89
C:00638 DF8B L95:    rcall L74
C:0063A C238         rjmp L175
C:0063C 3108 L96:    cpi r16, 24
C:0063E F5C9         brne L102
C:00640 D263         rcall L186
C:00642 F2D9         breq L90
C:00644 D25B         rcall L185
C:00646 F2C9         breq L90
C:00648 019E         movw r19:r18, r29:r28
C:0064A 5F2E         subi r18, 254
C:0064C 4F3F         sbci r19, 255
C:0064E 9110         lds r17, 0x724
C:00650 0724
C:00652 9100         lds r16, 0x723
C:00654 0723
C:00656 D25F         rcall L187
C:00658 F281         breq L90
C:0065A 8189         ldd r24, Y+1
C:0065C 8198         ld r25, Y
C:0065E 81AA         ldd r26, Y+2
C:00660 D24C         rcall L184
C:00662 E108         ldi r16, 24
C:00664 D228         rcall L176
C:00666 E030         ldi r19, 0
C:00668 D2A1         rcall L207
C:0066A D261         rcall L192
C:0066C DF68         rcall L69
C:0066E 83A0         st Z, r26
C:00670 DF6B         rcall L72
C:00672 E0B0         ldi r27, 0
C:00674 C009         rjmp L99
C:00676 018C L97:    movw r17:r16, r25:r24
C:00678 0F0B         add r16, r27
C:0067A 1F13         adc r17, r19
C:0067C 940E         call L214
C:0067E 05F0
C:00680 D21A L98:    rcall L176
C:00682 E030         ldi r19, 0
C:00684 D293         rcall L207
C:00686 95B3         inc r27
C:00688 17BA L99:    cp r27, r26
C:0068A F490         brcc L101
C:0068C 9100         lds r16, 0x382
C:0068E 0382
C:00690 3001         cpi r16, 1
C:00692 F789         brne L97
C:00694 018C         movw r17:r16, r25:r24
C:00696 5206         subi r16, 38
C:00698 4010         sbci r17, 0
C:0069A 3A0C         cpi r16, 172
C:0069C 4010         sbci r17, 0
C:0069E F030         brcs L100
C:006A0 018C         movw r17:r16, r25:r24
C:006A2 5E0A         subi r16, 234
C:006A4 4010         sbci r17, 0
C:006A6 3106         cpi r16, 22
C:006A8 4013         sbci r17, 3
C:006AA F728         brcc L97
C:006AC E000 L100:   ldi r16, 0
C:006AE CFE8         rjmp L98
C:006B0 C1FC L101:   rjmp L174
C:006B2 310A L102:   cpi r16, 26
C:006B4 F439         brne L103
C:006B6 D221         rcall L184
C:006B8 E10A         ldi r16, 26
C:006BA D27D         rcall L208
C:006BC 8100         ld r16, Z
C:006BE D20A         rcall L181
C:006C0 8101         ldd r16, Z+1
C:006C2 C014         rjmp L107
C:006C4 310B L103:   cpi r16, 27
C:006C6 F451         brne L106
C:006C8 D21F         rcall L186
C:006CA F409         brne L104
C:006CC C1EF         rjmp L175
C:006CE D216 L104:   rcall L185
C:006D0 F409         brne L105
C:006D2 C1EC         rjmp L175
C:006D4 D1FC L105:   rcall L180
C:006D6 D254         rcall L202
C:006D8 ED42         ldi r20, 210
C:006DA C016         rjmp L111
C:006DC 310C L106:   cpi r16, 28
C:006DE F441         brne L108
C:006E0 D20C         rcall L184
C:006E2 E10C         ldi r16, 28
C:006E4 D268         rcall L208
C:006E6 8102         ldd r16, Z+2
C:006E8 D1F5         rcall L181
C:006EA 8103         ldd r16, Z+3
C:006EC D227 L107:   rcall L194
C:006EE C175         rjmp L166
C:006F0 310D L108:   cpi r16, 29
C:006F2 F461         brne L112
C:006F4 D209         rcall L186
C:006F6 F409         brne L109
C:006F8 C1D9         rjmp L175
C:006FA D200 L109:   rcall L185
C:006FC F409         brne L110
C:006FE C1D6         rjmp L175
C:00700 D1E6 L110:   rcall L180
C:00702 D227         rcall L198
C:00704 94F8         cli
C:00706 ED44         ldi r20, 212
C:00708 E050 L111:   ldi r21, 0
C:0070A C107         rjmp L155
C:0070C 310E L112:   cpi r16, 30
C:0070E F431         brne L113
C:00710 D1F4         rcall L184
C:00712 E10E         ldi r16, 30
C:00714 D254         rcall L209
C:00716 9120         lds r18, 0x5B7
C:00718 05B7
C:0071A C194         rjmp L168
C:0071C 310F L113:   cpi r16, 31
C:0071E F431         brne L114
C:00720 D1EC         rcall L184
C:00722 E10F         ldi r16, 31
C:00724 D24C         rcall L209
C:00726 9120         lds r18, 0x380
C:00728 0380
C:0072A C18C         rjmp L168
C:0072C 330F L114:   cpi r16, 63
C:0072E F431         brne L115
C:00730 D1E4         rcall L184
C:00732 E30F         ldi r16, 63
C:00734 D244         rcall L209
C:00736 9120         lds r18, 0x381
C:00738 0381
C:0073A C184         rjmp L168
C:0073C 3200 L115:   cpi r16, 32
C:0073E F449         brne L116
C:00740 D1DC         rcall L184
C:00742 E200         ldi r16, 32
C:00744 D22F         rcall L205
C:00746 9100         lds r16, 0x3A0
C:00748 03A0
C:0074A DF00         rcall L73
C:0074C 9100         lds r16, 0x3A1
C:0074E 03A1
C:00750 C118         rjmp L164
C:00752 3204 L116:   cpi r16, 36
C:00754 F459         brne L117
C:00756 DDD2         rcall L39
C:00758 01C8         movw r25:r24, r17:r16
C:0075A D1CF         rcall L184
C:0075C E204         ldi r16, 36
C:0075E D222         rcall L205
C:00760 D1E1         rcall L190
C:00762 8380         st Z, r24
C:00764 DEF1         rcall L72
C:00766 D1DE         rcall L190
C:00768 8390         st Z, r25
C:0076A C19D         rjmp L172
C:0076C 3205 L117:   cpi r16, 37
C:0076E F449         brne L118
C:00770 D1C4         rcall L184
C:00772 E205         ldi r16, 37
C:00774 D217         rcall L205
C:00776 9100         lds r16, 0x6E4
C:00778 06E4
C:0077A DEE8         rcall L73
C:0077C 9100         lds r16, 0x6E5
C:0077E 06E5
C:00780 C100         rjmp L164
C:00782 3201 L118:   cpi r16, 33
C:00784 F469         brne L120
C:00786 D1E2         rcall L196
C:00788 D1E1         rcall L196
C:0078A D1E0         rcall L196
C:0078C D1C7         rcall L188
C:0078E E001         ldi r16, 1
C:00790 D1C7         rcall L189
C:00792 D1C4         rcall L188
C:00794 E003         ldi r16, 3
C:00796 D1C4         rcall L189
C:00798 E001         ldi r16, 1
C:0079A 940E         call L1270
C:0079C 2347
; Endless loop - software halt. Reached via UART command 33; only a watchdog
; reset can recover from here.
C:0079E CFFF L119:   rjmp L119
C:007A0 3203 L120:   cpi r16, 35
C:007A2 F421         brne L121
C:007A4 E001         ldi r16, 1
C:007A6 940E         call L953
C:007A8 1ACB
C:007AA C180         rjmp L175
C:007AC 320D L121:   cpi r16, 45
C:007AE F419         brne L122
C:007B0 940E         call L626
C:007B2 11F1
C:007B4 C0C6         rjmp L158
C:007B6 320E L122:   cpi r16, 46
C:007B8 F409         brne L123
C:007BA C0C3         rjmp L158
C:007BC 320F L123:   cpi r16, 47
C:007BE F409         brne L124
C:007C0 C0C0         rjmp L158
C:007C2 3300 L124:   cpi r16, 48
C:007C4 F419         brne L125
C:007C6 9380         sts 0x383, r24
C:007C8 0383
C:007CA C0BB         rjmp L158
C:007CC 3301 L125:   cpi r16, 49
C:007CE F411         brne L126
C:007D0 E001         ldi r16, 1
C:007D2 C007         rjmp L128
C:007D4 3302 L126:   cpi r16, 50
C:007D6 F411         brne L127
C:007D8 E002         ldi r16, 2
C:007DA C003         rjmp L128
C:007DC 3303 L127:   cpi r16, 51
C:007DE F421         brne L129
C:007E0 E003         ldi r16, 3
C:007E2 9300 L128:   sts 0x383, r16
C:007E4 0383
C:007E6 C0AD         rjmp L158
C:007E8 330A L129:   cpi r16, 58
C:007EA F489         brne L130
C:007EC D186         rcall L184
C:007EE E30A         ldi r16, 58
C:007F0 DEAD         rcall L73
C:007F2 E004         ldi r16, 4
C:007F4 DEAB         rcall L73
C:007F6 9100         lds r16, 0x423
C:007F8 0423
C:007FA DEA8         rcall L73
C:007FC 9100         lds r16, 0x424
C:007FE 0424
C:00800 DEA5         rcall L73
C:00802 9100         lds r16, 0x420
C:00804 0420
C:00806 DEA2         rcall L73
C:00808 9100         lds r16, 0x421
C:0080A 0421
C:0080C C0BA         rjmp L164
C:0080E 330B L130:   cpi r16, 59
C:00810 F421         brne L131
C:00812 E001         ldi r16, 1
C:00814 9300         sts 0x384, r16
C:00816 0384
C:00818 C094         rjmp L158
C:0081A 330C L131:   cpi r16, 60
C:0081C F419         brne L132
C:0081E 9380         sts 0x384, r24
C:00820 0384
C:00822 C08F         rjmp L158
C:00824 330D L132:   cpi r16, 61
C:00826 F421         brne L133
C:00828 E001         ldi r16, 1
C:0082A 9300         sts 0x385, r16
C:0082C 0385
C:0082E C089         rjmp L158
C:00830 330E L133:   cpi r16, 62
C:00832 F419         brne L134
C:00834 9380         sts 0x385, r24
C:00836 0385
C:00838 C084         rjmp L158
C:0083A 3400 L134:   cpi r16, 64
C:0083C F449         brne L135
C:0083E D15D         rcall L184
C:00840 E400         ldi r16, 64
C:00842 D1B0         rcall L205
C:00844 9100         lds r16, 0x695
C:00846 0695
C:00848 DE81         rcall L73
C:0084A 9100         lds r16, 0x696
C:0084C 0696
C:0084E C099         rjmp L164
C:00850 3401 L135:   cpi r16, 65
C:00852 F479         brne L139
C:00854 2311         tst r17
C:00856 F009         breq L136
C:00858 C129         rjmp L175
C:0085A D156 L136:   rcall L186
C:0085C F409         brne L137
C:0085E C126         rjmp L175
C:00860 D14D L137:   rcall L185
C:00862 F409         brne L138
C:00864 C123         rjmp L175
C:00866 D130 L138:   rcall L179
C:00868 E9E5         ldi r30, 149
C:0086A E0F6         ldi r31, 6
C:0086C D189         rcall L202
C:0086E ED48         ldi r20, 216
C:00870 C053         rjmp L154
C:00872 3402 L139:   cpi r16, 66
C:00874 F449         brne L140
C:00876 D141         rcall L184
C:00878 E402         ldi r16, 66
C:0087A D194         rcall L205
C:0087C 9100         lds r16, 0x697
C:0087E 0697
C:00880 DE65         rcall L73
C:00882 9100         lds r16, 0x698
C:00884 0698
C:00886 C07D         rjmp L164
C:00888 3403 L140:   cpi r16, 67
C:0088A F479         brne L144
C:0088C 2311         tst r17
C:0088E F009         breq L141
C:00890 C10D         rjmp L175
C:00892 D13A L141:   rcall L186
C:00894 F409         brne L142
C:00896 C10A         rjmp L175
C:00898 D131 L142:   rcall L185
C:0089A F409         brne L143
C:0089C C107         rjmp L175
C:0089E D114 L143:   rcall L179
C:008A0 E9E7         ldi r30, 151
C:008A2 E0F6         ldi r31, 6
C:008A4 D16D         rcall L202
C:008A6 ED4A         ldi r20, 218
C:008A8 C037         rjmp L154
C:008AA 3404 L144:   cpi r16, 68
C:008AC F449         brne L145
C:008AE D125         rcall L184
C:008B0 E404         ldi r16, 68
C:008B2 D178         rcall L205
C:008B4 9100         lds r16, 0x699
C:008B6 0699
C:008B8 DE49         rcall L73
C:008BA 9100         lds r16, 0x69A
C:008BC 069A
C:008BE C061         rjmp L164
C:008C0 3405 L145:   cpi r16, 69
C:008C2 F479         brne L149
C:008C4 2311         tst r17
C:008C6 F009         breq L146
C:008C8 C0F1         rjmp L175
C:008CA D11E L146:   rcall L186
C:008CC F409         brne L147
C:008CE C0EE         rjmp L175
C:008D0 D115 L147:   rcall L185
C:008D2 F409         brne L148
C:008D4 C0EB         rjmp L175
C:008D6 D0F8 L148:   rcall L179
C:008D8 E9E9         ldi r30, 153
C:008DA E0F6         ldi r31, 6
C:008DC D151         rcall L202
C:008DE ED4C         ldi r20, 220
C:008E0 C01B         rjmp L154
C:008E2 3406 L149:   cpi r16, 70
C:008E4 F449         brne L150
C:008E6 D109         rcall L184
C:008E8 E406         ldi r16, 70
C:008EA D15C         rcall L205
C:008EC 9100         lds r16, 0x69B
C:008EE 069B
C:008F0 DE2D         rcall L73
C:008F2 9100         lds r16, 0x69C
C:008F4 069C
C:008F6 C045         rjmp L164
C:008F8 3407 L150:   cpi r16, 71
C:008FA F489         brne L156
C:008FC 2311         tst r17
C:008FE F009         breq L151
C:00900 C0D5         rjmp L175
C:00902 D102 L151:   rcall L186
C:00904 F409         brne L152
C:00906 C0D2         rjmp L175
C:00908 D0F9 L152:   rcall L185
C:0090A F409         brne L153
C:0090C C0CF         rjmp L175
C:0090E D0DC L153:   rcall L179
C:00910 E9EB         ldi r30, 155
C:00912 E0F6         ldi r31, 6
C:00914 D135         rcall L202
C:00916 ED4E         ldi r20, 222
C:00918 E051 L154:   ldi r21, 1
C:0091A DCDF L155:   rcall L36
C:0091C C011         rjmp L157
C:0091E 3500 L156:   cpi r16, 80
C:00920 F491         brne L159
C:00922 E001         ldi r16, 1
C:00924 9300         sts 0x382, r16
C:00926 0382
C:00928 9100         lds r16, 0x68A
C:0092A 068A
C:0092C 2300         tst r16
C:0092E F449         brne L158
C:00930 E001         ldi r16, 1
C:00932 9300         sts 0x68A, r16
C:00934 068A
C:00936 94F8         cli
C:00938 EC4D         ldi r20, 205
C:0093A E051         ldi r21, 1
C:0093C 940E         call Feew1
C:0093E 255C
C:00940 9478 L157:   sei
C:00942 D122 L158:   rcall L203
C:00944 C0AE         rjmp L170
C:00946 3501 L159:   cpi r16, 81
C:00948 F491         brne L163
C:0094A D0DE         rcall L186
C:0094C F409         brne L160
C:0094E C0AE         rjmp L175
C:00950 D0D5 L160:   rcall L185
C:00952 F409         brne L161
C:00954 C0AB         rjmp L175
C:00956 D0B8 L161:   rcall L179
C:00958 EAEA         ldi r30, 170
C:0095A E0F5         ldi r31, 5
C:0095C 8120         ld r18, Z
C:0095E 8131         ldd r19, Z+1
C:00960 1702         cp r16, r18
C:00962 0713         cpc r17, r19
C:00964 F009         breq L162
C:00966 C0A2         rjmp L175
C:00968 9380 L162:   sts 0x382, r24
C:0096A 0382
C:0096C CFEA         rjmp L158
C:0096E 3306 L163:   cpi r16, 54
C:00970 F451         brne L165
C:00972 D0C3         rcall L184
C:00974 E306         ldi r16, 54
C:00976 D116         rcall L205
C:00978 9100         lds r16, 0x494
C:0097A 0494
C:0097C DDE7         rcall L73
C:0097E 9100         lds r16, 0x495
C:00980 0495
C:00982 D0DC L164:   rcall L194
C:00984 C090         rjmp L172
C:00986 3307 L165:   cpi r16, 55
C:00988 F551         brne L167
C:0098A D0B7         rcall L184
C:0098C E307         ldi r16, 55
C:0098E D107         rcall L204
C:00990 ECE4         ldi r30, 196
C:00992 E0F4         ldi r31, 4
C:00994 D0E1         rcall L199
C:00996 ECA9         ldi r26, 201
C:00998 E0B4         ldi r27, 4
C:0099A D114         rcall L211
C:0099C 9120         lds r18, 0x4CB
C:0099E 04CB
C:009A0 D0C6         rcall L192
C:009A2 DDD1         rcall L71
C:009A4 ECEC         ldi r30, 204
C:009A6 E0F4         ldi r31, 4
C:009A8 D0D7         rcall L199
C:009AA 9120         lds r18, 0x4D1
C:009AC 04D1
C:009AE D0C2         rcall L193
C:009B0 D0E3         rcall L200
C:009B2 9120         lds r18, 0x4D2
C:009B4 04D2
C:009B6 D0BE         rcall L193
C:009B8 D0DF         rcall L200
C:009BA 9120         lds r18, 0x4D3
C:009BC 04D3
C:009BE D0BA         rcall L193
C:009C0 D0DB         rcall L200
C:009C2 9120         lds r18, 0x4D4
C:009C4 04D4
C:009C6 D0B6         rcall L193
C:009C8 D0D7         rcall L200
C:009CA 9120         lds r18, 0x4D5
C:009CC 04D5
C:009CE D0B2         rcall L193
C:009D0 D0D3         rcall L200
C:009D2 9120         lds r18, 0x4D6
C:009D4 04D6
C:009D6 D0A6         rcall L190
C:009D8 8320         st Z, r18
C:009DA 01FD L166:   movw r31:r30, r27:r26
C:009DC C065         rjmp L173
C:009DE 3308 L167:   cpi r16, 56
C:009E0 F599         brne L169
C:009E2 D08B         rcall L184
C:009E4 E308         ldi r16, 56
C:009E6 D0DB         rcall L204
C:009E8 EFA0         ldi r26, 240
C:009EA E0B4         ldi r27, 4
C:009EC D0EB         rcall L211
C:009EE 9120         lds r18, 0x4F2
C:009F0 04F2
C:009F2 DDA8         rcall L70
C:009F4 9120         lds r18, 0x506
C:009F6 0506
C:009F8 DDA5         rcall L70
C:009FA 9120         lds r18, 0x507
C:009FC 0507
C:009FE DDA2         rcall L70
C:00A00 9120         lds r18, 0x508
C:00A02 0508
C:00A04 DD9F         rcall L70
C:00A06 9120         lds r18, 0x509
C:00A08 0509
C:00A0A DD9C         rcall L70
C:00A0C 9120         lds r18, 0x50A
C:00A0E 050A
C:00A10 DD99         rcall L70
C:00A12 E0AB         ldi r26, 11
C:00A14 E0B5         ldi r27, 5
C:00A16 D0D6         rcall L211
C:00A18 9120         lds r18, 0x50D
C:00A1A 050D
C:00A1C D088         rcall L192
C:00A1E DD93         rcall L71
C:00A20 E0AE         ldi r26, 14
C:00A22 E0B5         ldi r27, 5
C:00A24 D0CF         rcall L211
C:00A26 9120         lds r18, 0x510
C:00A28 0510
C:00A2A D081         rcall L192
C:00A2C DD8C         rcall L71
C:00A2E 9100         lds r16, 0x511
C:00A30 0511
C:00A32 DD8C         rcall L73
C:00A34 9100         lds r16, 0x512
C:00A36 0512
C:00A38 DD89         rcall L73
C:00A3A E1A3         ldi r26, 19
C:00A3C E0B5         ldi r27, 5
C:00A3E D0C2         rcall L211
C:00A40 9120         lds r18, 0x515
C:00A42 0515
C:00A44 D074 L168:   rcall L192
C:00A46 C02E         rjmp L171
C:00A48 3309 L169:   cpi r16, 57
C:00A4A F581         brne L175
C:00A4C D056         rcall L184
C:00A4E E309         ldi r16, 57
C:00A50 DD7D         rcall L73
C:00A52 E00D         ldi r16, 13
C:00A54 DD7B         rcall L73
C:00A56 9120         lds r18, 0x516
C:00A58 0516
C:00A5A DD74         rcall L70
C:00A5C 9120         lds r18, 0x517
C:00A5E 0517
C:00A60 DD71         rcall L70
C:00A62 9120         lds r18, 0x518
C:00A64 0518
C:00A66 DD6E         rcall L70
C:00A68 9120         lds r18, 0x519
C:00A6A 0519
C:00A6C DD6B         rcall L70
C:00A6E 9120         lds r18, 0x51A
C:00A70 051A
C:00A72 DD68         rcall L70
C:00A74 9120         lds r18, 0x51B
C:00A76 051B
C:00A78 DD65         rcall L70
C:00A7A 9120         lds r18, 0x51C
C:00A7C 051C
C:00A7E DD62         rcall L70
C:00A80 9120         lds r18, 0x51D
C:00A82 051D
C:00A84 DD5F         rcall L70
C:00A86 9120         lds r18, 0x51E
C:00A88 051E
C:00A8A DD5C         rcall L70
C:00A8C 9120         lds r18, 0x51F
C:00A8E 051F
C:00A90 DD59         rcall L70
C:00A92 9120         lds r18, 0x520
C:00A94 0520
C:00A96 DD56         rcall L70
C:00A98 9120         lds r18, 0x521
C:00A9A 0521
C:00A9C DD53         rcall L70
C:00A9E 9120         lds r18, 0x522
C:00AA0 0522
C:00AA2 D042 L170:   rcall L191
C:00AA4 D00B L171:   rcall L177
C:00AA6 D00D L172:   rcall L178
C:00AA8 D067 L173:   rcall L200
C:00AAA DB4B L174:   rcall L13
C:00AAC E000 L175:   ldi r16, 0
C:00AAE 9300         sts 0x71E, r16
C:00AB0 071E
C:00AB2 9623         adiw r29:r28, 3
C:00AB4 CC05         rjmp L31
C:00AB6 91E0 L176:   lds r30, 0x77A
C:00AB8 077A
C:00ABA 9508         ret



C:00ABC DD40 L177:   rcall L69
C:00ABE 8320         st Z, r18
C:00AC0 9508         ret



C:00AC2 E7EA L178:   ldi r30, 122
C:00AC4 E0F7         ldi r31, 7
C:00AC6 9508         ret



C:00AC8 8109 L179:   ldd r16, Y+1
C:00ACA 8118         ld r17, Y
C:00ACC 9508         ret



C:00ACE EBE2 L180:   ldi r30, 178
C:00AD0 E0F5         ldi r31, 5
C:00AD2 CFFA         rjmp L179
C:00AD4 91A0 L181:   lds r26, 0x77A
C:00AD6 077A
C:00AD8 E0B0         ldi r27, 0
C:00ADA 5AAF         subi r26, 175
C:00ADC 4FB8         sbci r27, 248
C:00ADE 930C         st X, r16
C:00AE0 E7AA L182:   ldi r26, 122
C:00AE2 E0B7         ldi r27, 7
C:00AE4 910C         ld r16, X
C:00AE6 9503         inc r16
C:00AE8 930C         st X, r16
C:00AEA 9508         ret



C:00AEC E604 L183:   ldi r16, 100
C:00AEE 940E         call L1275
C:00AF0 235E
C:00AF2 95A8         wdr
C:00AF4 9100         lds r16, 0x71E
C:00AF6 071E
C:00AF8 9508         ret



; Send a value as ASCII over the UART TX path; tail-calls L12 to finish the
; response line. Workhorse of all UART read commands [Unverified]
C:00AFA CB19 L184:   rjmp L12
C:00AFC 019E L185:   movw r19:r18, r29:r28
C:00AFE 9110         lds r17, 0x722
C:00B00 0722
C:00B02 9100         lds r16, 0x721
C:00B04 0721
C:00B06 C007         rjmp L187
C:00B08 019E L186:   movw r19:r18, r29:r28
C:00B0A 5F2F         subi r18, 255
C:00B0C 4F3F         sbci r19, 255
C:00B0E 9110         lds r17, 0x720
C:00B10 0720
C:00B12 9100         lds r16, 0x71F
C:00B14 071F
C:00B16 DAE0 L187:   rcall Fdcby
C:00B18 2300         tst r16
C:00B1A 9508         ret



C:00B1C 9100 L188:   lds r16, 0x71E
C:00B1E 071E
C:00B20 940C L189:   jmp L1303
C:00B22 2455
C:00B24 D001 L190:   rcall L191
C:00B26 CD0B         rjmp L69
C:00B28 2FE0 L191:   mov r30, r16
C:00B2A E0F0         ldi r31, 0
C:00B2C 9508         ret



C:00B2E E0F0 L192:   ldi r31, 0
C:00B30 2FE0         mov r30, r16
C:00B32 9508         ret



C:00B34 DFF9 L193:   rcall L191
C:00B36 DFC2         rcall L177
C:00B38 01FD         movw r31:r30, r27:r26
C:00B3A 9508         ret



C:00B3C DCFD L194:   rcall L67
C:00B3E C01E         rjmp L201
C:00B40 E050 L195:   ldi r21, 0
C:00B42 E021         ldi r18, 1
C:00B44 E030         ldi r19, 0
C:00B46 E002         ldi r16, 2
C:00B48 940C         jmp L216
C:00B4A 05FE
C:00B4C E002 L196:   ldi r16, 2
C:00B4E CFE8         rjmp L189
C:00B50 1DF1 L197:   adc r31, r1
C:00B52 8302 L198:   std Z+2, r16
C:00B54 8313         std Z+3, r17
C:00B56 9508         ret



C:00B58 8100 L199:   ld r16, Z
C:00B5A DFBC         rcall L181
C:00B5C 8101         ldd r16, Z+1
C:00B5E DFBA         rcall L181
C:00B60 8122         ldd r18, Z+2
C:00B62 E0B0         ldi r27, 0
C:00B64 2FA0         mov r26, r16
C:00B66 5AAF         subi r26, 175
C:00B68 4FB8         sbci r27, 248
C:00B6A 932C         st X, r18
C:00B6C DFB9         rcall L182
C:00B6E 8103         ldd r16, Z+3
C:00B70 DFB1         rcall L181
C:00B72 8104         ldd r16, Z+4
C:00B74 DFE3         rcall L194
C:00B76 01FD         movw r31:r30, r27:r26
C:00B78 8100 L200:   ld r16, Z
C:00B7A 9503         inc r16
C:00B7C 8300 L201:   st Z, r16
C:00B7E 9508         ret



C:00B80 8300 L202:   st Z, r16
C:00B82 8311         std Z+1, r17
C:00B84 94F8         cli
C:00B86 9508         ret



C:00B88 DAD2 L203:   rcall L12
C:00B8A 9120         lds r18, 0x71E
C:00B8C 071E
C:00B8E DCD4         rcall L67
C:00B90 8320         st Z, r18
C:00B92 DF97         rcall L178
C:00B94 DFF1         rcall L200
C:00B96 D014         rcall L210
C:00B98 9120         lds r18, 0x71E
C:00B9A 071E
C:00B9C 9508         ret



C:00B9E DCD6 L204:   rcall L73
C:00BA0 E103         ldi r16, 19
C:00BA2 CCD4         rjmp L73
; UART write-command helper: stores a value into the EEPROM-mirror RAM
; [Unverified]
C:00BA4 D001 L205:   rcall L206
C:00BA6 E002         ldi r16, 2
C:00BA8 91E0 L206:   lds r30, 0x77A
C:00BAA 077A
C:00BAC DCC7 L207:   rcall L68
C:00BAE 8300         st Z, r16
C:00BB0 E7EA         ldi r30, 122
C:00BB2 E0F7         ldi r31, 7
C:00BB4 CFE1         rjmp L200
; Wraps L205 (write value into EEPROM-mirror RAM) [Unverified]
C:00BB6 DFF6 L208:   rcall L205
C:00BB8 EBE2         ldi r30, 178
C:00BBA E0F5         ldi r31, 5
C:00BBC 9508         ret



; Sends text via L73 (used to answer UART read commands) [Unverified]
C:00BBE DCC6 L209:   rcall L73
C:00BC0 E001 L210:   ldi r16, 1
C:00BC2 CCC4         rjmp L73
C:00BC4 910D L211:   ld r16, X+
C:00BC6 DCC2         rcall L73
C:00BC8 910C         ld r16, X
C:00BCA CCC0         rjmp L73
C:00BCC 94F8 L212:   cli
C:00BCE 99F9 L213:   sbic 0x1F, 1
C:00BD0 CFFE         rjmp L213
C:00BD2 BD12         out 0x22, r17 ; EEARH
C:00BD4 BD01         out 0x21, r16 ; EEARL
C:00BD6 BD20         out 0x20, r18 ; EEDR
C:00BD8 9AFA         sbi 0x1F, 2 ; EECR:EEMPE
C:00BDA 9AF9         sbi 0x1F, 1 ; EECR:EEPE
C:00BDC 9478         sei
C:00BDE 9508         ret



C:00BE0 99F9 L214:   sbic 0x1F, 1
C:00BE2 CFFE         rjmp L214
C:00BE4 BD12         out 0x22, r17 ; EEARH
C:00BE6 BD01         out 0x21, r16; EEARL
C:00BE8 9AF8         sbi 0x1F, 0 ; EECR:EERE
C:00BEA B500         in r16, 0x20 ; EEDR (EEPROM data)
C:00BEC 9508         ret


; Setup TWI Clock
C:00BEE E204 Ftwrsp: ldi r16, 36
C:00BF0 9300         sts 0xB8, r16 ; TWBR (TWI Bit rate). Thsi is part of a divider for the CPU clock
C:00BF2 00B8
C:00BF4 E000         ldi r16, 0
C:00BF6 9300         sts 0xB9, r16 ; TWSR (prescaler set to 1, i.e. 0x00)
C:00BF8 00B9
C:00BFA 9508         ret



; TWI (I2C) master: send one byte to the BQ77PL900.
; Transaction: START, SLA+W (0x20), data byte, STOP.
; Input: r18 = data byte, r25:r24 = timeout counter.
; Output: r16 = 0 on success, 8 on timeout; global TWI error flag 0x39D set on
; bus errors (via L257).
C:00BFC 2F19 L216:   mov r17, r25
C:00BFE 2F68         mov r22, r24
C:00C00 EA04         ldi r16, 164
C:00C02 D094         rcall L264
C:00C04 C001         rjmp L218
C:00C06 9701 L217:   sbiw r25:r24, 1
C:00C08 D08A L218:   rcall L260
C:00C0A FD07         sbrc r16, 7
C:00C0C C002         rjmp L219
C:00C0E D084         rcall L259
C:00C10 F7D1         brne L217
C:00C12 D088 L219:   rcall L261
C:00C14 C001         rjmp L221
C:00C16 9701 L220:   sbiw r25:r24, 1
C:00C18 D082 L221:   rcall L260
C:00C1A FD07         sbrc r16, 7
C:00C1C C002         rjmp L222
C:00C1E D07C         rcall L259
C:00C20 F7D1         brne L220
C:00C22 D069 L222:   rcall L254
C:00C24 F4C1         brne L229
C:00C26 9320         sts 0xBB, r18
C:00C28 00BB
C:00C2A D07F         rcall L263
C:00C2C C001         rjmp L224
C:00C2E 9701 L223:   sbiw r25:r24, 1
C:00C30 D076 L224:   rcall L260
C:00C32 FD07         sbrc r16, 7
C:00C34 C002         rjmp L225
C:00C36 D070         rcall L259
C:00C38 F7D1         brne L223
C:00C3A D064 L225:   rcall L256
C:00C3C F461         brne L229
C:00C3E 9340         sts 0xBB, r20
C:00C40 00BB
C:00C42 D073         rcall L263
C:00C44 C001         rjmp L227
C:00C46 9701 L226:   sbiw r25:r24, 1
C:00C48 D06A L227:   rcall L260
C:00C4A FD07         sbrc r16, 7
C:00C4C C002         rjmp L228
C:00C4E D064         rcall L259
C:00C50 F7D1         brne L226
C:00C52 D058 L228:   rcall L256
C:00C54 F019         breq L230
C:00C56 D059 L229:   rcall L257
C:00C58 E008         ldi r16, 8
C:00C5A C002         rjmp L231
C:00C5C D059 L230:   rcall L258
C:00C5E E000         ldi r16, 0
C:00C60 2F86 L231:   mov r24, r22
C:00C62 2F91         mov r25, r17
C:00C64 9508         ret



; TWI master: write a register address, then repeated START, SLA+R (0x21) and
; read one data byte from the BQ77PL900.
; Input: r18 = register address, r25:r24 = timeout, r21:r20 = destination ptr.
; Output: received byte at [r21:r20]; r16 = 0 ok / 8 timeout; 0x39D set on error.
C:00C66 2F19 L232:   mov r17, r25
C:00C68 2F68         mov r22, r24
C:00C6A EA04         ldi r16, 164
C:00C6C D05F         rcall L264
C:00C6E C001         rjmp L234
C:00C70 9701 L233:   sbiw r25:r24, 1
C:00C72 D055 L234:   rcall L260
C:00C74 FD07         sbrc r16, 7
C:00C76 C002         rjmp L235
C:00C78 D04F         rcall L259
C:00C7A F7D1         brne L233
C:00C7C D053 L235:   rcall L261
C:00C7E C001         rjmp L237
C:00C80 9701 L236:   sbiw r25:r24, 1
C:00C82 D04D L237:   rcall L260
C:00C84 FD07         sbrc r16, 7
C:00C86 C002         rjmp L238
C:00C88 D047         rcall L259
C:00C8A F7D1         brne L236
C:00C8C D034 L238:   rcall L254
C:00C8E F509         brne L248
C:00C90 9320         sts 0xBB, r18
C:00C92 00BB
C:00C94 D04A         rcall L263
C:00C96 C001         rjmp L240
C:00C98 9701 L239:   sbiw r25:r24, 1
C:00C9A D041 L240:   rcall L260
C:00C9C FD07         sbrc r16, 7
C:00C9E C002         rjmp L241
C:00CA0 D03B         rcall L259
C:00CA2 F7D1         brne L239
C:00CA4 D02F L241:   rcall L256
C:00CA6 F4A9         brne L248
C:00CA8 EA04         ldi r16, 164
C:00CAA D040         rcall L264
C:00CAC C001         rjmp L243
C:00CAE 9701 L242:   sbiw r25:r24, 1
C:00CB0 D036 L243:   rcall L260
C:00CB2 FD07         sbrc r16, 7
C:00CB4 C002         rjmp L244
C:00CB6 D030         rcall L259
C:00CB8 F7D1         brne L242
C:00CBA E201 L244:   ldi r16, 33
C:00CBC D034         rcall L262
C:00CBE C001         rjmp L246
C:00CC0 9701 L245:   sbiw r25:r24, 1
C:00CC2 D02D L246:   rcall L260
C:00CC4 FD07         sbrc r16, 7
C:00CC6 C002         rjmp L247
C:00CC8 D027         rcall L259
C:00CCA F7D1         brne L245
C:00CCC D017 L247:   rcall L255
C:00CCE 3400         cpi r16, 64
C:00CD0 F019         breq L249
C:00CD2 D01B L248:   rcall L257
C:00CD4 E008         ldi r16, 8
C:00CD6 C00E         rjmp L253
C:00CD8 D028 L249:   rcall L263
C:00CDA C001         rjmp L251
C:00CDC 9701 L250:   sbiw r25:r24, 1
C:00CDE D01F L251:   rcall L260
C:00CE0 FD07         sbrc r16, 7
C:00CE2 C002         rjmp L252
C:00CE4 D019         rcall L259
C:00CE6 F7D1         brne L250
C:00CE8 9100 L252:   lds r16, 0xBB
C:00CEA 00BB
C:00CEC 01FA         movw r31:r30, r21:r20
C:00CEE 8300         st Z, r16
C:00CF0 D00F         rcall L258
C:00CF2 E000         ldi r16, 0
C:00CF4 CFB5 L253:   rjmp L231
; TWI helper: compare bus status (via L255) with 0x18 (SLA+W transmitted, ACK
; received); returns with Z flag set on match.
C:00CF6 D002 L254:   rcall L255
C:00CF8 3108         cpi r16, 24
C:00CFA 9508         ret



; TWI helper: read TWSR and mask off the prescaler bits (r16 = TWSR & 0xF8).
C:00CFC 9100 L255:   lds r16, 0xB9
C:00CFE 00B9
C:00D00 7F08         andi r16, 248
C:00D02 9508         ret



; TWI helper: compare bus status with 0x28 (data byte transmitted, ACK
; received); returns with Z flag set on match.
C:00D04 DFFB L256:   rcall L255
C:00D06 3208         cpi r16, 40
C:00D08 9508         ret



; TWI error handler: sets the global TWI error flag 0x39D = 1.
C:00D0A E001 L257:   ldi r16, 1
C:00D0C 9300         sts 0x39D, r16
C:00D0E 039D
; TWI helper: send STOP condition (TWCR = 0x94 = TWINT|TWSTO|TWEN).
C:00D10 E904 L258:   ldi r16, 148
C:00D12 9300         sts 0xBC, r16
C:00D14 00BC
C:00D16 9508         ret



; TWI helper: r16 = r24 | r25 (zero flag tests whether the timeout counter
; has expired).
C:00D18 2F08 L259:   mov r16, r24
C:00D1A 2B09         or r16, r25
C:00D1C 9508         ret



; TWI helper: read TWCR into r16 (used to poll the TWINT flag).
C:00D1E 9100 L260:   lds r16, 0xBC
C:00D20 00BC
C:00D22 9508         ret



; TWI helper: load TWDR = 0x20 (SLA+W address of the BQ77PL900).
C:00D24 E200 L261:   ldi r16, 32
C:00D26 9300 L262:   sts 0xBB, r16
C:00D28 00BB
; TWI helper: TWCR = 0x84 (TWINT|TWEN) to advance the transaction after
; writing TWDR.
C:00D2A E804 L263:   ldi r16, 132
C:00D2C 9300 L264:   sts 0xBC, r16
C:00D2E 00BC
C:00D30 EF8F         ser r24
C:00D32 EF9F         ser r25
C:00D34 9508         ret



; TWI master: read a byte from a BQ77 register with up to 3 retries (uses
; L232 with a local buffer).
; Input: r18 = register address, r19:r18 = timeout, r21:r20 = destination ptr.
; Output: byte copied to the destination; retry count kept in r4.
C:00D36 940E L265:   call L1506
C:00D38 2897
C:00D3A 9721         sbiw r29:r28, 1
C:00D3C 2E50         mov r5, r16
C:00D3E 01C9         movw r25:r24, r19:r18
C:00D40 01DA         movw r27:r26, r21:r20
C:00D42 01AE         movw r21:r20, r29:r28
C:00D44 DF90         rcall L232
C:00D46 2300         tst r16
C:00D48 F069         breq L267
C:00D4A E003         ldi r16, 3
C:00D4C 2E40         mov r4, r16
C:00D4E 01AE L266:   movw r21:r20, r29:r28
C:00D50 019C         movw r19:r18, r25:r24
C:00D52 2D05         mov r16, r5
C:00D54 DF88         rcall L232
C:00D56 2300         tst r16
C:00D58 F029         breq L267
C:00D5A DFDA         rcall L258
C:00D5C 944A         dec r4
C:00D5E F7B9         brne L266
C:00D60 E008         ldi r16, 8
C:00D62 C004         rjmp L268
C:00D64 8108 L267:   ld r16, Y
C:00D66 01FD         movw r31:r30, r27:r26
C:00D68 8300         st Z, r16
C:00D6A E000         ldi r16, 0
C:00D6C 9621 L268:   adiw r29:r28, 1
C:00D6E E0E6         ldi r30, 6
C:00D70 940C         jmp L1514
C:00D72 28A8



; Called during init by L693
C:00D74 940E L269:   call Fioini ; Initialize IO ports
C:00D76 0D0E
C:00D78 940E         call Ftwrsp ; Setup TWI clock
C:00D7A 05F7
; USART0 registers written inside L1302 (not SRAM):
;   UCSR0B = 0x98 (RXCIE0|TXEN0|RXEN0), UCSR0C = 0x06 (8 data bits, 1 stop),
;   UBRR0 = 51 -> 9600 baud at 8 MHz clock.
C:00D7C E303         ldi r16, 51
C:00D7E E010         ldi r17, 0
C:00D80 940E         call L1302 ; dont know why this is a label. could be inlined, since only used once. Probably compiler optimization.
C:00D82 244A
C:00D84 940E         call Fadstp ; set up ADC
C:00D86 005E
C:00D88 940E         call Ft0set ; setup timer 0
C:00D8A 22D0
C:00D8C 940C         jmp L1262
C:00D8E 231A
C:00D90 E020 L270:   ldi r18, 0
C:00D92 E030         ldi r19, 0
C:00D94 E000         ldi r16, 0
C:00D96 D057 L271:   rcall L286
C:00D98 E062 L272:   ldi r22, 2
C:00D9A 9F16         mul r17, r22
C:00D9C EBE8         ldi r30, 184
C:00D9E E0F5         ldi r31, 5
C:00DA0 D057         rcall L287
C:00DA2 ECE0         ldi r30, 192
C:00DA4 E0F5         ldi r31, 5
C:00DA6 D05D         rcall L288
C:00DA8 F3B8         brcs L272
C:00DAA 9503         inc r16
C:00DAC 3002         cpi r16, 2
C:00DAE F398         brcs L271
C:00DB0 E000         ldi r16, 0
C:00DB2 E010 L273:   ldi r17, 0
C:00DB4 E044 L274:   ldi r20, 4
C:00DB6 9F04         mul r16, r20
C:00DB8 ECE8         ldi r30, 200
C:00DBA E0F5         ldi r31, 5
C:00DBC D03C         rcall L284
C:00DBE F3D0         brcs L274
C:00DC0 9503         inc r16
C:00DC2 300A         cpi r16, 10
C:00DC4 F3B0         brcs L273
C:00DC6 D334         rcall L361
C:00DC8 D02D         rcall L282
C:00DCA EDEC         ldi r30, 220
C:00DCC E0F6         ldi r31, 6
C:00DCE D028         rcall L281
C:00DD0 EDEE         ldi r30, 222
C:00DD2 E0F6         ldi r31, 6
C:00DD4 C021         rjmp L280
C:00DD6 E020 L275:   ldi r18, 0
C:00DD8 E030         ldi r19, 0
C:00DDA E000         ldi r16, 0
C:00DDC D034 L276:   rcall L286
C:00DDE E062 L277:   ldi r22, 2
C:00DE0 9F16         mul r17, r22
C:00DE2 D316         rcall L354
C:00DE4 D035         rcall L287
C:00DE6 EAE8         ldi r30, 168
C:00DE8 E0F6         ldi r31, 6
C:00DEA D03B         rcall L288
C:00DEC F3C0         brcs L277
C:00DEE 9503         inc r16
C:00DF0 3002         cpi r16, 2
C:00DF2 F3A0         brcs L276
C:00DF4 E000         ldi r16, 0
C:00DF6 E010 L278:   ldi r17, 0
C:00DF8 E044 L279:   ldi r20, 4
C:00DFA 9F04         mul r16, r20
C:00DFC EBE0         ldi r30, 176
C:00DFE E0F6         ldi r31, 6
C:00E00 D01A         rcall L284
C:00E02 F3D0         brcs L279
C:00E04 9503         inc r16
C:00E06 300A         cpi r16, 10
C:00E08 F3B0         brcs L278
C:00E0A D2FA         rcall L352
C:00E0C D00B         rcall L282
C:00E0E EEE0         ldi r30, 224
C:00E10 E0F6         ldi r31, 6
C:00E12 D006         rcall L281
C:00E14 EEE2         ldi r30, 226
C:00E16 E0F6         ldi r31, 6
C:00E18 D308 L280:   rcall L360
C:00E1A 0F02         add r16, r18
C:00E1C 1F13         adc r17, r19
C:00E1E 9508         ret



C:00E20 D304 L281:   rcall L360
C:00E22 C006         rjmp L283
C:00E24 8100 L282:   ld r16, Z
C:00E26 8111         ldd r17, Z+1
C:00E28 0F20         add r18, r16
C:00E2A 1F31         adc r19, r17
C:00E2C 8102         ldd r16, Z+2
C:00E2E 8113         ldd r17, Z+3
C:00E30 0F20 L283:   add r18, r16
C:00E32 1F31         adc r19, r17
C:00E34 9508         ret



C:00E36 D320 L284:   rcall L374
C:00E38 E042         ldi r20, 2
C:00E3A 9F14         mul r17, r20
C:00E3C D31D         rcall L374
C:00E3E D5AE         rcall L402
C:00E40 9513 L285:   inc r17
C:00E42 3012         cpi r17, 2
C:00E44 9508         ret



C:00E46 E010 L286:   ldi r17, 0
C:00E48 E044         ldi r20, 4
C:00E4A 9F04         mul r16, r20
C:00E4C 01A0         movw r21:r20, r1:r0
C:00E4E 9508         ret



C:00E50 0FE4 L287:   add r30, r20
C:00E52 1FF5         adc r31, r21
C:00E54 0DE0         add r30, r0
C:00E56 1DF1         adc r31, r1
C:00E58 8160         ld r22, Z
C:00E5A 8171         ldd r23, Z+1
C:00E5C 0F26         add r18, r22
C:00E5E 1F37         adc r19, r23
C:00E60 9508         ret



C:00E62 DFF6 L288:   rcall L287
C:00E64 CFED         rjmp L285
; Read BQ77 cell/battery data into the RAM arrays using the pointer registers
; r10..r15 (targets 0x6D8, 0x66A, 0x5F0). Called from L375.
; [Unverified: exact data layout]
C:00E66 940E L289:   call L1501
C:00E68 288D
C:00E6A 24FF         clr r15
C:00E6C ED08         ldi r16, 216
C:00E6E 2EA0         mov r10, r16
C:00E70 E006         ldi r16, 6
C:00E72 2EB0         mov r11, r16
C:00E74 E60A         ldi r16, 106
C:00E76 2EC0         mov r12, r16
C:00E78 E006         ldi r16, 6
C:00E7A 2ED0         mov r13, r16
C:00E7C E5A6         ldi r26, 86
C:00E7E E0B6         ldi r27, 6
C:00E80 EF00         ldi r16, 240
C:00E82 2E60         mov r6, r16
C:00E84 E005         ldi r16, 5
C:00E86 2E70         mov r7, r16
C:00E88 94F3 L290:   inc r15
C:00E8A ED42         ldi r20, 210
C:00E8C D2C4         rcall L355
C:00E8E EBE2         ldi r30, 178
C:00E90 E0F5         ldi r31, 5
C:00E92 D492         rcall L389
C:00E94 ED44         ldi r20, 212
C:00E96 D2C3         rcall L357
C:00E98 ED46         ldi r20, 214
C:00E9A D2B0         rcall L351
C:00E9C 8304         std Z+4, r16
C:00E9E ED47         ldi r20, 215
C:00EA0 D2AD         rcall L351
C:00EA2 8305         std Z+5, r16
C:00EA4 ED48         ldi r20, 216
C:00EA6 D2B7         rcall L355
C:00EA8 EDE7         ldi r30, 215
C:00EAA E0F4         ldi r31, 4
C:00EAC D485         rcall L389
C:00EAE ED4A         ldi r20, 218
C:00EB0 D2B6         rcall L357
C:00EB2 ED4C         ldi r20, 220
C:00EB4 D2B2         rcall L356
C:00EB6 ED4E         ldi r20, 222
C:00EB8 D2AE         rcall L355
C:00EBA D286         rcall L341
C:00EBC EE40         ldi r20, 224
C:00EBE D2AB         rcall L355
C:00EC0 D472         rcall L385
C:00EC2 EE42         ldi r20, 226
C:00EC4 D2A8         rcall L355
C:00EC6 D46B         rcall L383
C:00EC8 EE44         ldi r20, 228
C:00ECA D2A5         rcall L355
C:00ECC D465         rcall L382
C:00ECE EE46         ldi r20, 230
C:00ED0 E050         ldi r21, 0
C:00ED2 940E         call Feer4
C:00ED4 254A
C:00ED6 D45D         rcall L381
C:00ED8 8B20         std Z+16, r18
C:00EDA 8B31         std Z+17, r19
C:00EDC EF4A         ldi r20, 250
C:00EDE D29B         rcall L355
C:00EE0 EBE8         ldi r30, 184
C:00EE2 E0F5         ldi r31, 5
C:00EE4 D469         rcall L389
C:00EE6 EF4C         ldi r20, 252
C:00EE8 D29A         rcall L357
C:00EEA EF4E         ldi r20, 254
C:00EEC D296         rcall L356
C:00EEE E040         ldi r20, 0
C:00EF0 D269         rcall L339
C:00EF2 E042         ldi r20, 2
C:00EF4 D252         rcall L333
C:00EF6 ECE0         ldi r30, 192
C:00EF8 E0F5         ldi r31, 5
C:00EFA D45E         rcall L389
C:00EFC E044         ldi r20, 4
C:00EFE D26A         rcall L343
C:00F00 E046         ldi r20, 6
C:00F02 D277         rcall L348
C:00F04 E048         ldi r20, 8
C:00F06 E051         ldi r21, 1
C:00F08 D262         rcall L342
C:00F0A D2AD L291:   rcall L370
C:00F0C ECE8         ldi r30, 200
C:00F0E E0F5         ldi r31, 5
C:00F10 D2B3         rcall L374
C:00F12 E06A         ldi r22, 10
C:00F14 E071         ldi r23, 1
C:00F16 D261         rcall L345
C:00F18 F3C0         brcs L291
C:00F1A E342         ldi r20, 50
C:00F1C D23E         rcall L333
C:00F1E 01F3         movw r31:r30, r7:r6
C:00F20 D44B         rcall L389
C:00F22 E344         ldi r20, 52
C:00F24 D257         rcall L343
C:00F26 E440         ldi r20, 64
C:00F28 E052         ldi r21, 2
C:00F2A D261         rcall L347
C:00F2C EDEC         ldi r30, 220
C:00F2E E0F6         ldi r31, 6
C:00F30 D443         rcall L389
C:00F32 E442         ldi r20, 66
C:00F34 E052         ldi r21, 2
C:00F36 D25B         rcall L347
C:00F38 EDEE         ldi r30, 222
C:00F3A E0F6         ldi r31, 6
C:00F3C D43D         rcall L389
C:00F3E E020         ldi r18, 0
C:00F40 D20D L292:   rcall L322
C:00F42 E347         ldi r20, 55
C:00F44 D235         rcall L337
C:00F46 D438         rcall L389
C:00F48 E44B         ldi r20, 75
C:00F4A D232         rcall L337
C:00F4C D41B         rcall L378
C:00F4E D20D         rcall L326
C:00F50 F3B8         brcs L292
C:00F52 E54F         ldi r20, 95
C:00F54 D222         rcall L333
C:00F56 EFE4         ldi r30, 244
C:00F58 E0F5         ldi r31, 5
C:00F5A A700         lds r0, 0x70
C:00F5C A711         lds r1, 0x71
C:00F5E E641         ldi r20, 97
C:00F60 D21C         rcall L333
C:00F62 A702         lds r0, 0x72
C:00F64 A713         lds r1, 0x73
C:00F66 E643         ldi r20, 99
C:00F68 D218         rcall L333
C:00F6A A704         lds r0, 0x74
C:00F6C A715         lds r1, 0x75
C:00F6E E645         ldi r20, 101
C:00F70 D214         rcall L333
C:00F72 A706         lds r0, 0x76
C:00F74 A717         lds r1, 0x77
C:00F76 E741         ldi r20, 113
C:00F78 D210         rcall L333
C:00F7A AF02         std Z+58, r16
C:00F7C AF13         std Z+59, r17
C:00F7E E743         ldi r20, 115
C:00F80 D20C         rcall L333
C:00F82 E3E0         ldi r30, 48
C:00F84 E0F6         ldi r31, 6
C:00F86 D418         rcall L389
C:00F88 E745         ldi r20, 117
C:00F8A D207         rcall L333
C:00F8C E3E2         ldi r30, 50
C:00F8E E0F6         ldi r31, 6
C:00F90 D413         rcall L389
C:00F92 E747         ldi r20, 119
C:00F94 D202         rcall L333
C:00F96 E3E4         ldi r30, 52
C:00F98 E0F6         ldi r31, 6
C:00F9A D40E         rcall L389
C:00F9C 95A8         wdr
C:00F9E E020         ldi r18, 0
C:00FA0 D1DD L293:   rcall L322
C:00FA2 E2E4         ldi r30, 36
C:00FA4 E0F6         ldi r31, 6
C:00FA6 D268         rcall L374
C:00FA8 E667         ldi r22, 103
C:00FAA E071         ldi r23, 1
C:00FAC 0D60         add r22, r0
C:00FAE 1D71         adc r23, r1
C:00FB0 01AB         movw r21:r20, r23:r22
C:00FB2 D21D         rcall L347
C:00FB4 D401         rcall L389
C:00FB6 5E6E         subi r22, 238
C:00FB8 4F7F         sbci r23, 255
C:00FBA 01AB         movw r21:r20, r23:r22
C:00FBC D1F5         rcall L335
C:00FBE 9523         inc r18
C:00FC0 3025         cpi r18, 5
C:00FC2 F370         brcs L293
C:00FC4 E843         ldi r20, 131
C:00FC6 D1E6         rcall L331
C:00FC8 9300         sts 0x640, r16
C:00FCA 0640
C:00FCC E844         ldi r20, 132
C:00FCE D1E2         rcall L331
C:00FD0 9300         sts 0x641, r16
C:00FD2 0641
C:00FD4 E845         ldi r20, 133
C:00FD6 D1DE         rcall L331
C:00FD8 9300         sts 0x642, r16
C:00FDA 0642
C:00FDC E846         ldi r20, 134
C:00FDE D1DA         rcall L331
C:00FE0 9300         sts 0x643, r16
C:00FE2 0643
C:00FE4 E847         ldi r20, 135
C:00FE6 D1D6         rcall L331
C:00FE8 9300         sts 0x644, r16
C:00FEA 0644
C:00FEC E848         ldi r20, 136
C:00FEE D1D2         rcall L331
C:00FF0 9300         sts 0x645, r16
C:00FF2 0645
C:00FF4 E020         ldi r18, 0
C:00FF6 D1B2 L294:   rcall L322
C:00FF8 E843         ldi r20, 131
C:00FFA D1E0         rcall L338
C:00FFC 5F4A         subi r20, 250
C:00FFE 4F5F         sbci r21, 255
C:01000 D1F6         rcall L347
C:01002 E4E0         ldi r30, 64
C:01004 E0F6         ldi r31, 6
C:01006 D238         rcall L374
C:01008 D1DF         rcall L341
C:0100A 9523         inc r18
C:0100C 3025         cpi r18, 5
C:0100E F398         brcs L294
C:01010 E943         ldi r20, 147
C:01012 D1C3         rcall L333
C:01014 E5E0         ldi r30, 80
C:01016 E0F6         ldi r31, 6
C:01018 D3CF         rcall L389
C:0101A E945         ldi r20, 149
C:0101C D1DB         rcall L343
C:0101E E947         ldi r20, 151
C:01020 D1E8         rcall L348
C:01022 E949         ldi r20, 153
C:01024 D1BA         rcall L333
C:01026 930D         st X+, r16
C:01028 931C         st X, r17
C:0102A 9711         sbiw r27:r26, 1
C:0102C E94B         ldi r20, 155
C:0102E D1B5         rcall L333
C:01030 01FD         movw r31:r30, r27:r26
C:01032 D1F6         rcall L358
C:01034 E94D         ldi r20, 157
C:01036 D1DD         rcall L348
C:01038 E94F         ldi r20, 159
C:0103A D1C4         rcall L339
C:0103C EA41         ldi r20, 161
C:0103E D1AD         rcall L333
C:01040 D3B2         rcall L385
C:01042 EA43         ldi r20, 163
C:01044 D1AA         rcall L333
C:01046 D3AB         rcall L383
C:01048 EA45         ldi r20, 165
C:0104A D1A7         rcall L333
C:0104C D3A5         rcall L382
C:0104E EA47         ldi r20, 167
C:01050 D1A4         rcall L333
C:01052 D39F         rcall L381
C:01054 EA49         ldi r20, 169
C:01056 D1A1         rcall L333
C:01058 D399         rcall L380
C:0105A EA4B         ldi r20, 171
C:0105C E051         ldi r21, 1
C:0105E D1A4         rcall L335
C:01060 E020         ldi r18, 0
C:01062 D17C L295:   rcall L322
C:01064 EA4D         ldi r20, 173
C:01066 D1AA         rcall L338
C:01068 D1C2         rcall L347
C:0106A 01F6         movw r31:r30, r13:r12
C:0106C D1EE         rcall L365
C:0106E D17D         rcall L326
C:01070 F3C0         brcs L295
C:01072 EC41         ldi r20, 193
C:01074 D18F         rcall L331
C:01076 9300         sts 0x67E, r16
C:01078 067E
C:0107A EC42         ldi r20, 194
C:0107C D18E         rcall L333
C:0107E 01F6         movw r31:r30, r13:r12
C:01080 8B05         std Z+21, r16
C:01082 8B16         std Z+22, r17
C:01084 EC44         ldi r20, 196
C:01086 D189         rcall L333
C:01088 8B07         std Z+23, r16
C:0108A 8F10         std Z+24, r17
C:0108C EC46         ldi r20, 198
C:0108E D185         rcall L333
C:01090 8F01         std Z+25, r16
C:01092 8F12         std Z+26, r17
C:01094 EC48         ldi r20, 200
C:01096 D17E         rcall L331
C:01098 8F03         std Z+27, r16
C:0109A EC49         ldi r20, 201
C:0109C D17B         rcall L331
C:0109E 2EE0         mov r14, r16
C:010A0 8F04         std Z+28, r16
C:010A2 EC4A         ldi r20, 202
C:010A4 D177         rcall L331
C:010A6 8F05         std Z+29, r16
C:010A8 EC4B         ldi r20, 203
C:010AA D174         rcall L331
C:010AC 8F06         std Z+30, r16
C:010AE EC4C         ldi r20, 204
C:010B0 D171         rcall L331
C:010B2 8F07         std Z+31, r16
C:010B4 E020         ldi r18, 0
C:010B6 E030         ldi r19, 0
C:010B8 EC4E L296:   ldi r20, 206
C:010BA E051         ldi r21, 1
C:010BC 0F42         add r20, r18
C:010BE 1F53         adc r21, r19
C:010C0 D16A         rcall L332
C:010C2 01F9         movw r31:r30, r19:r18
C:010C4 57E5         subi r30, 117
C:010C6 4FF9         sbci r31, 249
C:010C8 8300         st Z, r16
C:010CA D14F         rcall L326
C:010CC F3A8         brcs L296
C:010CE EC4D         ldi r20, 205
C:010D0 D161         rcall L331
C:010D2 9300         sts 0x68A, r16
C:010D4 068A
C:010D6 ED48         ldi r20, 216
C:010D8 D160         rcall L333
C:010DA E9E5         ldi r30, 149
C:010DC E0F6         ldi r31, 6
C:010DE D36C         rcall L389
C:010E0 ED4A         ldi r20, 218
C:010E2 D15B         rcall L333
C:010E4 E9E7         ldi r30, 151
C:010E6 E0F6         ldi r31, 6
C:010E8 D367         rcall L389
C:010EA ED4C         ldi r20, 220
C:010EC D156         rcall L333
C:010EE E9E9         ldi r30, 153
C:010F0 E0F6         ldi r31, 6
C:010F2 D362         rcall L389
C:010F4 ED4E         ldi r20, 222
C:010F6 D151         rcall L333
C:010F8 E9EB         ldi r30, 155
C:010FA E0F6         ldi r31, 6
C:010FC D35D         rcall L389
C:010FE EE40         ldi r20, 224
C:01100 D14C         rcall L333
C:01102 E9ED         ldi r30, 157
C:01104 E0F6         ldi r31, 6
C:01106 D358         rcall L389
C:01108 EE42         ldi r20, 226
C:0110A D144         rcall L331
C:0110C 9300         sts 0x69F, r16
C:0110E 069F
C:01110 E040         ldi r20, 0
C:01112 E052         ldi r21, 2
C:01114 D16C         rcall L347
C:01116 D17C         rcall L354
C:01118 D34F         rcall L389
C:0111A E042         ldi r20, 2
C:0111C E052         ldi r21, 2
C:0111E D15B         rcall L344
C:01120 E044         ldi r20, 4
C:01122 E052         ldi r21, 2
C:01124 D167         rcall L349
C:01126 E046         ldi r20, 6
C:01128 E052         ldi r21, 2
C:0112A D14D         rcall L340
C:0112C E048         ldi r20, 8
C:0112E E052         ldi r21, 2
C:01130 D15E         rcall L347
C:01132 EAE8         ldi r30, 168
C:01134 E0F6         ldi r31, 6
C:01136 D340         rcall L389
C:01138 E04A         ldi r20, 10
C:0113A E052         ldi r21, 2
C:0113C D14C         rcall L344
C:0113E E04C         ldi r20, 12
C:01140 E052         ldi r21, 2
C:01142 D158         rcall L349
C:01144 E04E         ldi r20, 14
C:01146 E052         ldi r21, 2
C:01148 D142         rcall L342
C:0114A D18D L297:   rcall L370
C:0114C EBE0         ldi r30, 176
C:0114E E0F6         ldi r31, 6
C:01150 D193         rcall L374
C:01152 E160         ldi r22, 16
C:01154 E072         ldi r23, 2
C:01156 D141         rcall L345
C:01158 F3C0         brcs L297
C:0115A E348         ldi r20, 56
C:0115C E052         ldi r21, 2
C:0115E D147         rcall L347
C:01160 01F5         movw r31:r30, r11:r10
C:01162 D32A         rcall L389
C:01164 E34A         ldi r20, 58
C:01166 E052         ldi r21, 2
C:01168 D142         rcall L347
C:0116A 0128         movw r5:r4, r17:r16
C:0116C D159         rcall L358
C:0116E E444         ldi r20, 68
C:01170 E052         ldi r21, 2
C:01172 D13D         rcall L347
C:01174 EEE0         ldi r30, 224
C:01176 E0F6         ldi r31, 6
C:01178 D31F         rcall L389
C:0117A E446         ldi r20, 70
C:0117C E052         ldi r21, 2
C:0117E D137         rcall L347
C:01180 EEE2         ldi r30, 226
C:01182 E0F6         ldi r31, 6
C:01184 D319         rcall L389
C:01186 E34C         ldi r20, 60
C:01188 E052         ldi r21, 2
C:0118A D131         rcall L347
C:0118C D313         rcall L388
C:0118E E34E         ldi r20, 62
C:01190 E052         ldi r21, 2
C:01192 D12D         rcall L347
C:01194 D0DD         rcall L320
C:01196 D310         rcall L389
C:01198 DDFB         rcall L270
C:0119A 0148         movw r9:r8, r17:r16
C:0119C DE1C         rcall L275
C:0119E 0198         movw r19:r18, r17:r16
C:011A0 D142         rcall L359
C:011A2 2B01         or r16, r17
C:011A4 F011         breq L298
C:011A6 D147         rcall L362
C:011A8 F421         brne L299
C:011AA 8280 L298:   st Z, r8
C:011AC 8291         std Z+1, r9
C:011AE E34C         ldi r20, 60
C:011B0 C009         rjmp L301
C:011B2 D0CE L299:   rcall L320
C:011B4 D13A         rcall L360
C:011B6 2B01         or r16, r17
C:011B8 F011         breq L300
C:011BA D13D         rcall L362
C:011BC F431         brne L302
C:011BE 8280 L300:   st Z, r8
C:011C0 8291         std Z+1, r9
C:011C2 E34E         ldi r20, 62
C:011C4 E052 L301:   ldi r21, 2
C:011C6 0184         movw r17:r16, r9:r8
C:011C8 D0CE         rcall L325
C:011CA D12D L302:   rcall L359
C:011CC 1680         cp r8, r16
C:011CE 0691         cpc r9, r17
C:011D0 D0BF         rcall L320
C:011D2 D12B         rcall L360
C:011D4 F409         brne L303
C:011D6 C063         rjmp L313
C:011D8 1720 L303:   cp r18, r16
C:011DA 0731         cpc r19, r17
C:011DC F009         breq L304
C:011DE C0AC         rjmp L318
C:011E0 E020 L304:   ldi r18, 0
C:011E2 D143 L305:   rcall L371
C:011E4 D0B8 L306:   rcall L321
C:011E6 2D60         mov r22, r0
C:011E8 D113         rcall L354
C:011EA D12C         rcall L364
C:011EC D11E         rcall L360
C:011EE D140         rcall L372
C:011F0 D2E3         rcall L389
C:011F2 D126         rcall L363
C:011F4 8180         ld r24, Z
C:011F6 8191         ldd r25, Z+1
C:011F8 D12F         rcall L367
C:011FA 8380         st Z, r24
C:011FC 8391         std Z+1, r25
C:011FE EF4A         ldi r20, 250
C:01200 E050         ldi r21, 0
C:01202 0D42         add r20, r2
C:01204 1D53         adc r21, r3
C:01206 D0AD         rcall L324
C:01208 E042         ldi r20, 2
C:0120A E051         ldi r21, 1
C:0120C D0B1         rcall L327
C:0120E F350         brcs L306
C:01210 9523         inc r18
C:01212 3022         cpi r18, 2
C:01214 F330         brcs L305
C:01216 E020         ldi r18, 0
C:01218 D122 L307:   rcall L368
C:0121A D09D L308:   rcall L321
C:0121C D0F4         rcall L353
C:0121E D12C         rcall L374
C:01220 8020         ld r2, Z
C:01222 8031         ldd r3, Z+1
C:01224 D114         rcall L366
C:01226 8220         st Z, r2
C:01228 8231         std Z+1, r3
C:0122A E04A         ldi r20, 10
C:0122C E051         ldi r21, 1
C:0122E D0A6         rcall L328
C:01230 F3A0         brcs L308
C:01232 D09B         rcall L326
C:01234 F388         brcs L307
C:01236 D0E4         rcall L352
C:01238 D0F8         rcall L360
C:0123A D0FA         rcall L361
C:0123C D2BD         rcall L389
C:0123E 8242         std Z+2, r4
C:01240 8253         std Z+3, r5
C:01242 E342         ldi r20, 50
C:01244 E051         ldi r21, 1
C:01246 D08F         rcall L325
C:01248 E344         ldi r20, 52
C:0124A E051         ldi r21, 1
C:0124C 0182         movw r17:r16, r5:r4
C:0124E D08B         rcall L325
C:01250 EEE0         ldi r30, 224
C:01252 E0F6         ldi r31, 6
C:01254 D0EA         rcall L360
C:01256 E440         ldi r20, 64
C:01258 D09B         rcall L330
C:0125A EEE2         ldi r30, 226
C:0125C E0F6         ldi r31, 6
C:0125E D0E5         rcall L360
C:01260 E442         ldi r20, 66
C:01262 D096         rcall L330
C:01264 D075         rcall L320
C:01266 D0E1         rcall L360
C:01268 D2A5         rcall L388
C:0126A E34C         ldi r20, 60
C:0126C D091 L309:   rcall L330
C:0126E E200 L310:   ldi r16, 32
C:01270 16E0         cp r14, r16
C:01272 F431         brne L311
C:01274 940E         call L1079
C:01276 1DF0
C:01278 E44A         ldi r20, 74
C:0127A D091         rcall L334
C:0127C E44A         ldi r20, 74
C:0127E D088         rcall L330
C:01280 E002 L311:   ldi r16, 2
C:01282 16F0         cp r15, r16
C:01284 F449         brne L312
C:01286 E6EA         ldi r30, 106
C:01288 E0F6         ldi r31, 6
C:0128A 8D04         ldd r16, Z+28
C:0128C FD05         sbrc r16, 5
C:0128E C004         rjmp L312
C:01290 E448         ldi r20, 72
C:01292 D085         rcall L334
C:01294 E448         ldi r20, 72
C:01296 D07C         rcall L330
C:01298 E1E0 L312:   ldi r30, 16
C:0129A 940C         jmp L1509
C:0129C 289E
C:0129E 1720 L313:   cp r18, r16
C:012A0 0731         cpc r19, r17
C:012A2 F329         breq L310
C:012A4 E020         ldi r18, 0
C:012A6 D0E1 L314:   rcall L371
C:012A8 D056 L315:   rcall L321
C:012AA 2D60         mov r22, r0
C:012AC D0E1         rcall L372
C:012AE D0BD         rcall L360
C:012B0 D0AF         rcall L354
C:012B2 0DE2         add r30, r2
C:012B4 1DF3         adc r31, r3
C:012B6 D0C9         rcall L365
C:012B8 D0CF         rcall L367
C:012BA 8180         ld r24, Z
C:012BC 8191         ldd r25, Z+1
C:012BE D0C0         rcall L363
C:012C0 8380         st Z, r24
C:012C2 8391         std Z+1, r25
C:012C4 E052         ldi r21, 2
C:012C6 2D42         mov r20, r2
C:012C8 0D53         add r21, r3
C:012CA D04B         rcall L324
C:012CC E048         ldi r20, 8
C:012CE E052         ldi r21, 2
C:012D0 D04F         rcall L327
C:012D2 F350         brcs L315
C:012D4 9523         inc r18
C:012D6 3022         cpi r18, 2
C:012D8 F330         brcs L314
C:012DA E020         ldi r18, 0
C:012DC D0C0 L316:   rcall L368
C:012DE D03B L317:   rcall L321
C:012E0 D0B6         rcall L366
C:012E2 8020         ld r2, Z
C:012E4 8031         ldd r3, Z+1
C:012E6 D08F         rcall L353
C:012E8 D0C7         rcall L374
C:012EA 8220         st Z, r2
C:012EC 8231         std Z+1, r3
C:012EE E140         ldi r20, 16
C:012F0 E052         ldi r21, 2
C:012F2 D044         rcall L328
C:012F4 F3A0         brcs L317
C:012F6 D039         rcall L326
C:012F8 F388         brcs L316
C:012FA D09A         rcall L361
C:012FC D096         rcall L360
C:012FE D080         rcall L352
C:01300 D25B         rcall L389
C:01302 D096         rcall L361
C:01304 8122         ldd r18, Z+2
C:01306 8133         ldd r19, Z+3
C:01308 D07B         rcall L352
C:0130A 8322         std Z+2, r18
C:0130C 8333         std Z+3, r19
C:0130E E348         ldi r20, 56
C:01310 D03F         rcall L330
C:01312 E34A         ldi r20, 58
C:01314 E052         ldi r21, 2
C:01316 0189         movw r17:r16, r19:r18
C:01318 D026         rcall L325
C:0131A EDEC         ldi r30, 220
C:0131C E0F6         ldi r31, 6
C:0131E D085         rcall L360
C:01320 E444         ldi r20, 68
C:01322 D036         rcall L330
C:01324 EDEE         ldi r30, 222
C:01326 E0F6         ldi r31, 6
C:01328 D080         rcall L360
C:0132A E446         ldi r20, 70
C:0132C D031         rcall L330
C:0132E D07B         rcall L359
C:01330 D00F         rcall L320
C:01332 D242         rcall L389
C:01334 E34E         ldi r20, 62
C:01336 CF9A         rjmp L309
C:01338 E001 L318:   ldi r16, 1
C:0133A 16F0         cp r15, r16
C:0133C F409         brne L319
C:0133E CDA4         rjmp L290
C:01340 EBEC L319:   ldi r30, 188
C:01342 E0F4         ldi r31, 4
C:01344 8100         ld r16, Z
C:01346 6200         ori r16, 32
C:01348 8300         st Z, r16
C:0134A 940E         call L1084
C:0134C 1E2B
C:0134E CF98         rjmp L311
C:01350 EEE6 L320:   ldi r30, 230
C:01352 E0F6         ldi r31, 6
C:01354 9508         ret



C:01356 E002 L321:   ldi r16, 2
C:01358 9F30         mul r19, r16
C:0135A 9508         ret



C:0135C E002 L322:   ldi r16, 2
C:0135E 9F20 L323:   mul r18, r16
C:01360 9508         ret



C:01362 0D40 L324:   add r20, r0
C:01364 1D51         adc r21, r1
C:01366 940C L325:   jmp Feew2
C:01368 2560
C:0136A 9523 L326:   inc r18
C:0136C 302A         cpi r18, 10
C:0136E 9508         ret



C:01370 0D42 L327:   add r20, r2
C:01372 1D53         adc r21, r3
C:01374 0F46         add r20, r22
C:01376 1D51         adc r21, r1
C:01378 018C         movw r17:r16, r25:r24
C:0137A C005         rjmp L329
C:0137C 0F46 L328:   add r20, r22
C:0137E 1F57         adc r21, r23
C:01380 0D40         add r20, r0
C:01382 1D51         adc r21, r1
C:01384 0181         movw r17:r16, r3:r2
C:01386 940E L329:   call Feew2
C:01388 2560
C:0138A 9533         inc r19
C:0138C 3032         cpi r19, 2
C:0138E 9508         ret



C:01390 E052 L330:   ldi r21, 2
C:01392 CFE9         rjmp L325
C:01394 E051 L331:   ldi r21, 1
C:01396 940C L332:   jmp Feer1
C:01398 2542
C:0139A E051 L333:   ldi r21, 1
C:0139C C028         rjmp L347
C:0139E E052 L334:   ldi r21, 2
C:013A0 D026         rcall L347
C:013A2 5F0F         subi r16, 255
C:013A4 4F1F         sbci r17, 255
C:013A6 9508         ret



C:013A8 D022 L335:   rcall L347
C:013AA 8B02 L336:   std Z+18, r16
C:013AC 8B13         std Z+19, r17
C:013AE 9508         ret



C:013B0 D005 L337:   rcall L338
C:013B2 D01D         rcall L347
C:013B4 01F0         movw r31:r30, r1:r0
C:013B6 50EC         subi r30, 12
C:013B8 4FFA         sbci r31, 250
C:013BA 9508         ret



C:013BC E051 L338:   ldi r21, 1
C:013BE 0D40         add r20, r0
C:013C0 1D51         adc r21, r1
C:013C2 9508         ret



C:013C4 E051 L339:   ldi r21, 1
C:013C6 D013 L340:   rcall L347
C:013C8 8306 L341:   std Z+6, r16
C:013CA 8317         std Z+7, r17
C:013CC 9508         ret



C:013CE DFFB L342:   rcall L340
C:013D0 E020         ldi r18, 0
C:013D2 9508         ret



C:013D4 E051 L343:   ldi r21, 1
C:013D6 D00B L344:   rcall L347
C:013D8 C023         rjmp L358
C:013DA 0D60 L345:   add r22, r0
C:013DC 1D71         adc r23, r1
C:013DE D006         rcall L346
C:013E0 D1EB         rcall L389
C:013E2 5F6E         subi r22, 254
C:013E4 4F7F         sbci r23, 255
C:013E6 D002         rcall L346
C:013E8 D01B         rcall L358
C:013EA CFBF         rjmp L326
C:013EC 01AB L346:   movw r21:r20, r23:r22
C:013EE 940C L347:   jmp Feer2
C:013F0 2545
C:013F2 E051 L348:   ldi r21, 1
C:013F4 DFFC L349:   rcall L347
C:013F6 8304 L350:   std Z+4, r16
C:013F8 8315         std Z+5, r17
C:013FA 9508         ret



C:013FC E050 L351:   ldi r21, 0
C:013FE CFCB         rjmp L332
C:01400 EDE8 L352:   ldi r30, 216
C:01402 E0F6         ldi r31, 6
C:01404 9508         ret



C:01406 EBE0 L353:   ldi r30, 176
C:01408 E0F6         ldi r31, 6
C:0140A 0FE6         add r30, r22
C:0140C 1FF7         adc r31, r23
C:0140E 9508         ret



C:01410 EAE0 L354:   ldi r30, 160
C:01412 E0F6         ldi r31, 6
C:01414 9508         ret



C:01416 E050 L355:   ldi r21, 0
C:01418 CFEA         rjmp L347
C:0141A DFFD L356:   rcall L355
C:0141C CFEC         rjmp L350
C:0141E DFFB L357:   rcall L355
C:01420 8302 L358:   std Z+2, r16
C:01422 8313         std Z+3, r17
C:01424 9508         ret



C:01426 EEE4 L359:   ldi r30, 228
C:01428 E0F6         ldi r31, 6
C:0142A 8100 L360:   ld r16, Z
C:0142C 8111         ldd r17, Z+1
C:0142E 9508         ret



C:01430 EFE0 L361:   ldi r30, 240
C:01432 E0F5         ldi r31, 5
C:01434 9508         ret



C:01436 8140 L362:   ld r20, Z
C:01438 2F51         mov r21, r17
C:0143A 3F4F         cpi r20, 255
C:0143C 4F5F         sbci r21, 255
C:0143E 9508         ret



C:01440 EAE8 L363:   ldi r30, 168
C:01442 E0F6         ldi r31, 6
C:01444 0DE2 L364:   add r30, r2
C:01446 1DF3         adc r31, r3
C:01448 C017         rjmp L374
C:0144A D016 L365:   rcall L374
C:0144C C1B5         rjmp L389
C:0144E ECE8 L366:   ldi r30, 200
C:01450 E0F5         ldi r31, 5
C:01452 0FE6         add r30, r22
C:01454 1FF7         adc r31, r23
C:01456 C010         rjmp L374
C:01458 ECE0 L367:   ldi r30, 192
C:0145A E0F5         ldi r31, 5
C:0145C C00B         rjmp L373
C:0145E D002 L368:   rcall L369
C:01460 01B0         movw r23:r22, r1:r0
C:01462 9508         ret



C:01464 E030 L369:   ldi r19, 0
C:01466 E004 L370:   ldi r16, 4
C:01468 CF7A         rjmp L323
C:0146A DFFC L371:   rcall L369
C:0146C 0110         movw r3:r2, r1:r0
C:0146E 9508         ret



C:01470 EBE8 L372:   ldi r30, 184
C:01472 E0F5         ldi r31, 5
C:01474 0DE2 L373:   add r30, r2
C:01476 1DF3         adc r31, r3
C:01478 0DE0 L374:   add r30, r0
C:0147A 1DF1         adc r31, r1
C:0147C 9508         ret



; Initialize the EEPROM-mirror configuration in RAM (0x4C4..0x538) with
; defaults: cell limits 0x4D1..0x4D6, debounce thresholds 0x516..0x521, SoC
; thresholds 0x522..0x524, charge setpoints 0x509/0x50A, mode 0x4FC = 7,
; state 0x4FE = 5, timeout 0x532, tables 0x53A/0x53F etc. Then reads the BQ77
; cell data into RAM (L289) and runs an initial measurement pass
; (L746/L700/L715/L774, min/max via L1224).
C:0147E E000 L375:   ldi r16, 0
C:01480 9300         sts 0x6EB, r16
C:01482 06EB
C:01484 9300         sts 0x6ED, r16
C:01486 06ED
C:01488 9300         sts 0x6EC, r16
C:0148A 06EC
C:0148C ECE4         ldi r30, 196
C:0148E E0F4         ldi r31, 4
C:01490 E90A         ldi r16, 154
C:01492 E110         ldi r17, 16
C:01494 D191         rcall L389
C:01496 E003         ldi r16, 3
C:01498 8302         std Z+2, r16
C:0149A E004         ldi r16, 4
C:0149C 8303         std Z+3, r16
C:0149E 8314         std Z+4, r17
C:014A0 ECE9         ldi r30, 201
C:014A2 E0F4         ldi r31, 4
C:014A4 EB08         ldi r16, 184
C:014A6 E01B         ldi r17, 11
C:014A8 D187         rcall L389
C:014AA E00A         ldi r16, 10
C:014AC 8302         std Z+2, r16
C:014AE ECEC         ldi r30, 204
C:014B0 E0F4         ldi r31, 4
C:014B2 EF00         ldi r16, 240
C:014B4 E01A         ldi r17, 10
C:014B6 D180         rcall L389
C:014B8 8312         std Z+2, r17
C:014BA E100         ldi r16, 16
C:014BC E01E         ldi r17, 14
C:014BE 8303         std Z+3, r16
C:014C0 8314         std Z+4, r17
C:014C2 EDE1         ldi r30, 209
C:014C4 E0F4         ldi r31, 4
C:014C6 E20D         ldi r16, 45
C:014C8 8300         st Z, r16
C:014CA E000         ldi r16, 0
C:014CC 8301         std Z+1, r16
C:014CE E003         ldi r16, 3
C:014D0 8302         std Z+2, r16
C:014D2 EDE4         ldi r30, 212
C:014D4 E0F4         ldi r31, 4
C:014D6 E30C         ldi r16, 60
C:014D8 8300         st Z, r16
C:014DA EF0B         ldi r16, 251
C:014DC 8301         std Z+1, r16
C:014DE E003         ldi r16, 3
C:014E0 8302         std Z+2, r16
C:014E2 EFE0         ldi r30, 240
C:014E4 E0F4         ldi r31, 4
C:014E6 EA04         ldi r16, 164
C:014E8 E011         ldi r17, 1
C:014EA D166         rcall L389
C:014EC E000         ldi r16, 0
C:014EE 8302         std Z+2, r16
C:014F0 E0E6         ldi r30, 6
C:014F2 E0F5         ldi r31, 5
C:014F4 E506         ldi r16, 86
C:014F6 8300         st Z, r16
C:014F8 E30C         ldi r16, 60
C:014FA 8301         std Z+1, r16
C:014FC E20C         ldi r16, 44
C:014FE 8302         std Z+2, r16
C:01500 E208         ldi r16, 40
C:01502 9300         sts 0x509, r16
C:01504 0509
C:01506 E604         ldi r16, 100
C:01508 9300         sts 0x50A, r16
C:0150A 050A
C:0150C E0EB         ldi r30, 11
C:0150E E0F5         ldi r31, 5
C:01510 ED04         ldi r16, 212
C:01512 E310         ldi r17, 48
C:01514 D158         rcall L392
C:01516 E0EE         ldi r30, 14
C:01518 E0F5         ldi r31, 5
C:0151A E300         ldi r16, 48
C:0151C E715         ldi r17, 117
C:0151E D14F         rcall L390
C:01520 E008         ldi r16, 8
C:01522 E512         ldi r17, 82
C:01524 E1E1         ldi r30, 17
C:01526 E0F5         ldi r31, 5
C:01528 D147         rcall L389
C:0152A E1E3         ldi r30, 19
C:0152C E0F5         ldi r31, 5
C:0152E EC04         ldi r16, 196
C:01530 E019         ldi r17, 9
C:01532 D145         rcall L390
C:01534 9300         sts 0x516, r16
C:01536 0516
C:01538 9300         sts 0x517, r16
C:0153A 0517
C:0153C 9300         sts 0x518, r16
C:0153E 0518
C:01540 E003         ldi r16, 3
C:01542 9300         sts 0x519, r16
C:01544 0519
C:01546 E005         ldi r16, 5
C:01548 9300         sts 0x51A, r16
C:0154A 051A
C:0154C 9300         sts 0x51B, r16
C:0154E 051B
C:01550 9300         sts 0x51C, r16
C:01552 051C
C:01554 9300         sts 0x51D, r16
C:01556 051D
C:01558 9300         sts 0x51E, r16
C:0155A 051E
C:0155C 9300         sts 0x51F, r16
C:0155E 051F
C:01560 9300         sts 0x520, r16
C:01562 0520
C:01564 9300         sts 0x521, r16
C:01566 0521
C:01568 E001         ldi r16, 1
C:0156A 9300         sts 0x522, r16
C:0156C 0522
C:0156E E604         ldi r16, 100
C:01570 9300         sts 0x523, r16
C:01572 0523
C:01574 E500         ldi r16, 80
C:01576 9300         sts 0x524, r16
C:01578 0524
C:0157A EFE9         ldi r30, 249
C:0157C E0F4         ldi r31, 4
C:0157E EB0F         ldi r16, 191
C:01580 8300         st Z, r16
C:01582 E400         ldi r16, 64
C:01584 8301         std Z+1, r16
C:01586 E00F         ldi r16, 15
C:01588 8302         std Z+2, r16
C:0158A E007         ldi r16, 7
C:0158C 9300         sts 0x4FC, r16
C:0158E 04FC
C:01590 E2E7         ldi r30, 39
C:01592 E0F5         ldi r31, 5
C:01594 ED0C         ldi r16, 220
C:01596 E015         ldi r17, 5
C:01598 D10F         rcall L389
C:0159A 8312         std Z+2, r17
C:0159C E10E         ldi r16, 30
C:0159E 8303         std Z+3, r16
C:015A0 EEE9         ldi r30, 233
C:015A2 E0F4         ldi r31, 4
C:015A4 EA00         ldi r16, 160
C:015A6 E01F         ldi r17, 15
C:015A8 D107         rcall L389
C:015AA EC08         ldi r16, 200
C:015AC D101         rcall L387
C:015AE E104         ldi r16, 20
C:015B0 8304         std Z+4, r16
C:015B2 EA00         ldi r16, 160
C:015B4 E01F         ldi r17, 15
C:015B6 8305         std Z+5, r16
C:015B8 8316         std Z+6, r17
C:015BA E2EB         ldi r30, 43
C:015BC E0F5         ldi r31, 5
C:015BE D0FC         rcall L389
C:015C0 E302         ldi r16, 50
C:015C2 D0F6         rcall L387
C:015C4 E2EF         ldi r30, 47
C:015C6 E0F5         ldi r31, 5
C:015C8 E504         ldi r16, 84
C:015CA E01B         ldi r17, 11
C:015CC D0FC         rcall L392
C:015CE 9300         sts 0x532, r16
C:015D0 0532
C:015D2 E3E3         ldi r30, 51
C:015D4 E0F5         ldi r31, 5
C:015D6 EF0E         ldi r16, 254
C:015D8 E110         ldi r17, 16
C:015DA D0EE         rcall L389
C:015DC E104         ldi r16, 20
C:015DE 8302         std Z+2, r16
C:015E0 E505         ldi r16, 85
C:015E2 9300         sts 0x536, r16
C:015E4 0536
C:015E6 E00A         ldi r16, 10
C:015E8 9300         sts 0x537, r16
C:015EA 0537
C:015EC E3E8         ldi r30, 56
C:015EE E0F5         ldi r31, 5
C:015F0 E100         ldi r16, 16
C:015F2 E01E         ldi r17, 14
C:015F4 D0E1         rcall L389
C:015F6 E508         ldi r16, 88
C:015F8 E012         ldi r17, 2
C:015FA DF12         rcall L358
C:015FC EE08         ldi r16, 232
C:015FE E013         ldi r17, 3
C:01600 DEFA         rcall L350
C:01602 E10E         ldi r16, 30
C:01604 8306         std Z+6, r16
C:01606 E3EF         ldi r30, 63
C:01608 E0F5         ldi r31, 5
C:0160A E408         ldi r16, 72
C:0160C E010         ldi r17, 0
C:0160E D0D4         rcall L389
C:01610 E902         ldi r16, 146
C:01612 DF06         rcall L358
C:01614 EE0E         ldi r16, 238
C:01616 DEEF         rcall L350
C:01618 E709         ldi r16, 121
C:0161A E011         ldi r17, 1
C:0161C DED5         rcall L341
C:0161E EE0D         ldi r16, 237
C:01620 E012         ldi r17, 2
C:01622 D0C1         rcall L385
C:01624 E70C         ldi r16, 124
C:01626 E013         ldi r17, 3
C:01628 D0BA         rcall L383
C:0162A E60E         ldi r16, 110
C:0162C E010         ldi r17, 0
C:0162E D0B4         rcall L382
C:01630 E500         ldi r16, 80
C:01632 D0AF         rcall L381
C:01634 E30C         ldi r16, 60
C:01636 D0AA         rcall L380
C:01638 E208         ldi r16, 40
C:0163A DEB7         rcall L336
C:0163C 8B14         std Z+20, r17
C:0163E 8B15         std Z+21, r17
C:01640 EE0C         ldi r16, 236
C:01642 EF1F         ser r17
C:01644 D09C         rcall L377
C:01646 E5E7         ldi r30, 87
C:01648 E0F5         ldi r31, 5
C:0164A E000         ldi r16, 0
C:0164C 8300         st Z, r16
C:0164E E104         ldi r16, 20
C:01650 8301         std Z+1, r16
C:01652 E30C         ldi r16, 60
C:01654 8302         std Z+2, r16
C:01656 E5EA         ldi r30, 90
C:01658 E0F5         ldi r31, 5
C:0165A E508         ldi r16, 88
C:0165C E012         ldi r17, 2
C:0165E D0AC         rcall L389
C:01660 EB08         ldi r16, 184
C:01662 E01B         ldi r17, 11
C:01664 DEDD         rcall L358
C:01666 E700         ldi r16, 112
C:01668 E117         ldi r17, 23
C:0166A DEC5         rcall L350
C:0166C EE00         ldi r16, 224
C:0166E E21E         ldi r17, 46
C:01670 DEAB         rcall L341
C:01672 E6E2         ldi r30, 98
C:01674 E0F5         ldi r31, 5
C:01676 EA00         ldi r16, 160
C:01678 E01E         ldi r17, 14
C:0167A D09E         rcall L389
C:0167C EE02         ldi r16, 226
C:0167E E01D         ldi r17, 13
C:01680 DECF         rcall L358
C:01682 E702         ldi r16, 114
C:01684 DEB8         rcall L350
C:01686 ED0F         ldi r16, 223
C:01688 E01C         ldi r17, 12
C:0168A DE9E         rcall L341
C:0168C ED03         ldi r16, 211
C:0168E D08A         rcall L384
C:01690 E608         ldi r16, 104
C:01692 D085         rcall L383
C:01694 E007         ldi r16, 7
C:01696 D080         rcall L382
C:01698 E70B         ldi r16, 123
C:0169A E01D         ldi r17, 13
C:0169C D07A         rcall L381
C:0169E ED03         ldi r16, 211
C:016A0 D074         rcall L379
C:016A2 E50E         ldi r16, 94
C:016A4 DE82         rcall L336
C:016A6 EE0F         ldi r16, 239
C:016A8 E01D         ldi r17, 13
C:016AA D06C         rcall L378
C:016AC E105         ldi r16, 21
C:016AE D067         rcall L377
C:016B0 E7EA         ldi r30, 122
C:016B2 E0F5         ldi r31, 5
C:016B4 EF02         ldi r16, 242
C:016B6 D080         rcall L389
C:016B8 E300         ldi r16, 48
C:016BA DEB2         rcall L358
C:016BC EC08         ldi r16, 200
C:016BE D076         rcall L386
C:016C0 E601         ldi r16, 97
C:016C2 DE82         rcall L341
C:016C4 E201         ldi r16, 33
C:016C6 D06E         rcall L384
C:016C8 EA0E         ldi r16, 174
C:016CA E01D         ldi r17, 13
C:016CC D068         rcall L383
C:016CE E40C         ldi r16, 76
C:016D0 D063         rcall L382
C:016D2 ED04         ldi r16, 212
C:016D4 E01C         ldi r17, 12
C:016D6 D05D         rcall L381
C:016D8 E109         ldi r16, 25
C:016DA D057         rcall L379
C:016DC EA0A         ldi r16, 170
C:016DE E01D         ldi r17, 13
C:016E0 DE64         rcall L336
C:016E2 E405         ldi r16, 69
C:016E4 D04F         rcall L378
C:016E6 E80F         ldi r16, 143
C:016E8 E01C         ldi r17, 12
C:016EA D049         rcall L377
C:016EC E9E2         ldi r30, 146
C:016EE E0F5         ldi r31, 5
C:016F0 EE02         ldi r16, 226
C:016F2 D062         rcall L389
C:016F4 E409         ldi r16, 73
C:016F6 DE94         rcall L358
C:016F8 EF0C         ldi r16, 252
C:016FA E01B         ldi r17, 11
C:016FC DE7C         rcall L350
C:016FE EC07         ldi r16, 199
C:01700 DE63         rcall L341
C:01702 EB0C         ldi r16, 188
C:01704 E01C         ldi r17, 12
C:01706 D04F         rcall L385
C:01708 E908         ldi r16, 152
C:0170A D049         rcall L383
C:0170C E506         ldi r16, 86
C:0170E D044         rcall L382
C:01710 E009         ldi r16, 9
C:01712 D03F         rcall L381
C:01714 EA04         ldi r16, 164
C:01716 D03A         rcall L380
C:01718 E607         ldi r16, 103
C:0171A DE47         rcall L336
C:0171C E409         ldi r16, 73
C:0171E D032         rcall L378
C:01720 ED0E         ldi r16, 222
C:01722 E01B         ldi r17, 11
C:01724 D02C         rcall L377
C:01726 E901         ldi r16, 145
C:01728 E013         ldi r17, 3
C:0172A EAEA         ldi r30, 170
C:0172C E0F5         ldi r31, 5
C:0172E D044         rcall L389
C:01730 EAEC         ldi r30, 172
C:01732 E0F5         ldi r31, 5
C:01734 ED06         ldi r16, 214
C:01736 E01E         ldi r17, 14
C:01738 D03F         rcall L389
C:0173A E203         ldi r16, 35
C:0173C DE71         rcall L358
C:0173E E90C         ldi r16, 156
C:01740 D035         rcall L386
C:01742 EA08         ldi r16, 168
C:01744 E611         ldi r17, 97
C:01746 EFE3         ldi r30, 243
C:01748 E0F4         ldi r31, 4
C:0174A D036         rcall L389
C:0174C E005         ldi r16, 5
C:0174E 9300         sts 0x4FD, r16
C:01750 04FD
C:01752 DB89         rcall L289
C:01754 9100         lds r16, 0x686
C:01756 0686
C:01758 9300         sts 0x4BC, r16
C:0175A 04BC
C:0175C 9100         lds r16, 0x68A
C:0175E 068A
C:01760 2300         tst r16
C:01762 F019         breq L376
C:01764 E001         ldi r16, 1
C:01766 9300         sts 0x382, r16
C:01768 0382
C:0176A 940E L376:   call L746
C:0176C 15D3
C:0176E 940E         call L700
C:01770 1469
C:01772 940E         call L715
C:01774 14D5
C:01776 940E         call L774
C:01778 164C
C:0177A 940C         jmp L1224
C:0177C 2219
C:0177E 8B06 L377:   std Z+22, r16
C:01780 8B17         std Z+23, r17
C:01782 9508         ret



C:01784 8B04 L378:   std Z+20, r16
C:01786 8B15         std Z+21, r17
C:01788 9508         ret



C:0178A E01E L379:   ldi r17, 14
C:0178C 8B00 L380:   std Z+16, r16
C:0178E 8B11         std Z+17, r17
C:01790 9508         ret



C:01792 8706 L381:   std Z+14, r16
C:01794 8717         std Z+15, r17
C:01796 9508         ret



C:01798 8704 L382:   std Z+12, r16
C:0179A 8715         std Z+13, r17
C:0179C 9508         ret



C:0179E 8702 L383:   std Z+10, r16
C:017A0 8713         std Z+11, r17
C:017A2 9508         ret



C:017A4 E01E L384:   ldi r17, 14
C:017A6 8700 L385:   std Z+8, r16
C:017A8 8711         std Z+9, r17
C:017AA 9508         ret



C:017AC E01C L386:   ldi r17, 12
C:017AE CE23         rjmp L350
C:017B0 E010 L387:   ldi r17, 0
C:017B2 CE36         rjmp L358
C:017B4 EEE4 L388:   ldi r30, 228
C:017B6 E0F6         ldi r31, 6
C:017B8 8300 L389:   st Z, r16
C:017BA 8311         std Z+1, r17
C:017BC 9508         ret



C:017BE DFFC L390:   rcall L389
C:017C0 E005         ldi r16, 5
C:017C2 8302 L391:   std Z+2, r16
C:017C4 9508         ret



C:017C6 DFF8 L392:   rcall L389
C:017C8 E10E         ldi r16, 30
C:017CA CFFB         rjmp L391
; Configuration post-processing: reads the EEPROM mirror and derives per-cell
; operating values using word shifts (Fshln) and 32x32 multiplies (Fu32m) in
; the loops L394..L398. [Unverified: exact semantics]
C:017CC 940E L393:   call Fprlg
C:017CE 2899
C:017D0 ECE4         ldi r30, 196
C:017D2 E0F4         ldi r31, 4
C:017D4 8120         ld r18, Z
C:017D6 8131         ldd r19, Z+1
C:017D8 D108         rcall L412
C:017DA ECE9         ldi r30, 201
C:017DC E0F4         ldi r31, 4
C:017DE D100         rcall L409
C:017E0 ECEC         ldi r30, 204
C:017E2 E0F4         ldi r31, 4
C:017E4 DB1D         rcall L281
C:017E6 D101         rcall L412
C:017E8 EDE1         ldi r30, 209
C:017EA E0F4         ldi r31, 4
C:017EC D0E2         rcall L404
C:017EE D0F9         rcall L410
C:017F0 EDE4         ldi r30, 212
C:017F2 E0F4         ldi r31, 4
C:017F4 D0DE         rcall L404
C:017F6 D0F5         rcall L410
C:017F8 EFE0         ldi r30, 240
C:017FA E0F4         ldi r31, 4
C:017FC D0F1         rcall L409
C:017FE E0E6         ldi r30, 6
C:01800 E0F5         ldi r31, 5
C:01802 D0D1         rcall L403
C:01804 9100         lds r16, 0x509
C:01806 0509
C:01808 DB13         rcall L283
C:0180A 9100         lds r16, 0x50A
C:0180C 050A
C:0180E DB10         rcall L283
C:01810 E0EB         ldi r30, 11
C:01812 E0F5         ldi r31, 5
C:01814 D0E5         rcall L409
C:01816 E0EE         ldi r30, 14
C:01818 E0F5         ldi r31, 5
C:0181A D0E2         rcall L409
C:0181C E1E1         ldi r30, 17
C:0181E E0F5         ldi r31, 5
C:01820 DAFF         rcall L281
C:01822 E1E3         ldi r30, 19
C:01824 E0F5         ldi r31, 5
C:01826 D0DC         rcall L409
C:01828 9100         lds r16, 0x516
C:0182A 0516
C:0182C DB01         rcall L283
C:0182E 9100         lds r16, 0x517
C:01830 0517
C:01832 DAFE         rcall L283
C:01834 9100         lds r16, 0x518
C:01836 0518
C:01838 DAFB         rcall L283
C:0183A 9100         lds r16, 0x519
C:0183C 0519
C:0183E DAF8         rcall L283
C:01840 9100         lds r16, 0x51A
C:01842 051A
C:01844 DAF5         rcall L283
C:01846 9100         lds r16, 0x51B
C:01848 051B
C:0184A DAF2         rcall L283
C:0184C 9100         lds r16, 0x51C
C:0184E 051C
C:01850 DAEF         rcall L283
C:01852 9100         lds r16, 0x51D
C:01854 051D
C:01856 DAEC         rcall L283
C:01858 9100         lds r16, 0x51E
C:0185A 051E
C:0185C DAE9         rcall L283
C:0185E 9100         lds r16, 0x51F
C:01860 051F
C:01862 DAE6         rcall L283
C:01864 9100         lds r16, 0x520
C:01866 0520
C:01868 DAE3         rcall L283
C:0186A 9100         lds r16, 0x521
C:0186C 0521
C:0186E DAE0         rcall L283
C:01870 9100         lds r16, 0x522
C:01872 0522
C:01874 DADD         rcall L283
C:01876 9100         lds r16, 0x523
C:01878 0523
C:0187A DADA         rcall L283
C:0187C 9100         lds r16, 0x524
C:0187E 0524
C:01880 DAD7         rcall L283
C:01882 EFE9         ldi r30, 249
C:01884 E0F4         ldi r31, 4
C:01886 D08F         rcall L403
C:01888 9100         lds r16, 0x4FC
C:0188A 04FC
C:0188C DAD1         rcall L283
C:0188E E2E7         ldi r30, 39
C:01890 E0F5         ldi r31, 5
C:01892 D0A6         rcall L409
C:01894 8103         ldd r16, Z+3
C:01896 DACC         rcall L283
C:01898 EEE9         ldi r30, 233
C:0189A E0F4         ldi r31, 4
C:0189C DAC3         rcall L282
C:0189E 8104         ldd r16, Z+4
C:018A0 D0A2         rcall L411
C:018A2 8105         ldd r16, Z+5
C:018A4 8116         ldd r17, Z+6
C:018A6 DAC4         rcall L283
C:018A8 E2EB         ldi r30, 43
C:018AA E0F5         ldi r31, 5
C:018AC DABB         rcall L282
C:018AE E2EF         ldi r30, 47
C:018B0 E0F5         ldi r31, 5
C:018B2 D096         rcall L409
C:018B4 9100         lds r16, 0x532
C:018B6 0532
C:018B8 DABB         rcall L283
C:018BA E3E3         ldi r30, 51
C:018BC E0F5         ldi r31, 5
C:018BE D090         rcall L409
C:018C0 9100         lds r16, 0x536
C:018C2 0536
C:018C4 D069         rcall L401
C:018C6 9100         lds r16, 0x537
C:018C8 0537
C:018CA D08D         rcall L411
C:018CC E3E8         ldi r30, 56
C:018CE E0F5         ldi r31, 5
C:018D0 D078         rcall L406
C:018D2 8106         ldd r16, Z+6
C:018D4 D088         rcall L411
C:018D6 D058         rcall L399
C:018D8 D05A L394:   rcall L400
C:018DA 5CE1         subi r30, 193
C:018DC 4FFA         sbci r31, 250
C:018DE D05E         rcall L402
C:018E0 01F8         movw r31:r30, r17:r16
C:018E2 5CE1         subi r30, 193
C:018E4 4FFA         sbci r31, 250
C:018E6 8504         ldd r16, Z+12
C:018E8 8515         ldd r17, Z+13
C:018EA DAA2         rcall L283
C:018EC 9601         adiw r25:r24, 1
C:018EE 3086         cpi r24, 6
C:018F0 E000         ldi r16, 0
C:018F2 0790         cpc r25, r16
C:018F4 F388         brcs L394
C:018F6 D048         rcall L399
C:018F8 01FC L395:   movw r31:r30, r25:r24
C:018FA 5AE9         subi r30, 169
C:018FC 4FFA         sbci r31, 250
C:018FE 8100         ld r16, Z
C:01900 D04B         rcall L401
C:01902 9601         adiw r25:r24, 1
C:01904 3083         cpi r24, 3
C:01906 E000         ldi r16, 0
C:01908 0790         cpc r25, r16
C:0190A F3B0         brcs L395
C:0190C D03D         rcall L399
C:0190E D03F L396:   rcall L400
C:01910 5AE6         subi r30, 166
C:01912 4FFA         sbci r31, 250
C:01914 DA85         rcall L281
C:01916 9601         adiw r25:r24, 1
C:01918 3084         cpi r24, 4
C:0191A E000         ldi r16, 0
C:0191C 0790         cpc r25, r16
C:0191E F3B8         brcs L396
C:01920 E060         ldi r22, 0
C:01922 E070         ldi r23, 0
C:01924 D031 L397:   rcall L399
C:01926 E043         ldi r20, 3
C:01928 018B         movw r17:r16, r23:r22
C:0192A 940E         call Fshln
C:0192C 2574
C:0192E 01AC L398:   movw r21:r20, r25:r24
C:01930 0F44         lsl r20
C:01932 1F55         rol r21
C:01934 E6E2         ldi r30, 98
C:01936 E0F5         ldi r31, 5
C:01938 D048         rcall L407
C:0193A E7EA         ldi r30, 122
C:0193C E0F5         ldi r31, 5
C:0193E D045         rcall L407
C:01940 E9E2         ldi r30, 146
C:01942 E0F5         ldi r31, 5
C:01944 D048         rcall L408
C:01946 D02A         rcall L402
C:01948 9601         adiw r25:r24, 1
C:0194A 3084         cpi r24, 4
C:0194C E040         ldi r20, 0
C:0194E 0794         cpc r25, r20
C:01950 F370         brcs L398
C:01952 5F6F         subi r22, 255
C:01954 4F7F         sbci r23, 255
C:01956 3063         cpi r22, 3
C:01958 0774         cpc r23, r20
C:0195A F320         brcs L397
C:0195C EAEC         ldi r30, 172
C:0195E E0F5         ldi r31, 5
C:01960 EAAA         ldi r26, 170
C:01962 E0B5         ldi r27, 5
C:01964 910D         ld r16, X+
C:01966 911C         ld r17, X
C:01968 DA63         rcall L283
C:0196A D02B         rcall L406
C:0196C EFE3         ldi r30, 243
C:0196E E0F4         ldi r31, 4
C:01970 DA57         rcall L281
C:01972 9100         lds r16, 0x4FD
C:01974 04FD
C:01976 0F20         add r18, r16
C:01978 1F34         adc r19, r20
C:0197A EAE0         ldi r30, 160
C:0197C E0F3         ldi r31, 3
C:0197E 8320         st Z, r18
C:01980 8331         std Z+1, r19
C:01982 E0E4         ldi r30, 4
C:01984 940C         jmp L1516
C:01986 28AA
C:01988 E080 L399:   ldi r24, 0
C:0198A E090         ldi r25, 0
C:0198C 9508         ret



C:0198E 018C L400:   movw r17:r16, r25:r24
C:01990 0F00         lsl r16
C:01992 1F11         rol r17
C:01994 01F8         movw r31:r30, r17:r16
C:01996 9508         ret



C:01998 D010 L401:   rcall L405
C:0199A CA4A         rjmp L283
C:0199C 8140 L402:   ld r20, Z
C:0199E 8151         ldd r21, Z+1
C:019A0 0F24         add r18, r20
C:019A2 1F35         adc r19, r21
C:019A4 9508         ret



C:019A6 8100 L403:   ld r16, Z
C:019A8 DA43         rcall L283
C:019AA 8101         ldd r16, Z+1
C:019AC DA41         rcall L283
C:019AE 8102         ldd r16, Z+2
C:019B0 CA3F         rjmp L283
C:019B2 8100 L404:   ld r16, Z
C:019B4 D002         rcall L405
C:019B6 DA3C         rcall L283
C:019B8 8101         ldd r16, Z+1
C:019BA 2F10 L405:   mov r17, r16
C:019BC 0F11         lsl r17
C:019BE 0B11         sbc r17, r17
C:019C0 9508         ret



C:019C2 DA30 L406:   rcall L282
C:019C4 8104         ldd r16, Z+4
C:019C6 8115         ldd r17, Z+5
C:019C8 CA33         rjmp L283
C:019CA D005 L407:   rcall L408
C:019CC 8000         ld r0, Z
C:019CE 8011         ldd r1, Z+1
C:019D0 0D20         add r18, r0
C:019D2 1D31         adc r19, r1
C:019D4 9508         ret



C:019D6 0FE0 L408:   add r30, r16
C:019D8 1FF1         adc r31, r17
C:019DA 0FE4         add r30, r20
C:019DC 1FF5         adc r31, r21
C:019DE 9508         ret



C:019E0 DD24 L409:   rcall L360
C:019E2 DA26 L410:   rcall L283
C:019E4 8102         ldd r16, Z+2
C:019E6 E010 L411:   ldi r17, 0
C:019E8 CA23         rjmp L283
C:019EA 8102 L412:   ldd r16, Z+2
C:019EC DFFC         rcall L411
C:019EE 8103         ldd r16, Z+3
C:019F0 8114         ldd r17, Z+4
C:019F2 CA1E         rjmp L283



; INT0 Interrupt (BQ77 XALERT)
C:019F4 930A Ixalt:  st -Y, r16
C:019F6 98E8         cbi 0x1D, 0 ; EIMSK:INT0 Disable interrupt
C:019F8 D004         rcall L415
C:019FA 9AE0         sbi 0x1C, 0 ; EIFR:INTF0 Clear interrupt flag by writing 1
C:019FC 9AE8         sbi 0x1D, 0 ; EIMSK:INT0 Enable interrupt
C:019FE 9109 L414:   ld r16, Y+
C:01A00 9518         reti


; Set XALERT flag
C:01A02 E002 L415:   ldi r16, 2
; Set any flag loaded to r16 before call
C:01A04 9300 L416:   sts 0x69, r16
C:01A06 0069
C:01A08 9508         ret



; INT1 external interrupt (Power level eco)
C:01A0A 930A Ieco:   st -Y, r16
C:01A0C 98E9         cbi 0x1D, 1 ; EIMSK:INT1 Disable interrupt
C:01A0E E008         ldi r16, 8
C:01A10 DFF9         rcall L416 ; set flag
C:01A12 9AE1         sbi 0x1C, 1 ; EIFR:INTF1 Clear interrupt flag (by writing 1)
C:01A14 E000         ldi r16, 0
C:01A16 9300         sts 0x4B0, r16
C:01A18 04B0
C:01A1A CFF1         rjmp L414 ; restore r16 and reti

; Initialize I/O Ports
C:01A1C EF0E Fioini: ldi r16, 254 ; 0b(1111 1110)
C:01A1E B904         out 0x04, r16 ; DDRB
C:01A20 E006         ldi r16, 6 ; 0b(0000 0110)
C:01A22 B907         out 0x07, r16 ; DDRC
C:01A24 EC02         ldi r16, 194 ; 0b(1100 0010)
C:01A26 B90A         out 0x0A, r16 ; DDRD
C:01A28 E001         ldi r16, 1
C:01A2A B905         out 0x05, r16 ; enable pullup on pressure switch
C:01A2C E402         ldi r16, 66 ; 0b(0100 0010)
C:01A2E B908         out 0x08, r16 ; set PORTC: Everything inactive. Pullup on reset and battery temp deactivated (PORTC1 High).
C:01A30 E80D         ldi r16, 141 ; 0b(1000 1101)
C:01A32 B90B         out 0x0B, r16 ; Pullup on RX, BQ77 XALERT, Power Eco (but not High and Turbo!). Write D7 HIGH (which is not connected to anything)
C:01A34 DFE6         rcall L415 ; Set xalert flag in SRAM:0x69
C:01A36 9AE8         sbi 0x1D, 0 ; EIMSK:INT0
C:01A38 9508         ret



; Power button polling, run every 10 ms from F10ms.
; Input: port samples of PD3/PD4/PD5; debounce counters at Z+14..Z+17 compared
; against the thresholds 0x516..0x521.
; Output: updates the power level 0x383 and the latch bits 0/1 of 0x4BF;
; toggles the 12V LDO on PD6.
C:01A3A 01AD L419:   movw r21:r20, r27:r26
C:01A3C 9724         sbiw r29:r28, 4
C:01A3E E6E8         ldi r30, 104
C:01A40 E0F0         ldi r31, 0
C:01A42 9105         lpm r16, Z+
C:01A44 9115         lpm r17, Z+
C:01A46 9125         lpm r18, Z+
C:01A48 9134         lpm r19, Z
C:01A4A 8308         st Y, r16
C:01A4C 8319         std Y+1, r17
C:01A4E 832A         std Y+2, r18
C:01A50 833B         std Y+3, r19
C:01A52 9100         lds r16, 0x4BF
C:01A54 04BF
C:01A56 7F0C         andi r16, 252
C:01A58 9110         lds r17, 0x383
C:01A5A 0383
C:01A5C 3011         cpi r17, 1
C:01A5E F411         brne L420
C:01A60 6001         ori r16, 1
C:01A62 C005         rjmp L421
C:01A64 9110 L420:   lds r17, 0x383
C:01A66 0383
C:01A68 3012         cpi r17, 2
C:01A6A F421         brne L422
C:01A6C 6002         ori r16, 2
C:01A6E 9300 L421:   sts 0x4BF, r16
C:01A70 04BF
C:01A72 C0B5         rjmp L457
C:01A74 9100 L422:   lds r16, 0x383
C:01A76 0383
C:01A78 3003         cpi r16, 3
C:01A7A F421         brne L423
C:01A7C D4AC         rcall L624
C:01A7E 6003         ori r16, 3
C:01A80 8300         st Z, r16
C:01A82 C0AD         rjmp L457
C:01A84 B10B L423:   in r16, 0x0B ; PORTD read
C:01A86 6308         ori r16, 56 ; 0b(0011 1000) Mask for Power level pins.
C:01A88 B90B         out 0x0B, r16 ; Enable pullup on Power level inputs
C:01A8A 985F         cbi 0x0B, 7 ; PORTD7 unused
C:01A8C EA06         ldi r16, 166
C:01A8E 950A L424:   dec r16
C:01A90 F7F1         brne L424
C:01A92 C000         rjmp L425
C:01A94 D48C L425:   rcall L619
C:01A96 E020         ldi r18, 0
C:01A98 E030         ldi r19, 0
C:01A9A 01FE L426:   movw r31:r30, r29:r28
C:01A9C 0FE2         add r30, r18
C:01A9E 1FF3         adc r31, r19
C:01AA0 994D         sbic 0x09, 5
C:01AA2 C003         rjmp L427
C:01AA4 8110         ld r17, Z
C:01AA6 6014         ori r17, 4
C:01AA8 8310         st Z, r17
C:01AAA 994C L427:   sbic 0x09, 4
C:01AAC C003         rjmp L428
C:01AAE 8110         ld r17, Z
C:01AB0 6012         ori r17, 2
C:01AB2 8310         st Z, r17
C:01AB4 994B L428:   sbic 0x09, 3
C:01AB6 C003         rjmp L429
C:01AB8 8110         ld r17, Z
C:01ABA 6011         ori r17, 1
C:01ABC 8310         st Z, r17
C:01ABE E013 L429:   ldi r17, 3
C:01AC0 951A L430:   dec r17
C:01AC2 F7F1         brne L430
C:01AC4 0000         nop
C:01AC6 9523         inc r18
C:01AC8 3023         cpi r18, 3
C:01ACA F338         brcs L426
C:01ACC 8118         ld r17, Y
C:01ACE 8129         ldd r18, Y+1
C:01AD0 2B12         or r17, r18
C:01AD2 812A         ldd r18, Y+2
C:01AD4 2B12         or r17, r18
C:01AD6 831B         std Y+3, r17
C:01AD8 D105         rcall L478 ; set Z = 0x386
C:01ADA FF12         sbrs r17, 2
C:01ADC C01E         rjmp L436
C:01ADE 3003         cpi r16, 3
C:01AE0 F0C1         breq L435
C:01AE2 8911         ldd r17, Z+17
C:01AE4 9513         inc r17
C:01AE6 8B11         std Z+17, r17
C:01AE8 2300         tst r16
C:01AEA F419         brne L431
C:01AEC 9100         lds r16, 0x518
C:01AEE 0518
C:01AF0 C004         rjmp L432
C:01AF2 3001 L431:   cpi r16, 1
C:01AF4 F429         brne L433
C:01AF6 9100         lds r16, 0x51B
C:01AF8 051B
C:01AFA 1710 L432:   cp r17, r16
C:01AFC F050         brcs L435
C:01AFE C006         rjmp L434
C:01B00 3002 L433:   cpi r16, 2
C:01B02 F439         brne L435
C:01B04 9100         lds r16, 0x51E
C:01B06 051E
C:01B08 1710         cp r17, r16
C:01B0A F018         brcs L435
C:01B0C D0E4 L434:   rcall L476
C:01B0E 6003         ori r16, 3
C:01B10 930C         st X, r16
C:01B12 8736 L435:   std Z+14, r19
C:01B14 8737         std Z+15, r19
C:01B16 8B30         std Z+16, r19
C:01B18 C05E         rjmp L456
C:01B1A 9110 L436:   lds r17, 0x4BF
C:01B1C 04BF
C:01B1E 7F1C         andi r17, 252
C:01B20 812B         ldd r18, Y+3
C:01B22 FF21         sbrs r18, 1
C:01B24 C01D         rjmp L442
C:01B26 3002         cpi r16, 2
C:01B28 F0C1         breq L441
C:01B2A 8920         ldd r18, Z+16
C:01B2C 9523         inc r18
C:01B2E 8B20         std Z+16, r18
C:01B30 2300         tst r16
C:01B32 F419         brne L437
C:01B34 9100         lds r16, 0x517
C:01B36 0517
C:01B38 C004         rjmp L438
C:01B3A 3001 L437:   cpi r16, 1
C:01B3C F429         brne L439
C:01B3E 9100         lds r16, 0x51A
C:01B40 051A
C:01B42 1720 L438:   cp r18, r16
C:01B44 F050         brcs L441
C:01B46 C006         rjmp L440
C:01B48 3003 L439:   cpi r16, 3
C:01B4A F439         brne L441
C:01B4C 9100         lds r16, 0x521
C:01B4E 0521
C:01B50 1720         cp r18, r16
C:01B52 F018         brcs L441
C:01B54 6012 L440:   ori r17, 2
C:01B56 9310         sts 0x4BF, r17
C:01B58 04BF
C:01B5A 8736 L441:   std Z+14, r19
C:01B5C 8737         std Z+15, r19
C:01B5E C03A         rjmp L455
C:01B60 FF20 L442:   sbrs r18, 0
C:01B62 C01C         rjmp L448
C:01B64 3001         cpi r16, 1
C:01B66 F0C1         breq L447
C:01B68 8527         ldd r18, Z+15
C:01B6A 9523         inc r18
C:01B6C 8727         std Z+15, r18
C:01B6E 2300         tst r16
C:01B70 F419         brne L443
C:01B72 9100         lds r16, 0x516
C:01B74 0516
C:01B76 C004         rjmp L444
C:01B78 3002 L443:   cpi r16, 2
C:01B7A F429         brne L445
C:01B7C 9100         lds r16, 0x51D
C:01B7E 051D
C:01B80 1720 L444:   cp r18, r16
C:01B82 F050         brcs L447
C:01B84 C006         rjmp L446
C:01B86 3003 L445:   cpi r16, 3
C:01B88 F439         brne L447
C:01B8A 9100         lds r16, 0x520
C:01B8C 0520
C:01B8E 1720         cp r18, r16
C:01B90 F018         brcs L447
C:01B92 6011 L446:   ori r17, 1
C:01B94 9310         sts 0x4BF, r17
C:01B96 04BF
C:01B98 8736 L447:   std Z+14, r19
C:01B9A C01B         rjmp L454
C:01B9C 2300 L448:   tst r16
C:01B9E F0C1         breq L453
C:01BA0 8516         ldd r17, Z+14
C:01BA2 9513         inc r17
C:01BA4 8716         std Z+14, r17
C:01BA6 3001         cpi r16, 1
C:01BA8 F419         brne L449
C:01BAA 9100         lds r16, 0x519
C:01BAC 0519
C:01BAE C004         rjmp L450
C:01BB0 3002 L449:   cpi r16, 2
C:01BB2 F429         brne L451
C:01BB4 9100         lds r16, 0x51C
C:01BB6 051C
C:01BB8 1710 L450:   cp r17, r16
C:01BBA F050         brcs L453
C:01BBC C006         rjmp L452
C:01BBE 3003 L451:   cpi r16, 3
C:01BC0 F439         brne L453
C:01BC2 9100         lds r16, 0x51F
C:01BC4 051F
C:01BC6 1710         cp r17, r16
C:01BC8 F018         brcs L453
C:01BCA D085 L452:   rcall L476
C:01BCC 7F0C         andi r16, 252
C:01BCE 930C         st X, r16
C:01BD0 8737 L453:   std Z+15, r19
C:01BD2 8B30 L454:   std Z+16, r19
C:01BD4 8B31 L455:   std Z+17, r19
; Turn off pullups for Power level input pins
C:01BD6 B10B L456:   in r16, 0x0B ; Read PORTD
C:01BD8 7C07         andi r16, 199 ; 0b(1100 0111)
C:01BDA B90B         out 0x0B, r16 ; PORTD
C:01BDC 9A5F         sbi 0x0B, 7 ; PORTD7 unused
C:01BDE D082 L457:   rcall L478
C:01BE0 D3E6         rcall L619
C:01BE2 F039         breq L458
C:01BE4 9A5E         sbi 0x0B, 6 ; Enable 12V LDO
C:01BE6 8503         ldd r16, Z+11
C:01BE8 3001         cpi r16, 1
C:01BEA F431         brne L459
C:01BEC E001         ldi r16, 1
C:01BEE 8704         std Z+12, r16
C:01BF0 C003         rjmp L459
C:01BF2 E000 L458:   ldi r16, 0
C:01BF4 8704         std Z+12, r16
C:01BF6 985E         cbi 0x0B, 6 ; Disable 12V LDO
C:01BF8 9624 L459:   adiw r29:r28, 4
C:01BFA C23E         rjmp L550 ; L550 does ret



; Bag-full / pressure switch handling (PB0), every 10 ms from F10ms.
; Output: sets latch bit 3 of 0x4BF when the switch reports "full"; blinks the
; blue (PB6) / red (PB7) suction LEDs using the counter at Z+18.
C:01BFC 01AD L460:   movw r21:r20, r27:r26 ; copy X pointer to r21:r20
C:01BFE D072         rcall L478
C:01C00 9100         lds r16, 0x384
C:01C02 0384
C:01C04 3001         cpi r16, 1
C:01C06 F419         brne L461
C:01C08 E001         ldi r16, 1
C:01C0A 8701         std Z+9, r16
C:01C0C C00A         rjmp L464
C:01C0E 9B18 L461:   sbis 0x03, 0; Read Pressure switch. Bit is set, if switch is not active, i.e. switch is active low. Active switch = bad = bit not set = no skip
C:01C10 C004         rjmp L462
C:01C12 E000         ldi r16, 0 ; Pressure ok
C:01C14 D05F         rcall L475
C:01C16 7F07         andi r16, 247 ; 0b(1111 0111)
C:01C18 C003         rjmp L463
C:01C1A E001 L462:   ldi r16, 1 ; pressure bad
C:01C1C D05B         rcall L475
C:01C1E 6008         ori r16, 8 ; 0b(0000 1000)
C:01C20 930C L463:   st X, r16 ; save bad pressure latch to 0x4BF
C:01C22 9120 L464:   lds r18, 0x4BF ; load bad pressure latch
C:01C24 04BF
C:01C26 7023         andi r18, 3
C:01C28 8500         ldd r16, Z+8
C:01C2A 2300         tst r16 ; if Z+8 != 0
C:01C2C F0D1         breq L467
C:01C2E 2322         tst r18 ; if 0x4BF == 0
C:01C30 F529         brne L469
C:01C32 E000         ldi r16, 0
C:01C34 8700         std Z+8, r16 ; resetting
C:01C36 8300         st Z, r16 ; resetting
C:01C38 8301         std Z+1, r16 ; resetting
C:01C3A 8306         std Z+6, r16 ; resetting
C:01C3C 8307         std Z+7, r16 ; resetting
C:01C3E E000 L465:   ldi r16, 0
C:01C40 8B02         std Z+18, r16 ; resetting
C:01C42 982E         cbi 0x05, 6 ; sensor-control LED: blue off
C:01C44 982F         cbi 0x05, 7 ; sensor-control LED: red off
C:01C46 8500         ldd r16, Z+8
C:01C48 2300         tst r16
C:01C4A F1B1         breq L472
C:01C4C D044 L466:   rcall L476
C:01C4E 6004         ori r16, 4
C:01C50 930C         st X, r16
C:01C52 8106         ldd r16, Z+6
C:01C54 8117         ldd r17, Z+7
C:01C56 3D0C         cpi r16, 220 ; 0b(1101 1100)
C:01C58 E025         ldi r18, 5
C:01C5A 0712         cpc r17, r18
C:01C5C F1A8         brcs L474
C:01C5E E001         ldi r16, 1
C:01C60 C031         rjmp L473
C:01C62 8501 L467:   ldd r16, Z+9 ; ...else (Z+8 == 0)
C:01C64 FF00         sbrs r16, 0
C:01C66 C008         rjmp L468
C:01C68 D1E2         rcall L544
C:01C6A D03F         rcall L479
C:01C6C 320C         cpi r16, 44
C:01C6E E031         ldi r19, 1
C:01C70 4011         sbci r17, 1
C:01C72 F020         brcs L469
C:01C74 8730         std Z+8, r19
C:01C76 C002         rjmp L469
C:01C78 D376 L468:   rcall L610
C:01C7A 8301         std Z+1, r16
C:01C7C 2322 L469:   tst r18
C:01C7E F2F9         breq L465
C:01C80 8503         ldd r16, Z+11
C:01C82 2300         tst r16
C:01C84 F6E1         brne L465
C:01C86 8504         ldd r16, Z+12
C:01C88 2300         tst r16
C:01C8A F6C9         brne L465
C:01C8C 8500         ldd r16, Z+8
C:01C8E 2300         tst r16
C:01C90 F079         breq L471
C:01C92 8902         ldd r16, Z+18
C:01C94 9503         inc r16
C:01C96 8B02         std Z+18, r16
C:01C98 3005         cpi r16, 5
C:01C9A F040         brcs L470
C:01C9C E000         ldi r16, 0
C:01C9E 8B02         std Z+18, r16
C:01CA0 E020         ldi r18, 0 ; will be written to PORTB
C:01CA2 992F         sbic 0x05, 7 ; skip if red sc LED is on
C:01CA4 E021         ldi r18, 1
C:01CA6 D366         rcall L613
C:01CA8 F927         bld r18, 7 ; red sc led from SREG:T
C:01CAA B925         out 0x05, r18 ; PORTB
C:01CAC 982E L470:   cbi 0x05, 6 ; sensor-control LED: blue off
C:01CAE CFCE         rjmp L466
C:01CB0 9A2E L471:   sbi 0x05, 6 ; sensor-control LED: blue on
C:01CB2 982F         cbi 0x05, 7 ; sensor-control LED: red off
C:01CB4 E000         ldi r16, 0
C:01CB6 8B02         std Z+18, r16
; Reset bad pressure latch
C:01CB8 D00E L472:   rcall L476
C:01CBA 7F0B         andi r16, 251 ; 0b(1111 1011)
C:01CBC 930C         st X, r16
C:01CBE E000         ldi r16, 0
C:01CC0 8306         std Z+6, r16
C:01CC2 8307         std Z+7, r16
C:01CC4 8705 L473:   std Z+13, r16
C:01CC6 C1D8         rjmp L550
C:01CC8 5F0F L474:   subi r16, 255
C:01CCA 4F1F         sbci r17, 255
C:01CCC 8306         std Z+6, r16
C:01CCE 8317         std Z+7, r17
C:01CD0 E000         ldi r16, 0
C:01CD2 CFF8         rjmp L473
C:01CD4 8701 L475:   std Z+9, r16
C:01CD6 EBAF L476:   ldi r26, 191 ; set X pointer
C:01CD8 E0B4         ldi r27, 4
C:01CDA 910C         ld r16, X ; read SRAM 0x4BF
C:01CDC 9508         ret



C:01CDE 018C L477:   movw r17:r16, r25:r24
C:01CE0 019D         movw r19:r18, r27:r26
C:01CE2 D33F         rcall L609
C:01CE4 E8E6 L478:   ldi r30, 134 ; Z = 0x386
C:01CE6 E0F3         ldi r31, 3
C:01CE8 9508         ret



C:01CEA 5F0F L479:   subi r16, 255
C:01CEC 4F1F         sbci r17, 255
C:01CEE 8300 L480:   st Z, r16
C:01CF0 8311         std Z+1, r17
C:01CF2 9508         ret



C:01CF4 940E L481:   call L1504
C:01CF6 2891
C:01CF8 01D9         movw r27:r26, r19:r18
C:01CFA 01CA         movw r25:r24, r21:r20
C:01CFC 013B         movw r7:r6, r23:r22
C:01CFE 844C         ldd r4, Y+12
C:01D00 845D         ldd r5, Y+13
C:01D02 17A4         cp r26, r20
C:01D04 07B5         cpc r27, r21
C:01D06 F411         brne L482
C:01D08 018B         movw r17:r16, r23:r22
C:01D0A C019         rjmp L483
C:01D0C D341 L482:   rcall L616
C:01D0E 018D         movw r17:r16, r27:r26
C:01D10 D019         rcall L485
C:01D12 D072         rcall L498
C:01D14 0148         movw r9:r8, r17:r16
C:01D16 0159         movw r11:r10, r19:r18
C:01D18 1B8A         sub r24, r26
C:01D1A 0B9B         sbc r25, r27
C:01D1C 018C         movw r17:r16, r25:r24
C:01D1E D012         rcall L485
C:01D20 D04D         rcall L489
C:01D22 D058         rcall L494
C:01D24 0183         movw r17:r16, r7:r6
C:01D26 D334         rcall L616
C:01D28 D061         rcall L497
C:01D2A 01A4         movw r21:r20, r9:r8
C:01D2C 01B5         movw r23:r22, r11:r10
C:01D2E D067         rcall L500
C:01D30 0148         movw r9:r8, r17:r16
C:01D32 0159         movw r11:r10, r19:r18
C:01D34 0182         movw r17:r16, r5:r4
C:01D36 D062         rcall L499
C:01D38 01A4         movw r21:r20, r9:r8
C:01D3A 01B5         movw r23:r22, r11:r10
C:01D3C D045         rcall L491
C:01D3E E0EE L483:   ldi r30, 14
C:01D40 940C L484:   jmp L1512
C:01D42 28A2
C:01D44 D344 L485:   rcall L623
C:01D46 01A8         movw r21:r20, r17:r16
C:01D48 01B9         movw r23:r22, r19:r18
C:01D4A 0184         movw r17:r16, r9:r8
C:01D4C 0195         movw r19:r18, r11:r10
C:01D4E 9508         ret



C:01D50 940E L486:   call L1505
C:01D52 2892
C:01D54 2E61         mov r6, r17
C:01D56 2EA2         mov r10, r18
C:01D58 012A         movw r5:r4, r21:r20
C:01D5A 014B         movw r9:r8, r23:r22
C:01D5C 1662         cp r6, r18
C:01D5E F411         brne L487
C:01D60 018A         movw r17:r16, r21:r20
C:01D62 C029         rjmp L488
C:01D64 2F10 L487:   mov r17, r16
C:01D66 D02C         rcall L490
C:01D68 940E         call L1399
C:01D6A 2653
C:01D6C D033         rcall L494
C:01D6E 2D06         mov r16, r6
C:01D70 2D16         mov r17, r6
C:01D72 D026         rcall L490
C:01D74 D034         rcall L496
C:01D76 D040         rcall L498
C:01D78 D02D         rcall L494
C:01D7A 2D0A         mov r16, r10
C:01D7C 2D1A         mov r17, r10
C:01D7E D05F         rcall L506
C:01D80 2C76         mov r7, r6
C:01D82 0C77         lsl r7
C:01D84 0877         sbc r7, r7
C:01D86 1906         sub r16, r6
C:01D88 0917         sbc r17, r7
C:01D8A 2F21         mov r18, r17
C:01D8C 0F22         lsl r18
C:01D8E 0B22         sbc r18, r18
C:01D90 2F32         mov r19, r18
C:01D92 D025         rcall L496
C:01D94 D013         rcall L489
C:01D96 D01E         rcall L494
C:01D98 0182         movw r17:r16, r5:r4
C:01D9A D319         rcall L623
C:01D9C 0128         movw r5:r4, r17:r16
C:01D9E 0139         movw r7:r6, r19:r18
C:01DA0 D025         rcall L497
C:01DA2 01A2         movw r21:r20, r5:r4
C:01DA4 01B3         movw r23:r22, r7:r6
C:01DA6 D02B         rcall L500
C:01DA8 0128         movw r5:r4, r17:r16
C:01DAA 0139         movw r7:r6, r19:r18
C:01DAC 0184         movw r17:r16, r9:r8
C:01DAE D026         rcall L499
C:01DB0 01A2         movw r21:r20, r5:r4
C:01DB2 01B3         movw r23:r22, r7:r6
C:01DB4 D009         rcall L491
C:01DB6 E0EB L488:   ldi r30, 11
C:01DB8 940C         jmp L1513
C:01DBA 28A3
C:01DBC 940C L489:   jmp L1455
C:01DBE 2796
C:01DC0 D03E L490:   rcall L506
C:01DC2 2F21         mov r18, r17
C:01DC4 2F31         mov r19, r17
C:01DC6 9508         ret



C:01DC8 D008 L491:   rcall L495
C:01DCA 940C L492:   jmp L1403
C:01DCC 266A
C:01DCE 01AC L493:   movw r21:r20, r25:r24
C:01DD0 01BD         movw r23:r22, r27:r26
C:01DD2 D003         rcall L495
C:01DD4 01C8 L494:   movw r25:r24, r17:r16
C:01DD6 01D9         movw r27:r26, r19:r18
C:01DD8 9508         ret



C:01DDA 940C L495:   jmp L1420
C:01DDC 26BC
C:01DDE 940E L496:   call L1399
C:01DE0 2653
C:01DE2 01A8         movw r21:r20, r17:r16
C:01DE4 01B9         movw r23:r22, r19:r18
C:01DE6 018C         movw r17:r16, r25:r24
C:01DE8 019D         movw r19:r18, r27:r26
C:01DEA 9508         ret



C:01DEC 01AC L497:   movw r21:r20, r25:r24
C:01DEE 01BD         movw r23:r22, r27:r26
C:01DF0 E000         ldi r16, 0
C:01DF2 E010         ldi r17, 0
C:01DF4 E820         ldi r18, 128
C:01DF6 E33F         ldi r19, 63
C:01DF8 940C L498:   jmp L1428
C:01DFA 2700
C:01DFC D2D4 L499:   rcall L618
C:01DFE 940C L500:   jmp L1438
C:01E00 271D
C:01E02 D088 L501:   rcall L518
C:01E04 D00E         rcall L503
C:01E06 E622         ldi r18, 98
C:01E08 E035         ldi r19, 5
C:01E0A D04F         rcall L511
C:01E0C E602         ldi r16, 98
C:01E0E E015         ldi r17, 5
C:01E10 C07E         rjmp L516
C:01E12 D080 L502:   rcall L518
C:01E14 D006         rcall L503
C:01E16 E72A         ldi r18, 122
C:01E18 E035         ldi r19, 5
C:01E1A D047         rcall L511
C:01E1C E70A         ldi r16, 122
C:01E1E E015         ldi r17, 5
C:01E20 C076         rjmp L516
C:01E22 01D8 L503:   movw r27:r26, r17:r16
C:01E24 01F8         movw r31:r30, r17:r16
C:01E26 8102         ldd r16, Z+2
C:01E28 E012         ldi r17, 2
C:01E2A 9F01         mul r16, r17
C:01E2C 0110         movw r3:r2, r1:r0
C:01E2E 8103         ldd r16, Z+3
C:01E30 9F01         mul r16, r17
C:01E32 910C         ld r16, X
C:01E34 D003 L504:   rcall L505
C:01E36 E043         ldi r20, 3
C:01E38 940C         jmp Fshln
C:01E3A 2574
C:01E3C 2F10 L505:   mov r17, r16
C:01E3E 0F11 L506:   lsl r17
C:01E40 0B11         sbc r17, r17
C:01E42 9508         ret



C:01E44 0F02 L507:   add r16, r18
C:01E46 1F13         adc r17, r19
C:01E48 8122         ldd r18, Z+2
C:01E4A E032         ldi r19, 2
C:01E4C 9F23         mul r18, r19
C:01E4E 0190         movw r19:r18, r1:r0
C:01E50 8143         ldd r20, Z+3
C:01E52 E052         ldi r21, 2
C:01E54 9F45         mul r20, r21
C:01E56 01F8         movw r31:r30, r17:r16
C:01E58 0DE0         add r30, r0
C:01E5A 1DF1         adc r31, r1
C:01E5C D048         rcall L513
C:01E5E 935A         st -Y, r21
C:01E60 934A         st -Y, r20
C:01E62 0F02         add r16, r18
C:01E64 1F13         adc r17, r19
C:01E66 01F8         movw r31:r30, r17:r16
C:01E68 D03D         rcall L512
C:01E6A 01F9         movw r31:r30, r19:r18
C:01E6C D043         rcall L514
C:01E6E 01B8         movw r23:r22, r17:r16
C:01E70 01AC         movw r21:r20, r25:r24
C:01E72 01FD         movw r31:r30, r27:r26
C:01E74 8101         ldd r16, Z+1
C:01E76 D014         rcall L510
C:01E78 8120         ld r18, Z
C:01E7A 910C         ld r16, X
C:01E7C D011         rcall L510
C:01E7E 8110         ld r17, Z
C:01E80 9100         lds r16, 0x499
C:01E82 0499
C:01E84 DF65         rcall L486
C:01E86 01C8         movw r25:r24, r17:r16
C:01E88 E8E6         ldi r30, 134
C:01E8A E0F3         ldi r31, 3
C:01E8C 8104         ldd r16, Z+4
C:01E8E 8115         ldd r17, Z+5
C:01E90 1780         cp r24, r16
C:01E92 0791         cpc r25, r17
C:01E94 F010         brcs L508
C:01E96 E001         ldi r16, 1
C:01E98 C001         rjmp L509
C:01E9A E000 L508:   ldi r16, 0
C:01E9C E0E6 L509:   ldi r30, 6
C:01E9E 9508         ret



C:01EA0 DFCD L510:   rcall L505
C:01EA2 01F8         movw r31:r30, r17:r16
C:01EA4 5AE9         subi r30, 169
C:01EA6 4FFA         sbci r31, 250
C:01EA8 9508         ret



C:01EAA 0F20 L511:   add r18, r16
C:01EAC 1F31         adc r19, r17
C:01EAE E2E7         ldi r30, 39
C:01EB0 E0F4         ldi r31, 4
C:01EB2 8040         ld r4, Z
C:01EB4 8051         ldd r5, Z+1
C:01EB6 E2EB         ldi r30, 43
C:01EB8 E0F4         ldi r31, 4
C:01EBA D0B9         rcall L544
C:01EBC 0E40         add r4, r16
C:01EBE 1E51         adc r5, r17
C:01EC0 01F9         movw r31:r30, r19:r18
C:01EC2 0DE0         add r30, r0
C:01EC4 1DF1         adc r31, r1
C:01EC6 D0B3         rcall L544
C:01EC8 931A         st -Y, r17
C:01ECA 930A         st -Y, r16
C:01ECC 0D22         add r18, r2
C:01ECE 1D33         adc r19, r3
C:01ED0 01F9         movw r31:r30, r19:r18
C:01ED2 D008         rcall L512
C:01ED4 01F1         movw r31:r30, r3:r2
C:01ED6 D00E         rcall L514
C:01ED8 01C8         movw r25:r24, r17:r16
C:01EDA 01FD         movw r31:r30, r27:r26
C:01EDC 8101         ldd r16, Z+1
C:01EDE DFAA         rcall L504
C:01EE0 0198         movw r19:r18, r17:r16
C:01EE2 9508         ret



C:01EE4 8160 L512:   ld r22, Z
C:01EE6 8171         ldd r23, Z+1
C:01EE8 01F0         movw r31:r30, r1:r0
C:01EEA 5AE6         subi r30, 166
C:01EEC 4FFA         sbci r31, 250
C:01EEE 8140 L513:   ld r20, Z
C:01EF0 8151         ldd r21, Z+1
C:01EF2 9508         ret



C:01EF4 5AE6 L514:   subi r30, 166
C:01EF6 4FFA         sbci r31, 250
C:01EF8 8120         ld r18, Z
C:01EFA 8131         ldd r19, Z+1
C:01EFC 0182         movw r17:r16, r5:r4
C:01EFE CEFA         rjmp L481
C:01F00 D009 L515:   rcall L518
C:01F02 DF8F         rcall L503
C:01F04 E922         ldi r18, 146
C:01F06 E035         ldi r19, 5
C:01F08 DFD0         rcall L511
C:01F0A E902         ldi r16, 146
C:01F0C E015         ldi r17, 5
C:01F0E DF9A L516:   rcall L507
C:01F10 940C L517:   jmp L1514
C:01F12 28A8
C:01F14 940C L518:   jmp L1506
C:01F16 2897
C:01F18 DFFD L519:   rcall L518
C:01F1A E8A6         ldi r26, 134
C:01F1C E0B3         ldi r27, 3
C:01F1E 01FD         movw r31:r30, r27:r26
C:01F20 8042         ldd r4, Z+2
C:01F22 8053         ldd r5, Z+3
C:01F24 E2EB         ldi r30, 43
C:01F26 E0F4         ldi r31, 4
C:01F28 D082         rcall L544
C:01F2A 0E40         add r4, r16
C:01F2C 1E51         adc r5, r17
C:01F2E 9180         lds r24, 0x390
C:01F30 0390
C:01F32 01A2         movw r21:r20, r5:r4
C:01F34 9120         lds r18, 0x499
C:01F36 0499
C:01F38 E909         ldi r16, 153
C:01F3A E013         ldi r17, 3
C:01F3C D02D         rcall L529
C:01F3E 2388         tst r24
C:01F40 F011         breq L520
C:01F42 3084         cpi r24, 4
C:01F44 F048         brcs L522
C:01F46 E909 L520:   ldi r16, 153
C:01F48 E013         ldi r17, 3
C:01F4A DF5B         rcall L501
C:01F4C 2300         tst r16
C:01F4E F011         breq L521
C:01F50 E083         ldi r24, 3
C:01F52 C004         rjmp L523
C:01F54 E084 L521:   ldi r24, 4
C:01F56 C011         rjmp L526
C:01F58 3083 L522:   cpi r24, 3
C:01F5A F439         brne L524
C:01F5C E909 L523:   ldi r16, 153
C:01F5E E013         ldi r17, 3
C:01F60 DF58         rcall L502
C:01F62 2300         tst r16
C:01F64 F051         breq L526
C:01F66 E082         ldi r24, 2
C:01F68 C002         rjmp L525
C:01F6A 3082 L524:   cpi r24, 2
C:01F6C F431         brne L526
C:01F6E 9653 L525:   adiw r27:r26, 19
C:01F70 018D         movw r17:r16, r27:r26
C:01F72 DFC6         rcall L515
C:01F74 2300         tst r16
C:01F76 F009         breq L526
C:01F78 E081         ldi r24, 1
C:01F7A 9100 L526:   lds r16, 0x390
C:01F7C 0390
C:01F7E 2300         tst r16
C:01F80 F011         breq L527
C:01F82 1780         cp r24, r16
C:01F84 F438         brcc L528
C:01F86 E101 L527:   ldi r16, 17
C:01F88 1640         cp r4, r16
C:01F8A E207         ldi r16, 39
C:01F8C 0650         cpc r5, r16
C:01F8E F410         brcc L528
C:01F90 9380         sts 0x390, r24
C:01F92 0390
C:01F94 E0E6 L528:   ldi r30, 6
C:01F96 CFBC         rjmp L517
C:01F98 2F3B L529:   mov r19, r27
C:01F9A 2E2A         mov r2, r26
C:01F9C 01D8         movw r27:r26, r17:r16
C:01F9E 9100         lds r16, 0x557
C:01FA0 0557
C:01FA2 1702         cp r16, r18
C:01FA4 F014         brlt L530
C:01FA6 E000         ldi r16, 0
C:01FA8 C005         rjmp L531
C:01FAA 9100 L530:   lds r16, 0x559
C:01FAC 0559
C:01FAE 1720         cp r18, r16
C:01FB0 F02C         brlt L532
C:01FB2 E002         ldi r16, 2
C:01FB4 930C L531:   st X, r16
C:01FB6 2FEA         mov r30, r26
C:01FB8 2FF1         mov r31, r17
C:01FBA C00C         rjmp L534
C:01FBC E001 L532:   ldi r16, 1
C:01FBE E0F0 L533:   ldi r31, 0
C:01FC0 2FE0         mov r30, r16
C:01FC2 5AE9         subi r30, 169
C:01FC4 4FFA         sbci r31, 250
C:01FC6 8110         ld r17, Z
C:01FC8 1712         cp r17, r18
C:01FCA F034         brlt L535
C:01FCC 2F10         mov r17, r16
C:01FCE 951A         dec r17
C:01FD0 931C         st X, r17
C:01FD2 01FD         movw r31:r30, r27:r26
C:01FD4 8301 L534:   std Z+1, r16
C:01FD6 C003         rjmp L536
C:01FD8 9503 L535:   inc r16
C:01FDA 3003         cpi r16, 3
C:01FDC F380         brcs L533
C:01FDE E5EA L536:   ldi r30, 90
C:01FE0 E0F5         ldi r31, 5
C:01FE2 D025         rcall L544
C:01FE4 1704         cp r16, r20
C:01FE6 0715         cpc r17, r21
C:01FE8 F010         brcs L537
C:01FEA E000         ldi r16, 0
C:01FEC C006         rjmp L538
C:01FEE 8106 L537:   ldd r16, Z+6
C:01FF0 8117         ldd r17, Z+7
C:01FF2 1740         cp r20, r16
C:01FF4 0751         cpc r21, r17
C:01FF6 F020         brcs L539
C:01FF8 E003         ldi r16, 3
C:01FFA 01FD L538:   movw r31:r30, r27:r26
C:01FFC 8302         std Z+2, r16
C:01FFE C00F         rjmp L541
C:02000 E001 L539:   ldi r16, 1
C:02002 E012 L540:   ldi r17, 2
C:02004 9F01         mul r16, r17
C:02006 E5EA         ldi r30, 90
C:02008 E0F5         ldi r31, 5
C:0200A D1A5         rcall L607
C:0200C 8160         ld r22, Z
C:0200E 8171         ldd r23, Z+1
C:02010 1764         cp r22, r20
C:02012 0775         cpc r23, r21
C:02014 F030         brcs L542
C:02016 2F10         mov r17, r16
C:02018 951A         dec r17
C:0201A 01FD         movw r31:r30, r27:r26
C:0201C 8312         std Z+2, r17
C:0201E 8303 L541:   std Z+3, r16
C:02020 C003         rjmp L543
C:02022 9503 L542:   inc r16
C:02024 3004         cpi r16, 4
C:02026 F368         brcs L540
C:02028 2DA2 L543:   mov r26, r2
C:0202A 2FB3         mov r27, r19
C:0202C 9508         ret



C:0202E 8100 L544:   ld r16, Z
C:02030 8111         ldd r17, Z+1
C:02032 9508         ret



; State-of-charge level measurement.
; Output: 0x390 = level 1..4, derived from the pack voltage / remaining
; capacity against the thresholds 0x522..0x524. Called at init (L693) and
; periodically from F10ms.
C:02034 01AD L545:   movw r21:r20, r27:r26
C:02036 EAEC         ldi r30, 172
C:02038 E0F5         ldi r31, 5
C:0203A DFF9         rcall L544
C:0203C E2A3         ldi r26, 35
C:0203E E0B4         ldi r27, 4
C:02040 912D         ld r18, X+
C:02042 913C         ld r19, X
C:02044 1702         cp r16, r18
C:02046 0713         cpc r17, r19
C:02048 F410         brcc L546
C:0204A E004         ldi r16, 4
C:0204C C00F         rjmp L549
C:0204E 8102 L546:   ldd r16, Z+2
C:02050 8113         ldd r17, Z+3
C:02052 1702         cp r16, r18
C:02054 0713         cpc r17, r19
C:02056 F410         brcc L547
C:02058 E003         ldi r16, 3
C:0205A C008         rjmp L549
C:0205C 8104 L547:   ldd r16, Z+4
C:0205E 8115         ldd r17, Z+5
C:02060 1702         cp r16, r18
C:02062 0713         cpc r17, r19
C:02064 F410         brcc L548
C:02066 E002         ldi r16, 2
C:02068 C001         rjmp L549
C:0206A E001 L548:   ldi r16, 1
C:0206C 9110 L549:   lds r17, 0x390
C:0206E 0390
C:02070 1701         cp r16, r17
C:02072 F410         brcc L550
C:02074 9300         sts 0x390, r16
C:02076 0390
C:02078 01DA L550:   movw r27:r26, r21:r20 ; set X pointer to r21:r20
C:0207A 9508         ret



; SoC LED helper (branch target inside the level display, PB3/PB4/PB5)
; [Unverified]
C:0207C 2300 L551:   tst r16
C:0207E F059         breq L552
C:02080 950A         dec r16
C:02082 F049         breq L552
C:02084 950A         dec r16
C:02086 F059         breq L553
C:02088 950A         dec r16
C:0208A F049         breq L553
C:0208C 950A         dec r16
C:0208E F059         breq L554
C:02090 950A         dec r16
C:02092 F049         breq L554
C:02094 C010         rjmp L559
C:02096 D158 L552:   rcall L605
C:02098 F041         breq L555
C:0209A D011         rcall L561
C:0209C C00A         rjmp Lbatl
C:0209E D154 L553:   rcall L605
C:020A0 F021         breq L555
C:020A2 982B         cbi 0x05, 3 ; battery LED: High off
C:020A4 C005         rjmp Lbatm
C:020A6 D150 L554:   rcall L605
C:020A8 F411         brne Lbath
C:020AA 9A2C L555:   sbi 0x05, 4 ; battery LED: Med on
C:020AC 9508         ret



C:020AE 9A2B Lbath:  sbi 0x05, 3 ; battery LED: High on
C:020B0 9A2C Lbatm:  sbi 0x05, 4 ; battery LED: Med on
C:020B2 9A2D Lbatl:  sbi 0x05, 5 ; battery LED: Low on
C:020B4 9508         ret



; SoC LED helper: switch on the next LED of the bar graph [Unverified]
C:020B6 D148 L559:   rcall L605
C:020B8 F409         brne L560
C:020BA C002         rjmp L562
C:020BC C003 L560:   rjmp L563
C:020BE 982B L561:   cbi 0x05, 3 ; battery LED: High off
C:020C0 982C L562:   cbi 0x05, 4 ; battery LED: med off
C:020C2 9508         ret


; Turn all Battery LEDs off
C:020C4 982B L563:   cbi 0x05, 3
C:020C6 982C         cbi 0x05, 4
C:020C8 982D         cbi 0x05, 5
C:020CA 9508         ret



; Display the SoC level on the battery LEDs PB3/PB4/PB5 (bar graph), driven
; by the level in 0x390 (set by L545). Helpers L551/L559/L561/L563 below.
C:020CC 940E L564:   call L1504
C:020CE 2891
C:020D0 EA02         ldi r16, 162
C:020D2 2E40         mov r4, r16
C:020D4 E003         ldi r16, 3
C:020D6 2E50         mov r5, r16
C:020D8 E0E5         ldi r30, 5
C:020DA E0F4         ldi r31, 4
C:020DC D174         rcall L621
C:020DE 3005         cpi r16, 5
C:020E0 F008         brcs L565
C:020E2 D141         rcall L610
C:020E4 D178 L565:   rcall L624
C:020E6 700F         andi r16, 15
C:020E8 8300         st Z, r16
C:020EA 9100         lds r16, 0x391
C:020EC 0391
C:020EE 3001         cpi r16, 1
C:020F0 F491         brne L568
C:020F2 9100         lds r16, 0x4BD
C:020F4 04BD
C:020F6 FF02         sbrs r16, 2
C:020F8 C00E         rjmp L568
C:020FA D126         rcall L605
C:020FC F411         brne L566
C:020FE 9A2C         sbi 0x05, 4 ; Battery led: med on
C:02100 C003         rjmp L567
C:02102 9A2B L566:   sbi 0x05, 3 ; Battery led: high on
C:02104 9A2C         sbi 0x05, 4 ; Battery led: med on
C:02106 9A2D         sbi 0x05, 5 ; Battery led: low on
C:02108 D131 L567:   rcall L612
C:0210A D119         rcall L604
C:0210C D154         rcall L620
C:0210E D163         rcall L624
C:02110 6400         ori r16, 64
C:02112 8300         st Z, r16
C:02114 C108         rjmp L600
C:02116 9070 L568:   lds r7, 0x405
C:02118 0405
C:0211A 9100         lds r16, 0x4BD
C:0211C 04BD
C:0211E FF01         sbrs r16, 1
C:02120 C017         rjmp L570
C:02122 E004         ldi r16, 4
C:02124 9300         sts 0x390, r16
C:02126 0390
C:02128 2077         tst r7
C:0212A F431         brne L569
C:0212C E0E4         ldi r30, 4
C:0212E E0F4         ldi r31, 4
C:02130 D14A         rcall L621
C:02132 3008         cpi r16, 8
C:02134 F008         brcs L569
C:02136 D117         rcall L610
C:02138 9100 L569:   lds r16, 0x404
C:0213A 0404
C:0213C DF9F         rcall L551
C:0213E D116         rcall L612
C:02140 EB08         ldi r16, 184
C:02142 E01B         ldi r17, 11
C:02144 EAE2         ldi r30, 162
C:02146 E0F3         ldi r31, 3
C:02148 DDD2         rcall L480
C:0214A E000         ldi r16, 0
C:0214C D0F8         rcall L604
C:0214E C0EA         rjmp L599
C:02150 D12E L570:   rcall L619
C:02152 F409         brne L571
C:02154 C0CC         rjmp L596
C:02156 9100 L571:   lds r16, 0x392
C:02158 0392
C:0215A 2300         tst r16
C:0215C F009         breq L572
C:0215E C0C7         rjmp L596
C:02160 E0E9 L572:   ldi r30, 9
C:02162 E0F4         ldi r31, 4
C:02164 D130         rcall L621
C:02166 300A         cpi r16, 10
C:02168 F008         brcs L573
C:0216A D0FD         rcall L610
C:0216C 9100 L573:   lds r16, 0x406
C:0216E 0406
C:02170 3104         cpi r16, 20
C:02172 F428         brcc L574
C:02174 E0E6         ldi r30, 6
C:02176 E0F4         ldi r31, 4
C:02178 9503         inc r16
C:0217A 8300         st Z, r16
C:0217C C003         rjmp L575
C:0217E E104 L574:   ldi r16, 20
C:02180 9300         sts 0x406, r16
C:02182 0406
C:02184 9120 L575:   lds r18, 0x409
C:02186 0409
C:02188 E002         ldi r16, 2
C:0218A 9F20         mul r18, r16
C:0218C 0182         movw r17:r16, r5:r4
C:0218E 0D00         add r16, r0
C:02190 1D11         adc r17, r1
C:02192 E2E7         ldi r30, 39
C:02194 E0F4         ldi r31, 4
C:02196 DEAB         rcall L513
C:02198 01F8         movw r31:r30, r17:r16
C:0219A 8342         std Z+2, r20
C:0219C 8353         std Z+3, r21
C:0219E E2E3         ldi r30, 35
C:021A0 E0F4         ldi r31, 4
C:021A2 DEA5         rcall L513
C:021A4 01F8         movw r31:r30, r17:r16
C:021A6 8F42         std Z+26, r20
C:021A8 8F53         std Z+27, r21
C:021AA 2322         tst r18
C:021AC F009         breq L576
C:021AE C058         rjmp L583
C:021B0 01F2 L576:   movw r31:r30, r5:r4
C:021B2 8102         ldd r16, Z+2
C:021B4 8113         ldd r17, Z+3
C:021B6 D0E6         rcall L615
C:021B8 D0CB L577:   rcall L606
C:021BA 8102         ldd r16, Z+2
C:021BC 8113         ldd r17, Z+3
C:021BE D0EC         rcall L617
C:021C0 F3D8         brcs L577
C:021C2 9100         lds r16, 0x408
C:021C4 0408
C:021C6 E012         ldi r17, 2
C:021C8 9F01         mul r16, r17
C:021CA 0142         movw r9:r8, r5:r4
C:021CC 0C80         add r8, r0
C:021CE 1C91         adc r9, r1
C:021D0 E302         ldi r16, 50
C:021D2 0E80         add r8, r16
C:021D4 E000         ldi r16, 0
C:021D6 1E90         adc r9, r16
C:021D8 D0A8         rcall L601
C:021DA 018C         movw r17:r16, r25:r24
C:021DC D0BF         rcall L608
C:021DE DD87         rcall L480
C:021E0 01F2         movw r31:r30, r5:r4
C:021E2 8D02         ldd r16, Z+26
C:021E4 8D13         ldd r17, Z+27
C:021E6 D0CE         rcall L615
C:021E8 D0B3 L578:   rcall L606
C:021EA 8D02         ldd r16, Z+26
C:021EC 8D13         ldd r17, Z+27
C:021EE D0D4         rcall L617
C:021F0 F3D8         brcs L578
C:021F2 D09B         rcall L601
C:021F4 2F08         mov r16, r24
C:021F6 D0B2         rcall L608
C:021F8 8F00         std Z+24, r16
C:021FA 8F11         std Z+25, r17
C:021FC E0E8         ldi r30, 8
C:021FE E0F4         ldi r31, 4
C:02200 D0E2         rcall L621
C:02202 9110         lds r17, 0x522
C:02204 0522
C:02206 1701         cp r16, r17
C:02208 F158         brcs L583
C:0220A 01F2         movw r31:r30, r5:r4
C:0220C D0B8         rcall L614
C:0220E DDE2         rcall L494
C:02210 2466         clr r6
C:02212 C003         rjmp L580
C:02214 D09D L579:   rcall L606
C:02216 D0B3         rcall L614
C:02218 DDDA         rcall L493
C:0221A D08C L580:   rcall L602
C:0221C F3D8         brcs L579
C:0221E E010         ldi r17, 0
C:02220 D0B7         rcall L616
C:02222 01A8         movw r21:r20, r17:r16
C:02224 01B9         movw r23:r22, r19:r18
C:02226 DD5B         rcall L477
C:02228 8302         std Z+2, r16
C:0222A 8313         std Z+3, r17
C:0222C EEEC         ldi r30, 236
C:0222E E0F3         ldi r31, 3
C:02230 D0CD         rcall L622
C:02232 DDD0         rcall L494
C:02234 2466         clr r6
C:02236 C005         rjmp L582
C:02238 D08B L581:   rcall L606
C:0223A 5BE6         subi r30, 182
C:0223C 4FFF         sbci r31, 255
C:0223E D0C6         rcall L622
C:02240 DDC6         rcall L493
C:02242 D078 L582:   rcall L602
C:02244 F3C8         brcs L581
C:02246 01A4         movw r21:r20, r9:r8
C:02248 01B5         movw r23:r22, r11:r10
C:0224A DD49         rcall L477
C:0224C 8304         std Z+4, r16
C:0224E 8315         std Z+5, r17
C:02250 E000         ldi r16, 0
C:02252 9300         sts 0x408, r16
C:02254 0408
C:02256 9100         lds r16, 0x406
C:02258 0406
C:0225A 3104         cpi r16, 20
C:0225C F008         brcs L583
C:0225E DE5C         rcall L519
C:02260 9100 L583:   lds r16, 0x390
C:02262 0390
C:02264 3004         cpi r16, 4
C:02266 F431         brne L584
C:02268 D0B6         rcall L624
C:0226A 6400         ori r16, 64
C:0226C D0B8         rcall L625
C:0226E F089         breq L587
C:02270 9A2B         sbi 0x05, 3 ; Battery led: high on
C:02272 C007         rjmp L585
C:02274 3003 L584:   cpi r16, 3
C:02276 F439         brne L586
C:02278 D0AE         rcall L624
C:0227A 6300         ori r16, 48
C:0227C D0B0         rcall L625
C:0227E F049         breq L587
C:02280 982B         cbi 0x05, 3 ; Battery led: high off
C:02282 9A2C L585:   sbi 0x05, 4 ; Battery led: med on
C:02284 C009         rjmp L589
C:02286 3002 L586:   cpi r16, 2
C:02288 F449         brne L590
C:0228A D0A5         rcall L624
C:0228C 6200         ori r16, 32
C:0228E D0A7         rcall L625
C:02290 F411         brne L588
C:02292 9A2C L587:   sbi 0x05, 4 ; Battery led: med on
C:02294 C020         rjmp L595
C:02296 DF13 L588:   rcall L561
C:02298 9A2D L589:   sbi 0x05, 5 ; Battery led: low on
C:0229A C01D         rjmp L595
C:0229C 3001 L590:   cpi r16, 1
C:0229E F4B1         brne L593
C:022A0 D09A         rcall L624
C:022A2 6100         ori r16, 16
C:022A4 D09C         rcall L625
C:022A6 F441         brne L591
C:022A8 2077         tst r7
C:022AA F4A9         brne L595
C:022AC E020         ldi r18, 0
C:022AE 992C         sbic 0x05, 4
C:022B0 E021         ldi r18, 1
C:022B2 D060         rcall L613
C:022B4 F924         bld r18, 4
C:022B6 C008         rjmp L592
C:022B8 DF02 L591:   rcall L561
C:022BA 2077         tst r7
C:022BC F461         brne L595
C:022BE E020         ldi r18, 0
C:022C0 992D         sbic 0x05, 5 ; skip if Battery low LED is off
C:022C2 E021         ldi r18, 1
C:022C4 D057         rcall L613
C:022C6 F925         bld r18, 5
C:022C8 B925 L592:   out 0x05, r18 ; PORTB
C:022CA C005         rjmp L595
C:022CC D03D L593:   rcall L605
C:022CE F411         brne L594
C:022D0 982C         cbi 0x05, 4 ; Battery led: med off
C:022D2 C001         rjmp L595
C:022D4 DEF7 L594:   rcall L563
C:022D6 E003 L595:   ldi r16, 3
C:022D8 9300         sts 0x404, r16
C:022DA 0404
C:022DC E001         ldi r16, 1
C:022DE 9300         sts 0x407, r16
C:022E0 0407
C:022E2 E000         ldi r16, 0
C:022E4 EAE2         ldi r30, 162
C:022E6 E0F3         ldi r31, 3
C:022E8 8300         st Z, r16
C:022EA 8301         std Z+1, r16
C:022EC C01C         rjmp L600
C:022EE DEEA L596:   rcall L563
C:022F0 E000         ldi r16, 0
C:022F2 9300         sts 0x406, r16
C:022F4 0406
C:022F6 9300         sts 0x405, r16
C:022F8 0405
C:022FA 9300         sts 0x404, r16
C:022FC 0404
C:022FE 9100         lds r16, 0x407
C:02300 0407
C:02302 2300         tst r16
C:02304 F071         breq L598
C:02306 EAE2         ldi r30, 162
C:02308 E0F3         ldi r31, 3
C:0230A DE91         rcall L544
C:0230C 3B08         cpi r16, 184
C:0230E E02B         ldi r18, 11
C:02310 0712         cpc r17, r18
C:02312 F408         brcc L597
C:02314 DCEA         rcall L479
C:02316 DE8B L597:   rcall L544
C:02318 3B08         cpi r16, 184
C:0231A 401B         sbci r17, 11
C:0231C F018         brcs L599
C:0231E D026         rcall L612
C:02320 C001         rjmp L599
C:02322 DE88 L598:   rcall L545
C:02324 D048 L599:   rcall L620
C:02326 E0EC L600:   ldi r30, 12
C:02328 CD0B         rjmp L484
C:0232A E040 L601:   ldi r20, 0
C:0232C E050         ldi r21, 0
C:0232E E260         ldi r22, 32
C:02330 E471         ldi r23, 65
C:02332 9508         ret



C:02334 9463 L602:   inc r6
C:02336 9100         lds r16, 0x522
C:02338 0522
C:0233A 1660 L603:   cp r6, r16
C:0233C 9508         ret



C:0233E 9300 L604:   sts 0x408, r16
C:02340 0408
C:02342 9300         sts 0x409, r16
C:02344 0409
C:02346 9508         ret



C:02348 9100 L605:   lds r16, 0x4FC
C:0234A 04FC
C:0234C 3005         cpi r16, 5
C:0234E 9508         ret



C:02350 E002 L606:   ldi r16, 2
C:02352 9E60         mul r6, r16
C:02354 01F2         movw r31:r30, r5:r4
C:02356 0DE0 L607:   add r30, r0
C:02358 1DF1         adc r31, r1
C:0235A 9508         ret



C:0235C D002 L608:   rcall L609
C:0235E 01F4         movw r31:r30, r9:r8
C:02360 9508         ret



C:02362 DD2C L609:   rcall L489
C:02364 CD32         rjmp L492
C:02366 E000 L610:   ldi r16, 0
C:02368 8300 L611:   st Z, r16
C:0236A 9508         ret



C:0236C E000 L612:   ldi r16, 0
C:0236E 9300         sts 0x407, r16
C:02370 0407
C:02372 9508         ret


; Port B
C:02374 E001 L613:   ldi r16, 1
C:02376 2720         eor r18, r16 ; for bits 1-7 (outputs): keep, for bit 0 (pressure sensor): toggle
C:02378 FB20         bst r18, 0
C:0237A B125         in r18, 0x05 ; load PORTB
C:0237C 9508         ret



C:0237E A902 L614:   ldd r16, Z+50
C:02380 A913         ldd r17, Z+51
C:02382 C025         rjmp L623
C:02384 D024 L615:   rcall L623
C:02386 01C8         movw r25:r24, r17:r16
C:02388 01D9         movw r27:r26, r19:r18
C:0238A 2466         clr r6
C:0238C 9463         inc r6
C:0238E 9508         ret



C:02390 D01E L616:   rcall L623
C:02392 0148         movw r9:r8, r17:r16
C:02394 0159         movw r11:r10, r19:r18
C:02396 9508         ret



C:02398 D006 L617:   rcall L618
C:0239A DD1F         rcall L495
C:0239C 01C8         movw r25:r24, r17:r16
C:0239E 01D9         movw r27:r26, r19:r18
C:023A0 9463         inc r6
C:023A2 E00A         ldi r16, 10
C:023A4 CFCA         rjmp L603
C:023A6 D013 L618:   rcall L623
C:023A8 01AC         movw r21:r20, r25:r24
C:023AA 01BD         movw r23:r22, r27:r26
C:023AC 9508         ret



C:023AE 9100 L619:   lds r16, 0x4BF
C:023B0 04BF
C:023B2 7003         andi r16, 3
C:023B4 9508         ret



C:023B6 E2E7 L620:   ldi r30, 39
C:023B8 E0F4         ldi r31, 4
C:023BA DE39         rcall L544
C:023BC E8E6         ldi r30, 134
C:023BE E0F3         ldi r31, 3
C:023C0 8302         std Z+2, r16
C:023C2 8313         std Z+3, r17
C:023C4 9508         ret



C:023C6 8100 L621:   ld r16, Z
C:023C8 9503         inc r16
C:023CA CFCE         rjmp L611
C:023CC DE30 L622:   rcall L544
C:023CE E020 L623:   ldi r18, 0
C:023D0 E030         ldi r19, 0
C:023D2 940C         jmp L1401
C:023D4 265E
C:023D6 EBEF L624:   ldi r30, 191
C:023D8 E0F4         ldi r31, 4
C:023DA 8100         ld r16, Z
C:023DC 9508         ret



C:023DE 8300 L625:   st Z, r16
C:023E0 CFB3         rjmp L605
; Factory reset (UART command 45): erases the EEPROM-mirror arrays (both
; ATmega EEPROM blocks) and the BQ77 EEPROM, then reinitializes the
; configuration.
C:023E2 940E L626:   call Fprlg
C:023E4 2899
C:023E6 ED88         ldi r24, 216
C:023E8 E090         ldi r25, 0
C:023EA D083 L627:   rcall L634
C:023EC 3E8A         cpi r24, 234
C:023EE E000         ldi r16, 0
C:023F0 0790         cpc r25, r16
C:023F2 F3D8         brcs L627
C:023F4 E983         ldi r24, 147
C:023F6 E091         ldi r25, 1
C:023F8 D07C L628:   rcall L634
C:023FA 3C8D         cpi r24, 205
C:023FC E001         ldi r16, 1
C:023FE 0790         cpc r25, r16
C:02400 F3D8         brcs L628
C:02402 95A8         wdr
C:02404 E020         ldi r18, 0
C:02406 E002 L629:   ldi r16, 2
C:02408 9F20         mul r18, r16
C:0240A 2D60         mov r22, r0
C:0240C EFA4         ldi r26, 244
C:0240E E0B5         ldi r27, 5
C:02410 0DA0         add r26, r0
C:02412 1DB1         adc r27, r1
C:02414 E000         ldi r16, 0
C:02416 930D         st X+, r16
C:02418 930C         st X, r16
C:0241A D0E7         rcall L649
C:0241C E808         ldi r16, 136
C:0241E E113         ldi r17, 19
C:02420 8B04         std Z+20, r16
C:02422 8B15         std Z+21, r17
C:02424 94F8         cli
C:02426 D128         rcall Fzw16
C:02428 D0DA         rcall L647
C:0242A 8904         ldd r16, Z+20
C:0242C 8915         ldd r17, Z+21
C:0242E E44B         ldi r20, 75
C:02430 E051         ldi r21, 1
C:02432 0F46         add r20, r22
C:02434 D05A         rcall L633
C:02436 302A         cpi r18, 10
C:02438 F330         brcs L629
C:0243A 95A8         wdr
C:0243C E020         ldi r18, 0
C:0243E E002 L630:   ldi r16, 2
C:02440 9F20         mul r18, r16
C:02442 2C20         mov r2, r0
C:02444 E2E4         ldi r30, 36
C:02446 E0F6         ldi r31, 6
C:02448 0DE0         add r30, r0
C:0244A 1DF1         adc r31, r1
C:0244C E000         ldi r16, 0
C:0244E 8300         st Z, r16
C:02450 8301         std Z+1, r16
C:02452 8B02         std Z+18, r16
C:02454 8B03         std Z+19, r16
C:02456 E4A0         ldi r26, 64
C:02458 E0B6         ldi r27, 6
C:0245A 0DA0         add r26, r0
C:0245C 1DB1         adc r27, r1
C:0245E 9616         adiw r27:r26, 6
C:02460 930D         st X+, r16
C:02462 930C         st X, r16
C:02464 9717         sbiw r27:r26, 7
C:02466 94F8         cli
C:02468 E667         ldi r22, 103
C:0246A E071         ldi r23, 1
C:0246C 0D60         add r22, r0
C:0246E 1D71         adc r23, r1
C:02470 D103         rcall Fzw16
C:02472 D026         rcall L631
C:02474 8902         ldd r16, Z+18
C:02476 8913         ldd r17, Z+19
C:02478 5E6E         subi r22, 238
C:0247A 4F7F         sbci r23, 255
C:0247C D021         rcall L631
C:0247E 01FD         movw r31:r30, r27:r26
C:02480 8106         ldd r16, Z+6
C:02482 8117         ldd r17, Z+7
C:02484 E849         ldi r20, 137
C:02486 E051         ldi r21, 1
C:02488 0D42         add r20, r2
C:0248A D02F         rcall L633
C:0248C 3025         cpi r18, 5
C:0248E F2B8         brcs L630
C:02490 95A8         wdr
C:02492 9310         sts 0x640, r17
C:02494 0640
C:02496 E20D         ldi r16, 45
C:02498 9300         sts 0x641, r16
C:0249A 0641
C:0249C E000         ldi r16, 0
C:0249E 9300         sts 0x4BC, r16
C:024A0 04BC
C:024A2 D0C1         rcall L655
C:024A4 9100         lds r16, 0x641
C:024A6 0641
C:024A8 D0BA         rcall L653
C:024AA EDE7         ldi r30, 215
C:024AC E0F4         ldi r31, 4
C:024AE D00A         rcall L632
C:024B0 E5E6         ldi r30, 86
C:024B2 E0F6         ldi r31, 6
C:024B4 D007         rcall L632
C:024B6 8B12         std Z+18, r17
C:024B8 8B13         std Z+19, r17
C:024BA E0E4         ldi r30, 4
C:024BC 940C         jmp L1516
C:024BE 28AA
C:024C0 01AB L631:   movw r21:r20, r23:r22
C:024C2 C091         rjmp L648
C:024C4 8310 L632:   st Z, r17
C:024C6 8311         std Z+1, r17
C:024C8 8312         std Z+2, r17
C:024CA 8313         std Z+3, r17
C:024CC 8314         std Z+4, r17
C:024CE 8315         std Z+5, r17
C:024D0 8316         std Z+6, r17
C:024D2 8317         std Z+7, r17
C:024D4 8710         std Z+8, r17
C:024D6 8711         std Z+9, r17
C:024D8 8712         std Z+10, r17
C:024DA 8713         std Z+11, r17
C:024DC 8714         std Z+12, r17
C:024DE 8715         std Z+13, r17
C:024E0 8716         std Z+14, r17
C:024E2 8717         std Z+15, r17
C:024E4 8B10         std Z+16, r17
C:024E6 8B11         std Z+17, r17
C:024E8 9508         ret



C:024EA 1D51 L633:   adc r21, r1
C:024EC D128         rcall L672
C:024EE 9523         inc r18
C:024F0 9508         ret



C:024F2 E020 L634:   ldi r18, 0
C:024F4 018C         movw r17:r16, r25:r24
C:024F6 940E         call L212
C:024F8 05E6
C:024FA 9601         adiw r25:r24, 1
C:024FC 9508         ret



; Reset-cause statistics: reads MCUSR and increments per-cause counters
; (EEPROM-backed) for watchdog / brownout / external reset.
C:024FE E5E6 L635:   ldi r30, 86
C:02500 E0F6         ldi r31, 6
C:02502 B704         in r16, 0x34 ; MCUSR
C:02504 FF03         sbrs r16, 3
C:02506 C009         rjmp L636
C:02508 D155         rcall L681
C:0250A B704         in r16, 0x34 ; MCUSR
C:0250C 7F07         andi r16, 247
C:0250E D02E         rcall L640
C:02510 8502         ldd r16, Z+10
C:02512 8513         ldd r17, Z+11
C:02514 E051         ldi r21, 1
C:02516 EA43         ldi r20, 163
C:02518 D112         rcall L672
C:0251A B704 L636:   in r16, 0x34 ; MCUSR
C:0251C FF02         sbrs r16, 2
C:0251E C009         rjmp L637
C:02520 D143         rcall L680
C:02522 B704         in r16, 0x34 ; MCUSR
C:02524 7F0B         andi r16, 251
C:02526 D022         rcall L640
C:02528 8504         ldd r16, Z+12
C:0252A 8515         ldd r17, Z+13
C:0252C E051         ldi r21, 1
C:0252E EA45         ldi r20, 165
C:02530 D106         rcall L672
C:02532 B704 L637:   in r16, 0x34 ; MCUSR
C:02534 FF01         sbrs r16, 1
C:02536 C009         rjmp L638
C:02538 D131         rcall L679
C:0253A B704         in r16, 0x34 ; MCUSR
C:0253C 7F0D         andi r16, 253
C:0253E D016         rcall L640
C:02540 8506         ldd r16, Z+14
C:02542 8517         ldd r17, Z+15
C:02544 E051         ldi r21, 1
C:02546 EA47         ldi r20, 167
C:02548 D0FA         rcall L672
C:0254A B704 L638:   in r16, 0x34 ; MCUSR
C:0254C FF00         sbrs r16, 0
C:0254E C00D         rjmp L639
C:02550 8900         ldd r16, Z+16
C:02552 8911         ldd r17, Z+17
C:02554 D0F1         rcall Fwinc
C:02556 8B00         std Z+16, r16
C:02558 8B11         std Z+17, r17
C:0255A B704         in r16, 0x34 ; MCUSR
C:0255C 7F0E         andi r16, 254
C:0255E D006         rcall L640
C:02560 8900         ldd r16, Z+16
C:02562 8911         ldd r17, Z+17
C:02564 EA49         ldi r20, 169
C:02566 E051         ldi r21, 1
C:02568 D0EA         rcall L672
C:0256A 9508 L639:   ret



C:0256C BF04 L640:   out 0x34, r16 ; MCUSR
C:0256E 94F8 L641:   cli
C:02570 9508         ret



; Charge enable/disable helper (relay/FET control) [Unverified]
C:02572 D002 L642:   rcall L643
C:02574 D03F         rcall L650
C:02576 C05C         rjmp L657
C:02578 2F3B L643:   mov r19, r27
C:0257A 2E2A         mov r2, r26
C:0257C E060         ldi r22, 0
C:0257E E002 L644:   ldi r16, 2
C:02580 9F60         mul r22, r16
C:02582 2D20         mov r18, r0
C:02584 E0AA         ldi r26, 10
C:02586 E0B4         ldi r27, 4
C:02588 0DA0         add r26, r0
C:0258A 1DB1         adc r27, r1
C:0258C 910D         ld r16, X+
C:0258E 911C         ld r17, X
C:02590 9711         sbiw r27:r26, 1
C:02592 D02B         rcall L649
C:02594 8140         ld r20, Z
C:02596 8151         ldd r21, Z+1
C:02598 1740         cp r20, r16
C:0259A 0751         cpc r21, r17
C:0259C F430         brcc L645
C:0259E 8300         st Z, r16
C:025A0 8311         std Z+1, r17
C:025A2 94F8         cli
C:025A4 8100         ld r16, Z
C:025A6 D01B         rcall L647
C:025A8 9478         sei
C:025AA 910D L645:   ld r16, X+
C:025AC 911C         ld r17, X
C:025AE EFE4         ldi r30, 244
C:025B0 E0F5         ldi r31, 5
C:025B2 0FE2         add r30, r18
C:025B4 1DF1         adc r31, r1
C:025B6 8944         ldd r20, Z+20
C:025B8 8955         ldd r21, Z+21
C:025BA 1704         cp r16, r20
C:025BC 0715         cpc r17, r21
C:025BE F448         brcc L646
C:025C0 8B04         std Z+20, r16
C:025C2 8B15         std Z+21, r17
C:025C4 94F8         cli
C:025C6 8904         ldd r16, Z+20
C:025C8 E44B         ldi r20, 75
C:025CA E051         ldi r21, 1
C:025CC 0F42         add r20, r18
C:025CE 1D51         adc r21, r1
C:025D0 D0B6         rcall L672
C:025D2 9563 L646:   inc r22
C:025D4 306A         cpi r22, 10
C:025D6 F298         brcs L644
C:025D8 2DA2         mov r26, r2
C:025DA 2FB3         mov r27, r19
C:025DC 9508         ret



C:025DE E347 L647:   ldi r20, 55
C:025E0 E051         ldi r21, 1
C:025E2 0D40         add r20, r0
C:025E4 1D51         adc r21, r1
C:025E6 940C L648:   jmp Feew2
C:025E8 2560
C:025EA EFE4 L649:   ldi r30, 244
C:025EC E0F5         ldi r31, 5
C:025EE 0DE0         add r30, r0
C:025F0 1DF1         adc r31, r1
C:025F2 9508         ret



C:025F4 E4E0 L650:   ldi r30, 64
C:025F6 E0F6         ldi r31, 6
C:025F8 8100         ld r16, Z
C:025FA 9110         lds r17, 0x499
C:025FC 0499
C:025FE 1701         cp r16, r17
C:02600 F42C         brge L651
C:02602 9100         lds r16, 0x499
C:02604 0499
C:02606 8300         st Z, r16
C:02608 D00E         rcall L655
C:0260A 9478         sei
C:0260C 9100 L651:   lds r16, 0x499
C:0260E 0499
C:02610 8111         ldd r17, Z+1
C:02612 1701         cp r16, r17
C:02614 F41C         brge L652
C:02616 8301         std Z+1, r16
C:02618 94F8         cli
C:0261A D001         rcall L653
C:0261C 9508 L652:   ret



C:0261E E844 L653:   ldi r20, 132
C:02620 D004         rcall L656
C:02622 9478 L654:   sei
C:02624 9508         ret



C:02626 94F8 L655:   cli
C:02628 E843         ldi r20, 131
C:0262A E051 L656:   ldi r21, 1
C:0262C 940C         jmp Feew1
C:0262E 255C
C:02630 01BD L657:   movw r23:r22, r27:r26
C:02632 E5E0         ldi r30, 80
C:02634 E0F6         ldi r31, 6
C:02636 D020         rcall Fzw16
C:02638 E2A5         ldi r26, 37
C:0263A E0B4         ldi r27, 4
C:0263C 912D         ld r18, X+
C:0263E 913C         ld r19, X
C:02640 D0EF         rcall L690
C:02642 F440         brcc L658
C:02644 9100         lds r16, 0x425
C:02646 0425
C:02648 2F13         mov r17, r19
C:0264A 8300         st Z, r16
C:0264C 8331         std Z+1, r19
C:0264E 94F8         cli
C:02650 E943         ldi r20, 147
C:02652 D031         rcall L664
C:02654 8104 L658:   ldd r16, Z+4
C:02656 8115         ldd r17, Z+5
C:02658 E2AB         ldi r26, 43
C:0265A E0B4         ldi r27, 4
C:0265C 912D         ld r18, X+
C:0265E 913C         ld r19, X
C:02660 D0DF         rcall L690
C:02662 F440         brcc L659
C:02664 9100         lds r16, 0x42B
C:02666 042B
C:02668 2F13         mov r17, r19
C:0266A 8304         std Z+4, r16
C:0266C 8335         std Z+5, r19
C:0266E 94F8         cli
C:02670 E947         ldi r20, 151
C:02672 D021         rcall L664
C:02674 01DB L659:   movw r27:r26, r23:r22
C:02676 9508         ret


; load word from Z pointer to r17:r16
C:02678 8100 Fzw16:  ld r16, Z
C:0267A 8111         ldd r17, Z+1
C:0267C 9508         ret



; Cell balancing: initialize/load the balancing timers (EEPROM 103..111)
; [Unverified]
C:0267E E5E0 L661:   ldi r30, 80
C:02680 E0F6         ldi r31, 6
C:02682 8102         ldd r16, Z+2
C:02684 8113         ldd r17, Z+3
C:02686 E2E7         ldi r30, 39
C:02688 E0F4         ldi r31, 4
C:0268A D0C8         rcall L689
C:0268C F440         brcc L662
C:0268E 0189         movw r17:r16, r19:r18
C:02690 E5E0         ldi r30, 80
C:02692 E0F6         ldi r31, 6
C:02694 8322         std Z+2, r18
C:02696 8333         std Z+3, r19
C:02698 94F8         cli
C:0269A E945         ldi r20, 149
C:0269C D00C         rcall L664
C:0269E 9508 L662:   ret



; Cell balancing timer update; persists via EEPROM (137..145) [Unverified]
C:026A0 D00C L663:   rcall L665
C:026A2 D04F         rcall L673
C:026A4 E5E6         ldi r30, 86
C:026A6 E0F6         ldi r31, 6
C:026A8 8902         ldd r16, Z+18
C:026AA 8913         ldd r17, Z+19
C:026AC D045         rcall Fwinc
C:026AE 8B02         std Z+18, r16
C:026B0 8B13         std Z+19, r17
C:026B2 94F8         cli
C:026B4 EA4B         ldi r20, 171
C:026B6 E051 L664:   ldi r21, 1
C:026B8 C042         rjmp L672
; Balancing helper (pointer setup) [Unverified]
C:026BA 01BD L665:   movw r23:r22, r27:r26
C:026BC E051         ldi r21, 1
C:026BE EFA4         ldi r26, 244
C:026C0 E0B5         ldi r27, 5
C:026C2 01FD         movw r31:r30, r27:r26
C:026C4 A506         ldd r16, Z+46
C:026C6 A517         ldd r17, Z+47
C:026C8 D0A7         rcall L688
C:026CA 01FD         movw r31:r30, r27:r26
C:026CC F440         brcc L666
C:026CE AD00         ldd r16, Z+56
C:026D0 AD11         ldd r17, Z+57
C:026D2 D032         rcall Fwinc
C:026D4 AF00         std Z+56, r16
C:026D6 AF11         std Z+57, r17
C:026D8 94F8         cli
C:026DA E64F         ldi r20, 111
C:026DC C02B         rjmp L670
C:026DE A504 L666:   ldd r16, Z+44
C:026E0 A515         ldd r17, Z+45
C:026E2 D09E         rcall L690
C:026E4 F440         brcc L667
C:026E6 A906         ldd r16, Z+54
C:026E8 A917         ldd r17, Z+55
C:026EA D026         rcall Fwinc
C:026EC AB06         std Z+54, r16
C:026EE AB17         std Z+55, r17
C:026F0 94F8         cli
C:026F2 E64D         ldi r20, 109
C:026F4 C01F         rjmp L670
C:026F6 A502 L667:   ldd r16, Z+42
C:026F8 A513         ldd r17, Z+43
C:026FA D092         rcall L690
C:026FC F440         brcc L668
C:026FE A904         ldd r16, Z+52
C:02700 A915         ldd r17, Z+53
C:02702 D01A         rcall Fwinc
C:02704 AB04         std Z+52, r16
C:02706 AB15         std Z+53, r17
C:02708 94F8         cli
C:0270A E64B         ldi r20, 107
C:0270C C013         rjmp L670
C:0270E A500 L668:   ldd r16, Z+40
C:02710 A511         ldd r17, Z+41
C:02712 D086         rcall L690
C:02714 F440         brcc L669
C:02716 A902         ldd r16, Z+50
C:02718 A913         ldd r17, Z+51
C:0271A D00E         rcall Fwinc
C:0271C AB02         std Z+50, r16
C:0271E AB13         std Z+51, r17
C:02720 94F8         cli
C:02722 E649         ldi r20, 105
C:02724 C007         rjmp L670
C:02726 A900 L669:   ldd r16, Z+48
C:02728 A911         ldd r17, Z+49
C:0272A D006         rcall Fwinc
C:0272C AB00         std Z+48, r16
C:0272E AB11         std Z+49, r17
C:02730 94F8         cli
C:02732 E647         ldi r20, 103
C:02734 D004 L670:   rcall L672
C:02736 CF9E         rjmp L659

; Increment word.
C:02738 5F0F Fwinc:  subi r16, 255
C:0273A 4F1F         sbci r17, 255
C:0273C 9508         ret



C:0273E DF53 L672:   rcall L648
C:02740 CF70         rjmp L654
; Balancing timer decrement/persist step [Unverified]
C:02742 E051 L673:   ldi r21, 1
C:02744 E4E0         ldi r30, 64
C:02746 E0F6         ldi r31, 6
C:02748 8105         ldd r16, Z+5
C:0274A 9110         lds r17, 0x499
C:0274C 0499
C:0274E 1701         cp r16, r17
C:02750 F424         brge L674
C:02752 D024         rcall L679
C:02754 94F8         cli
C:02756 E941         ldi r20, 145
C:02758 C006         rjmp L675
C:0275A 8104 L674:   ldd r16, Z+4
C:0275C 1701         cp r16, r17
C:0275E F424         brge L676
C:02760 D023         rcall L680
C:02762 94F8         cli
C:02764 E84F         ldi r20, 143
C:02766 CFEB L675:   rjmp L672
C:02768 8103 L676:   ldd r16, Z+3
C:0276A 1701         cp r16, r17
C:0276C F424         brge L677
C:0276E D022         rcall L681
C:02770 94F8         cli
C:02772 E84D         ldi r20, 141
C:02774 CFF8         rjmp L675
C:02776 8102 L677:   ldd r16, Z+2
C:02778 1701         cp r16, r17
C:0277A F444         brge L678
C:0277C 8500         ldd r16, Z+8
C:0277E 8511         ldd r17, Z+9
C:02780 DFDB         rcall Fwinc
C:02782 8700         std Z+8, r16
C:02784 8711         std Z+9, r17
C:02786 94F8         cli
C:02788 E84B         ldi r20, 139
C:0278A CFED         rjmp L675
C:0278C 8106 L678:   ldd r16, Z+6
C:0278E 8117         ldd r17, Z+7
C:02790 DFD3         rcall Fwinc
C:02792 8306         std Z+6, r16
C:02794 8317         std Z+7, r17
C:02796 94F8         cli
C:02798 E849         ldi r20, 137
C:0279A CFE5         rjmp L675
; Load a balancing-related word from the EEPROM mirror at Z+14.
C:0279C 8506 L679:   ldd r16, Z+14
C:0279E 8517         ldd r17, Z+15
C:027A0 DFCB         rcall Fwinc
C:027A2 8706         std Z+14, r16
C:027A4 8717         std Z+15, r17
C:027A6 9508         ret



; Load a balancing-related word from the EEPROM mirror at Z+12.
C:027A8 8504 L680:   ldd r16, Z+12
C:027AA 8515         ldd r17, Z+13
C:027AC DFC5         rcall Fwinc
C:027AE 8704         std Z+12, r16
C:027B0 8715         std Z+13, r17
C:027B2 9508         ret



; Load a balancing-related word from the EEPROM mirror at Z+10.
C:027B4 8502 L681:   ldd r16, Z+10
C:027B6 8513         ldd r17, Z+11
C:027B8 DFBF         rcall Fwinc
C:027BA 8702         std Z+10, r16
C:027BC 8713         std Z+11, r17
C:027BE 9508         ret



; Balancing decision: cascaded comparison of cell voltages against thresholds
; starting at Z = 0x634 (helpers L688..L692); enables/disables the balancing
; outputs accordingly. [Unverified: exact cell mapping]
C:027C0 E3E4 L682:   ldi r30, 52            ; Z = 0x634
C:027C2 E0F6         ldi r31, 6
C:027C4 DF59         rcall Fzw16
C:027C6 D028         rcall L688             ; load 0x420 to r19:r18
C:027C8 F428         brcc L683              ; if ... {
C:027CA E3EE         ldi r30, 62
C:027CC E0F6         ldi r31, 6
C:027CE D02E         rcall L692
C:027D0 E841         ldi r20, 129
C:027D2 C008         rjmp L684              ; }
C:027D4 E3E2 L683:   ldi r30, 50            ; else {
C:027D6 E0F6         ldi r31, 6
C:027D8 D026         rcall L691
C:027DA F428         brcc L685              ;   if ... {
C:027DC E3EC         ldi r30, 60
C:027DE E0F6         ldi r31, 6
C:027E0 D025         rcall L692
C:027E2 E74F         ldi r20, 127
C:027E4 CF68 L684:   rjmp L664
C:027E6 E3E0 L685:   ldi r30, 48            ;   } else {
C:027E8 E0F6         ldi r31, 6
C:027EA D01D         rcall L691
C:027EC F428         brcc L686
C:027EE E3EA         ldi r30, 58
C:027F0 E0F6         ldi r31, 6
C:027F2 D01C         rcall L692
C:027F4 E74D         ldi r20, 125
C:027F6 CFF6         rjmp L684              ;  }




C:027F8 EFE4 L686:   ldi r30, 244
C:027FA E0F5         ldi r31, 5
C:027FC AD02         ldd r16, Z+58
C:027FE AD13         ldd r17, Z+59
C:02800 D00F         rcall L690
C:02802 F428         brcc L687
C:02804 E3E8         ldi r30, 56
C:02806 E0F6         ldi r31, 6
C:02808 D011         rcall L692
C:0280A E74B         ldi r20, 123
C:0280C CFEB         rjmp L684
C:0280E E3E6 L687:   ldi r30, 54
C:02810 E0F6         ldi r31, 6
C:02812 D00C         rcall L692
C:02814 E749         ldi r20, 121
C:02816 CFE6         rjmp L684


; Load SRAM word at 0x420 to r19:r18
C:02818 E2E0 L688:   ldi r30, 32 ; Z = 0x420
C:0281A E0F4         ldi r31, 4
C:0281C 8120 L689:   ld r18, Z
C:0281E 8131         ldd r19, Z+1

; called 6x, jumped to 1x (just below)
C:02820 1702 L690:   cp r16, r18
C:02822 0713         cpc r17, r19
C:02824 9508         ret


; Compare word at Z with r:19:r18 (SREG:C set, if word(Z) <= r:19:r18)
C:02826 8100 L691:   ld r16, Z
C:02828 8111         ldd r17, Z+1
C:0282A CFFA         rjmp L690


; Always called, never jumped to. All calls quite close to each other after L682
C:0282C 8100 L692:   ld r16, Z
C:0282E 8111         ldd r17, Z+1
C:02830 DF83         rcall Fwinc
C:02832 8300         st Z, r16
C:02834 8311         std Z+1, r17
C:02836 CE9B         rjmp L641 ; clear global interrupt and return



; Main init, called once from Lreset.
; Reads EEPROM 0x4C/0x4D (clock calibration, see note below), runs peripheral
; init (L269), sleep setup (Fsslp), watchdog config (L1270, ~1 s), BQ77
; EEPROM write handshake (L1304), EEPROM defaults (L375), config processing
; (L393), reset-cause stats (L635) and the initial SoC level (L545); copies
; 0x69D -> 0x6EA, checks 0x69F, then enables interrupts and falls into the
; main loop L697.
C:02838 E44C L693:   ldi r20, 76
C:0283A D048         rcall Feerb2
C:0283C 9300         sts 0x74F, r16
C:0283E 074F
C:02840 3001         cpi r16, 1
C:02842 F419         brne L694
C:02844 E44D         ldi r20, 77
C:02846 D042         rcall Feerb2
C:02848 C001         rjmp L695
C:0284A E000 L694:   ldi r16, 0
; EEPROM:4C and 4D are clock calibration [Unverified AI]
C:0284C 9300 L695:   sts 0x74D, r16 ; r16 holds EEPROM:4D if EEPROM:4C is 1, else 0.
C:0284E 074D
C:02850 9100         lds r16, 0x74D
C:02852 074D
C:02854 9300         sts 0x66, r16
C:02856 0066
C:02858 940E         call L269
C:0285A 06BA
C:0285C 940E         call Fsslp ; setup sleep mode
C:0285E 1A04
C:02860 E006         ldi r16, 6
C:02862 940E         call L1270
C:02864 2347
C:02866 940E         call L1304
C:02868 245C
C:0286A 940E         call L375
C:0286C 0A3F
C:0286E 940E         call L393
C:02870 0BE6
C:02872 940E         call L635
C:02874 127F
C:02876 940E         call L545
C:02878 101A
C:0287A 9100         lds r16, 0x69D
C:0287C 069D
C:0287E 9300         sts 0x6EA, r16
C:02880 06EA
C:02882 9100         lds r16, 0x69F
C:02884 069F
C:02886 2300         tst r16
C:02888 F029         breq L696
C:0288A EBED         ldi r30, 189
C:0288C E0F4         ldi r31, 4
C:0288E 8100         ld r16, Z
C:02890 6004         ori r16, 4
C:02892 8300         st Z, r16
C:02894 9478 L696:   sei
; Main loop: polls the 10 ms flag (0x6EC bit 0, set by the Timer0 ISR Lit0)
; and calls F10ms; also polls the UART command-ready flag 0x6F0 and dispatches
; to the command handler L77. Everything else happens in ISRs.
C:02896 EEEC L697:   ldi r30, 236 ; Z = 0x6EC (10ms flag)
C:02898 E0F6         ldi r31, 6
C:0289A 8100         ld r16, Z
C:0289C FF00         sbrs r16, 0
C:0289E C005         rjmp L698
; do this if 10ms have passed
C:028A0 7F0E         andi r16, 254 ; reset
C:028A2 8300         st Z, r16
C:028A4 95A8         wdr
C:028A6 940E         call F10ms
C:028A8 1F69
C:028AA 9100 L698:   lds r16, 0x779
C:028AC 0779
C:028AE 2300         tst r16
C:028B0 F791         brne L697
C:028B2 9100         lds r16, 0x6F0
C:028B4 06F0
C:028B6 3001         cpi r16, 1
C:028B8 F771         brne L697
C:028BA E001         ldi r16, 1
C:028BC 9300         sts 0x77C, r16
C:028BE 077C
C:028C0 E000         ldi r16, 0
C:028C2 9300         sts 0x6F0, r16
C:028C4 06F0
C:028C6 940E         call L77
C:028C8 02B1
C:028CA CFE5         rjmp L697



; Load from 2nd EEPROM block
; Address part in r20 stays as is.
C:028CC E052 Feerb2: ldi r21, 2
C:028CE 940C         jmp Feer1 ; returns
C:028D0 2542



; NTC temperature measurement, every 10 ms from F10ms.
; Activates the sensor (PORTC bit 1), converts ADC channel 0 (ADMUX = 64, PC0)
; and translates the reading via the 6-entry lookup/interpolation table at
; 0x53F (L703). Output: temperature in 0x499.
C:028D2 9841 L700:   cbi 0x08, 1 ; Temperature sensor: activate
C:028D4 E10A         ldi r16, 26
C:028D6 950A L701:   dec r16
C:028D8 F7F1         brne L701
C:028DA C000         rjmp L702
C:028DC E400 L702:   ldi r16, 64
C:028DE D0E7         rcall L733
C:028E0 9A41         sbi 0x08, 1 ; Temperature sensor: deactivate
C:028E2 D003         rcall L703
C:028E4 9300         sts 0x499, r16
C:028E6 0499
C:028E8 9508         ret



; Temperature lookup/interpolation step using the table at 0x53F [Unverified]
C:028EA 940E L703:   call L1502
C:028EC 288F
C:028EE 01A8         movw r21:r20, r17:r16
C:028F0 E3AF         ldi r26, 63
C:028F2 E0B5         ldi r27, 5
C:028F4 916D         ld r22, X+
C:028F6 917C         ld r23, X
C:028F8 9711         sbiw r27:r26, 1
C:028FA 1760         cp r22, r16
C:028FC 0771         cpc r23, r17
C:028FE F010         brcs L704
C:02900 E010         ldi r17, 0
C:02902 C01B         rjmp L709
C:02904 01FD L704:   movw r31:r30, r27:r26
C:02906 8562         ldd r22, Z+10
C:02908 8573         ldd r23, Z+11
C:0290A 1746         cp r20, r22
C:0290C 0757         cpc r21, r23
C:0290E F010         brcs L705
C:02910 E015         ldi r17, 5
C:02912 C013         rjmp L709
C:02914 E001 L705:   ldi r16, 1
C:02916 E032 L706:   ldi r19, 2
C:02918 9F03         mul r16, r19
C:0291A 01FD         movw r31:r30, r27:r26
C:0291C D0C0         rcall L730
C:0291E 8160         ld r22, Z
C:02920 8171         ldd r23, Z+1
C:02922 1746         cp r20, r22
C:02924 0757         cpc r21, r23
C:02926 F420         brcc L707
C:02928 2F10         mov r17, r16
C:0292A 951A         dec r17
C:0292C 2F20         mov r18, r16
C:0292E C003         rjmp L708
C:02930 9503 L707:   inc r16
C:02932 3006         cpi r16, 6
C:02934 F380         brcs L706
C:02936 1712 L708:   cp r17, r18
C:02938 F431         brne L710
C:0293A E002 L709:   ldi r16, 2
C:0293C 9F10         mul r17, r16
C:0293E 0DA0         add r26, r0
C:02940 1DB1         adc r27, r1
C:02942 D02F         rcall L713
C:02944 C026         rjmp L711
C:02946 9F13 L710:   mul r17, r19
C:02948 0140         movw r9:r8, r1:r0
C:0294A 01CD         movw r25:r24, r27:r26
C:0294C 0D80         add r24, r0
C:0294E 1D91         adc r25, r1
C:02950 9F23         mul r18, r19
C:02952 0160         movw r13:r12, r1:r0
C:02954 018A         movw r17:r16, r21:r20
C:02956 D09F         rcall L728
C:02958 D2C2         rcall L806
C:0295A 01FC         movw r31:r30, r25:r24
C:0295C D121         rcall L745
C:0295E D01D         rcall L712
C:02960 D093         rcall L726
C:02962 D2BD         rcall L806
C:02964 01FD         movw r31:r30, r27:r26
C:02966 0DEC         add r30, r12
C:02968 1DFD         adc r31, r13
C:0296A D11A         rcall L745
C:0296C 01FC         movw r31:r30, r25:r24
C:0296E D08E         rcall L727
C:02970 D014         rcall L712
C:02972 D081         rcall L722
C:02974 D2B4         rcall L806
C:02976 01FD         movw r31:r30, r27:r26
C:02978 0DE8         add r30, r8
C:0297A 1DF9         adc r31, r9
C:0297C D013         rcall L714
C:0297E D09E         rcall L735
C:02980 01A2         movw r21:r20, r5:r4
C:02982 01B3         movw r23:r22, r7:r6
C:02984 D097         rcall L734
C:02986 0DAC         add r26, r12
C:02988 1DBD         adc r27, r13
C:0298A D00B         rcall L713
C:0298C 01A2         movw r21:r20, r5:r4
C:0298E 01B3         movw r23:r22, r7:r6
C:02990 D076         rcall L724
C:02992 D073 L711:   rcall L723
C:02994 E0EE         ldi r30, 14
C:02996 940C         jmp L1510
C:02998 28A0
C:0299A D2DB L712:   rcall L819
C:0299C 0182         movw r17:r16, r5:r4
C:0299E 0193         movw r19:r18, r7:r6
C:029A0 9508         ret



C:029A2 01FD L713:   movw r31:r30, r27:r26
C:029A4 8504 L714:   ldd r16, Z+12
C:029A6 8515         ldd r17, Z+13
C:029A8 C29D         rjmp L807
; Gas gauge / coulomb counter, every 10 ms from F10ms.
; Integrates the current measurement (ADC6 area, see L774) with 32-bit float
; arithmetic, maintains a rolling 10-sample array and compares the remaining
; capacity against constants (~0x477DE8xx / 0x47C61998) to update the SoC used
; by L545/L564. [Unverified: exact capacity values and formula]
C:029AA 940E L715:   call L1504
C:029AC 2891
C:029AE EC06         ldi r16, 198
C:029B0 D07E         rcall L733
C:029B2 3002         cpi r16, 2
C:029B4 E020         ldi r18, 0
C:029B6 0712         cpc r17, r18
C:029B8 F0F8         brcs L716
C:029BA E030         ldi r19, 0
C:029BC D06E         rcall L729
C:029BE D057         rcall L721
C:029C0 D0EF         rcall L745
C:029C2 D070         rcall L731
C:029C4 D061         rcall L726
C:029C6 D053         rcall L721
C:029C8 D278         rcall L801
C:029CA D060         rcall L727
C:029CC D06B         rcall L731
C:029CE D053         rcall L722
C:029D0 D04E         rcall L721
C:029D2 8104         ldd r16, Z+4
C:029D4 8115         ldd r17, Z+5
C:029D6 D05F         rcall L728
C:029D8 D071         rcall L735
C:029DA D28E         rcall L809
C:029DC D06B         rcall L734
C:029DE EBE8         ldi r30, 184
C:029E0 E0F5         ldi r31, 5
C:029E2 D0D3         rcall L741
C:029E4 D058         rcall L728
C:029E6 D288         rcall L809
C:029E8 D04A         rcall L724
C:029EA D0D7         rcall L744
C:029EC E040         ldi r20, 0
C:029EE E050         ldi r21, 0
C:029F0 D0D1         rcall L743
C:029F2 940E         call L1475
C:029F4 281F
C:029F6 F410         brcc L717
C:029F8 D0FC L716:   rcall L755
C:029FA C00B         rjmp L718
C:029FC E041 L717:   ldi r20, 1
C:029FE EE58         ldi r21, 232
C:02A00 E76D         ldi r22, 125
C:02A02 E477         ldi r23, 71
C:02A04 940E         call L1482
C:02A06 2837
C:02A08 F420         brcc L718
C:02A0A E080         ldi r24, 0
C:02A0C EE98         ldi r25, 232
C:02A0E E7AD         ldi r26, 125
C:02A10 E4B7         ldi r27, 71
C:02A12 D04A L718:   rcall L732
C:02A14 D032         rcall L723
C:02A16 E225         ldi r18, 37
C:02A18 2E42         mov r4, r18
C:02A1A E024         ldi r18, 4
C:02A1C 2E52         mov r5, r18
C:02A1E D25C         rcall L805
C:02A20 8304         std Z+4, r16
C:02A22 8315         std Z+5, r17
C:02A24 8D24         ldd r18, Z+28
C:02A26 9523         inc r18
C:02A28 8F24         std Z+28, r18
C:02A2A 302A         cpi r18, 10
C:02A2C F010         brcs L719
C:02A2E E020         ldi r18, 0
C:02A30 8F24         std Z+28, r18
C:02A32 8D24 L719:   ldd r18, Z+28
C:02A34 E032         ldi r19, 2
C:02A36 9F23         mul r18, r19
C:02A38 D032         rcall L730
C:02A3A 8700         std Z+8, r16
C:02A3C 8711         std Z+9, r17
C:02A3E 01F2         movw r31:r30, r5:r4
C:02A40 8500         ldd r16, Z+8
C:02A42 8511         ldd r17, Z+9
C:02A44 D028         rcall L728
C:02A46 D0A9         rcall L744
C:02A48 2466         clr r6
C:02A4A 9463         inc r6
C:02A4C E002 L720:   ldi r16, 2
C:02A4E 9E60         mul r6, r16
C:02A50 01F2         movw r31:r30, r5:r4
C:02A52 D025         rcall L730
C:02A54 8500         ldd r16, Z+8
C:02A56 8511         ldd r17, Z+9
C:02A58 D24B         rcall L808
C:02A5A 9463         inc r6
C:02A5C E00A         ldi r16, 10
C:02A5E 1660         cp r6, r16
C:02A60 F3A8         brcs L720
C:02A62 D232         rcall L804
C:02A64 8302         std Z+2, r16
C:02A66 8313         std Z+3, r17
C:02A68 E0EC         ldi r30, 12
C:02A6A 940C         jmp L1512
C:02A6C 28A2
C:02A6E D095 L721:   rcall L744
C:02A70 EBE8         ldi r30, 184
C:02A72 E0F5         ldi r31, 5
C:02A74 9508         ret



C:02A76 940C L722:   jmp L1455
C:02A78 2796
C:02A7A 940C L723:   jmp L1403
C:02A7C 266A
C:02A7E D262 L724:   rcall L817
C:02A80 01A4         movw r21:r20, r9:r8
C:02A82 01B5         movw r23:r22, r11:r10
C:02A84 940C L725:   jmp L1420
C:02A86 26BC
C:02A88 940C L726:   jmp L1428
C:02A8A 2700
C:02A8C 8120 L727:   ld r18, Z
C:02A8E 8131         ldd r19, Z+1
C:02A90 1B02         sub r16, r18
C:02A92 0B13         sbc r17, r19
C:02A94 9508         ret



C:02A96 E020 L728:   ldi r18, 0
C:02A98 E030         ldi r19, 0
C:02A9A 940C L729:   jmp L1401
C:02A9C 265E
C:02A9E 0DE0 L730:   add r30, r0
C:02AA0 1DF1         adc r31, r1
C:02AA2 9508         ret



C:02AA4 DFF8 L731:   rcall L728
C:02AA6 D256         rcall L820
C:02AA8 018C L732:   movw r17:r16, r25:r24
C:02AAA 019D         movw r19:r18, r27:r26
C:02AAC 9508         ret



C:02AAE D094 L733:   rcall Padmx
C:02AB0 940C         jmp Fadcr
C:02AB2 0043
C:02AB4 D249 L734:   rcall L818
C:02AB6 01A4         movw r21:r20, r9:r8
C:02AB8 01B5         movw r23:r22, r11:r10
C:02ABA D244         rcall L817
C:02ABC 0148 L735:   movw r9:r8, r17:r16
C:02ABE 0159         movw r11:r10, r19:r18
C:02AC0 9508         ret



; Motor current averaging over ADC6 (ADMUX = 198) [Unverified]
C:02AC2 D0E3 L736:   rcall L771
C:02AC4 D096         rcall L755
C:02AC6 EC06         ldi r16, 198
C:02AC8 D0C4 L737:   rcall L764
C:02ACA C0DD         rjmp L770
C:02ACC 940E L738:   call L1503
C:02ACE 2890
C:02AD0 2EC2         mov r12, r18
C:02AD2 E024         ldi r18, 4
C:02AD4 9EC2         mul r12, r18
C:02AD6 EC28         ldi r18, 200
C:02AD8 2E82         mov r8, r18
C:02ADA E025         ldi r18, 5
C:02ADC 2E92         mov r9, r18
C:02ADE 0C80         add r8, r0
C:02AE0 1C91         adc r9, r1
C:02AE2 01F4         movw r31:r30, r9:r8
C:02AE4 D1E7         rcall L800
C:02AE6 E0A0         ldi r26, 0
C:02AE8 EFE0         ldi r30, 240
C:02AEA E0F5         ldi r31, 5
C:02AEC 8040         ld r4, Z
C:02AEE 8051         ldd r5, Z+1
C:02AF0 2466         clr r6
C:02AF2 D04E         rcall L742
C:02AF4 1944         sub r20, r4
C:02AF6 0955         sbc r21, r5
C:02AF8 4060         sbci r22, 0
C:02AFA 4070         sbci r23, 0
C:02AFC E020         ldi r18, 0
C:02AFE E030         ldi r19, 0
C:02B00 1B08         sub r16, r24
C:02B02 0B19         sbc r17, r25
C:02B04 4020         sbci r18, 0
C:02B06 4030         sbci r19, 0
C:02B08 940E         call Fu32m
C:02B0A 25A6
C:02B0C 01F4         movw r31:r30, r9:r8
C:02B0E D040         rcall L742
C:02B10 1B48         sub r20, r24
C:02B12 0B59         sbc r21, r25
C:02B14 4060         sbci r22, 0
C:02B16 4070         sbci r23, 0
C:02B18 940E         call L1380
C:02B1A 25F1
C:02B1C 0D04         add r16, r4
C:02B1E 1D15         adc r17, r5
C:02B20 1F2A         adc r18, r26
C:02B22 1F3A         adc r19, r26
C:02B24 D03A         rcall L744
C:02B26 D1D8         rcall L805
C:02B28 D033         rcall L742
C:02B2A D02F         rcall L741
C:02B2C E020         ldi r18, 0
C:02B2E E030         ldi r19, 0
C:02B30 0F40         add r20, r16
C:02B32 1F51         adc r21, r17
C:02B34 1F62         adc r22, r18
C:02B36 D034         rcall L745
C:02B38 1B40         sub r20, r16
C:02B3A 0B51         sbc r21, r17
C:02B3C 4060         sbci r22, 0
C:02B3E 4070         sbci r23, 0
C:02B40 27FF         clr r31
C:02B42 2DEC         mov r30, r12
C:02B44 57E5         subi r30, 117
C:02B46 4FF9         sbci r31, 249
C:02B48 8100         ld r16, Z
C:02B4A E010         ldi r17, 0
C:02B4C 940E         call Fu32m
C:02B4E 25A6
C:02B50 EE48         ldi r20, 232
C:02B52 E053         ldi r21, 3
C:02B54 D01F         rcall L743
C:02B56 940E         call L1380
C:02B58 25F1
C:02B5A 0F80         add r24, r16
C:02B5C 1F91         adc r25, r17
C:02B5E 1FA2         adc r26, r18
C:02B60 1FB3         adc r27, r19
C:02B62 3889         cpi r24, 137
C:02B64 E103         ldi r16, 19
C:02B66 0790         cpc r25, r16
C:02B68 05A6         cpc r26, r6
C:02B6A 05B6         cpc r27, r6
C:02B6C F01C         brlt L739
C:02B6E E888         ldi r24, 136
C:02B70 E193         ldi r25, 19
C:02B72 C007         rjmp L740
C:02B74 3081 L739:   cpi r24, 1
C:02B76 0596         cpc r25, r6
C:02B78 40A0         sbci r26, 0
C:02B7A 40B0         sbci r27, 0
C:02B7C F414         brge L740
C:02B7E E080         ldi r24, 0
C:02B80 E090         ldi r25, 0
C:02B82 018C L740:   movw r17:r16, r25:r24
C:02B84 E0ED         ldi r30, 13
C:02B86 940C         jmp L1511
C:02B88 28A1
C:02B8A 8106 L741:   ldd r16, Z+6
C:02B8C 8117         ldd r17, Z+7
C:02B8E 9508         ret



C:02B90 8142 L742:   ldd r20, Z+2
C:02B92 8153         ldd r21, Z+3
C:02B94 E060 L743:   ldi r22, 0
C:02B96 E070         ldi r23, 0
C:02B98 9508         ret



C:02B9A 01C8 L744:   movw r25:r24, r17:r16
C:02B9C 01D9         movw r27:r26, r19:r18
C:02B9E 9508         ret



C:02BA0 8100 L745:   ld r16, Z
C:02BA2 8111         ldd r17, Z+1
C:02BA4 9508         ret



C:02BA6 940E L746:   call L1506
C:02BA8 2897
C:02BAA D015         rcall L751
C:02BAC 2444         clr r4
C:02BAE C00C         rjmp L749
C:02BB0 D020 L747:   rcall L755
C:02BB2 2D04         mov r16, r4
C:02BB4 940E         call L1328
C:02BB6 24E3
C:02BB8 E002         ldi r16, 2
C:02BBA D046         rcall L762
C:02BBC E005         ldi r16, 5
C:02BBE 2E50         mov r5, r16
C:02BC0 D030 L748:   rcall L759
C:02BC2 F7F1         brne L748
C:02BC4 D01B         rcall L756
C:02BC6 9443         inc r4
C:02BC8 9100 L749:   lds r16, 0x4FC
C:02BCA 04FC
C:02BCC 1640         cp r4, r16
C:02BCE F380         brcs L747
C:02BD0 E0E6 L750:   ldi r30, 6
C:02BD2 940C         jmp L1514
C:02BD4 28A8
C:02BD6 EC07 L751:   ldi r16, 199
C:02BD8 940C Padmx:  jmp Fadmx
C:02BDA 0057
C:02BDC 940E L753:   call L1506
C:02BDE 2897
C:02BE0 2E40         mov r4, r16
C:02BE2 D007         rcall L755
C:02BE4 DFF8         rcall L751
C:02BE6 E005         ldi r16, 5
C:02BE8 2E50         mov r5, r16
C:02BEA D01B L754:   rcall L759
C:02BEC F7F1         brne L754
C:02BEE D006         rcall L756
C:02BF0 CFEF         rjmp L750
C:02BF2 E080 L755:   ldi r24, 0
C:02BF4 E090         ldi r25, 0
C:02BF6 E0A0         ldi r26, 0
C:02BF8 E0B0         ldi r27, 0
C:02BFA 9508         ret



C:02BFC D00A L756:   rcall L757
C:02BFE 2D24         mov r18, r4
C:02C00 DF65         rcall L738
C:02C02 E022         ldi r18, 2
C:02C04 9E42         mul r4, r18
C:02C06 01F0         movw r31:r30, r1:r0
C:02C08 5FE6         subi r30, 246
C:02C0A 4FFB         sbci r31, 251
C:02C0C 8300         st Z, r16
C:02C0E 8311         std Z+1, r17
C:02C10 9508         ret



; Divide the 32-bit accumulator (r19:r16) by 5 (divisor in r21:r20).
C:02C12 E045 L757:   ldi r20, 5
C:02C14 E050 L758:   ldi r21, 0
C:02C16 E060         ldi r22, 0
C:02C18 E070         ldi r23, 0
C:02C1A 018C         movw r17:r16, r25:r24
C:02C1C 019D         movw r19:r18, r27:r26
C:02C1E 940C         jmp L1377
C:02C20 25CE
; Averaging helper: accumulate one ADC result (via L767) [Unverified]
C:02C22 D026 L759:   rcall L767
C:02C24 945A         dec r5
C:02C26 9508         ret



; BQ77 output voltage measurement: ADC7 (ADMUX = 199), 49 samples accumulated
; and divided by 5 (L757/L758). Used by the UART commands 17/18 (L23) and by
; charger detection (L830).
C:02C28 D030 L760:   rcall L771
C:02C2A DFE3         rcall L755
C:02C2C 940E         call L1328
C:02C2E 24E3
C:02C30 DFD2         rcall L751
C:02C32 E004         ldi r16, 4
C:02C34 D009         rcall L762
C:02C36 E301         ldi r16, 49
C:02C38 2E40         mov r4, r16
C:02C3A D017 L761:   rcall L766
C:02C3C D005         rcall L762
C:02C3E 944A         dec r4
C:02C40 F7E1         brne L761
C:02C42 E341         ldi r20, 49
C:02C44 DFE7         rcall L758
C:02C46 C01E         rjmp L769
C:02C48 940C L762:   jmp L1275
C:02C4A 235E
; Motor current averaging entry (ADMUX = 67), used by the motor test path
; (L49).
C:02C4C D01E L763:   rcall L771
C:02C4E D01F         rcall L772
C:02C50 CF3B         rjmp L737
; ADC read wrapper: selects the channel and calls Padmx [Unverified]
C:02C52 DFC2 L764:   rcall Padmx
C:02C54 E302         ldi r16, 50
C:02C56 2E40         mov r4, r16
C:02C58 D008 L765:   rcall L766
C:02C5A 940E         call L1275
C:02C5C 235E
C:02C5E 944A         dec r4
C:02C60 F7D9         brne L765
C:02C62 E342         ldi r20, 50
C:02C64 DFD7         rcall L758
C:02C66 E0E5         ldi r30, 5
C:02C68 9508         ret



C:02C6A D002 L766:   rcall L767
C:02C6C E001         ldi r16, 1
C:02C6E 9508         ret



; 32-bit accumulate of ADC results (calls Fadcr once per iteration).
C:02C70 940E L767:   call Fadcr
C:02C72 0043
C:02C74 E020         ldi r18, 0
C:02C76 0F80         add r24, r16
C:02C78 1F91         adc r25, r17
C:02C7A 1FA2         adc r26, r18
C:02C7C 1FB2         adc r27, r18
C:02C7E 9508         ret



C:02C80 8380 L768:   st Z, r24
C:02C82 8391         std Z+1, r25
C:02C84 E0E5 L769:   ldi r30, 5
C:02C86 940C L770:   jmp L1515
C:02C88 28A9
; Shared tail of the averaging functions (epilogue jmp L1507).
C:02C8A 940C L771:   jmp L1507
C:02C8C 2898
; Averaging tail: calls L755 (scale/normalize step) [Unverified]
C:02C8E DFB1 L772:   rcall L755
C:02C90 E403         ldi r16, 67
C:02C92 9508         ret



C:02C94 E045 L773:   ldi r20, 5
C:02C96 CFBE         rjmp L758
; Motor current measurement/regulation, every 10 ms from F10ms.
; Reads ADC6 (motor current sense) repeatedly (averaging loop L811, ~10
; iterations, accumulate via L814/L767), converts with float math and stores
; the result around 0x49E; counters 0x496..0x498 track filter state. Feeds
; the gauge (L715) and the power-level control.
C:02C98 940E L774:   call L1501
C:02C9A 288D
C:02C9C E403         ldi r16, 67
C:02C9E DF9C         rcall Padmx
C:02CA0 DFA8         rcall L755
C:02CA2 E005         ldi r16, 5
C:02CA4 2E40         mov r4, r16
C:02CA6 D13D L775:   rcall L814
C:02CA8 F7F1         brne L775
C:02CAA DFF4         rcall L773
C:02CAC DF76         rcall L744
C:02CAE D109         rcall L803
C:02CB0 8104         ldd r16, Z+4
C:02CB2 8115         ldd r17, Z+5
C:02CB4 D117         rcall L807
C:02CB6 0168         movw r13:r12, r17:r16
C:02CB8 0179         movw r15:r14, r19:r18
C:02CBA DEF6         rcall L732
C:02CBC DEEE         rcall L729
C:02CBE DEFE         rcall L735
C:02CC0 ECE0         ldi r30, 192
C:02CC2 DF6E         rcall L745
C:02CC4 D10F         rcall L807
C:02CC6 D146         rcall L820
C:02CC8 0184         movw r17:r16, r9:r8
C:02CCA 0195         movw r19:r18, r11:r10
C:02CCC DEDD         rcall L726
C:02CCE D0F8         rcall L802
C:02CD0 DF67         rcall L745
C:02CD2 2F21         mov r18, r17
C:02CD4 0F22         lsl r18
C:02CD6 0B22         sbc r18, r18
C:02CD8 1780         cp r24, r16
C:02CDA 0791         cpc r25, r17
C:02CDC 07A2         cpc r26, r18
C:02CDE 07B2         cpc r27, r18
C:02CE0 F040         brcs L776
C:02CE2 D0EB         rcall L801
C:02CE4 D125         rcall L816
C:02CE6 D0EC         rcall L802
C:02CE8 DF50         rcall L741
C:02CEA D109         rcall L810
C:02CEC 01A4         movw r21:r20, r9:r8
C:02CEE 01B5         movw r23:r22, r11:r10
C:02CF0 C00C         rjmp L777
C:02CF2 EDEC L776:   ldi r30, 220
C:02CF4 E0F6         ldi r31, 6
C:02CF6 DF54         rcall L745
C:02CF8 D0E4         rcall L803
C:02CFA D11A         rcall L816
C:02CFC D0F0         rcall L806
C:02CFE EDEE         ldi r30, 222
C:02D00 E0F6         ldi r31, 6
C:02D02 DF4E         rcall L745
C:02D04 D0FC         rcall L810
C:02D06 01A2         movw r21:r20, r5:r4
C:02D08 01B3         movw r23:r22, r7:r6
C:02D0A DEBC L777:   rcall L725
C:02D0C DF46         rcall L744
C:02D0E E041         ldi r20, 1
C:02D10 E050         ldi r21, 0
C:02D12 EF6A         ldi r22, 250
C:02D14 E476         ldi r23, 70
C:02D16 DEC8         rcall L732
C:02D18 940E         call L1482
C:02D1A 2837
C:02D1C F418         brcc L778
C:02D1E 24AA         clr r10
C:02D20 E70D         ldi r16, 125
C:02D22 C007         rjmp L779
C:02D24 E040 L778:   ldi r20, 0
C:02D26 EC76         ldi r23, 198
C:02D28 940E         call L1475
C:02D2A 281F
C:02D2C F420         brcc L780
C:02D2E 24AA         clr r10
C:02D30 E803         ldi r16, 131
C:02D32 2EB0 L779:   mov r11, r16
C:02D34 C002         rjmp L781
C:02D36 DEA1 L780:   rcall L723
C:02D38 0158         movw r11:r10, r17:r16
C:02D3A E402 L781:   ldi r16, 66
C:02D3C 2E60         mov r6, r16
C:02D3E E004         ldi r16, 4
C:02D40 2E70         mov r7, r16
C:02D42 9100         lds r16, 0x497
C:02D44 0497
C:02D46 300A         cpi r16, 10
C:02D48 F010         brcs L782
C:02D4A 9350         sts 0x497, r21
C:02D4C 0497
C:02D4E 9100 L782:   lds r16, 0x498
C:02D50 0498
C:02D52 3104         cpi r16, 20
C:02D54 F010         brcs L783
C:02D56 9350         sts 0x498, r21
C:02D58 0498
C:02D5A 9100 L783:   lds r16, 0x498
C:02D5C 0498
C:02D5E E012         ldi r17, 2
C:02D60 9F01         mul r16, r17
C:02D62 0183         movw r17:r16, r7:r6
C:02D64 0D00         add r16, r0
C:02D66 1D11         adc r17, r1
C:02D68 9120         lds r18, 0x497
C:02D6A 0497
C:02D6C E032         ldi r19, 2
C:02D6E 9F23         mul r18, r19
C:02D70 0193         movw r19:r18, r7:r6
C:02D72 0D20         add r18, r0
C:02D74 1D31         adc r19, r1
C:02D76 E041         ldi r20, 1
C:02D78 16A4         cp r10, r20
C:02D7A 06B5         cpc r11, r21
C:02D7C 01A5         movw r21:r20, r11:r10
C:02D7E F444         brge L784
C:02D80 D090         rcall L798
C:02D82 01F9         movw r31:r30, r19:r18
C:02D84 8B46         std Z+22, r20
C:02D86 8B57         std Z+23, r21
C:02D88 01F8         movw r31:r30, r17:r16
C:02D8A A742         lds r4, 0x72
C:02D8C A753         lds r5, 0x73
C:02D8E C008         rjmp L785
C:02D90 D088 L784:   rcall L798
C:02D92 E040         ldi r20, 0
C:02D94 01F9         movw r31:r30, r19:r18
C:02D96 8B46         std Z+22, r20
C:02D98 8B47         std Z+23, r20
C:02D9A 01F8         movw r31:r30, r17:r16
C:02D9C A742         lds r4, 0x72
C:02D9E A743         lds r4, 0x73
C:02DA0 E9E7 L785:   ldi r30, 151
C:02DA2 E0F4         ldi r31, 4
C:02DA4 D0B9         rcall L813
C:02DA6 8906         ldd r16, Z+22
C:02DA8 8917         ldd r17, Z+23
C:02DAA D0B1         rcall L812
C:02DAC D0BD L786:   rcall L815
C:02DAE 8906         ldd r16, Z+22
C:02DB0 8917         ldd r17, Z+23
C:02DB2 D0A8         rcall L811
C:02DB4 F3D8         brcs L786
C:02DB6 D088         rcall L804
C:02DB8 8300         st Z, r16
C:02DBA 8311         std Z+1, r17
C:02DBC E9E8         ldi r30, 152
C:02DBE E0F4         ldi r31, 4
C:02DC0 D0AB         rcall L813
C:02DC2 A502         ldd r16, Z+42
C:02DC4 A513         ldd r17, Z+43
C:02DC6 D0A3         rcall L812
C:02DC8 D0AF L787:   rcall L815
C:02DCA A502         ldd r16, Z+42
C:02DCC A513         ldd r17, Z+43
C:02DCE D090         rcall L808
C:02DD0 9483         inc r8
C:02DD2 E104         ldi r16, 20
C:02DD4 1680         cp r8, r16
C:02DD6 F3C0         brcs L787
C:02DD8 E040         ldi r20, 0
C:02DDA E050         ldi r21, 0
C:02DDC EA60         ldi r22, 160
C:02DDE E471         ldi r23, 65
C:02DE0 2F08         mov r16, r24
C:02DE2 DE49         rcall L722
C:02DE4 DE4A         rcall L723
C:02DE6 01F3         movw r31:r30, r7:r6
C:02DE8 8300         st Z, r16
C:02DEA 8311         std Z+1, r17
C:02DEC E302         ldi r16, 50
C:02DEE 16A0         cp r10, r16
C:02DF0 E000         ldi r16, 0
C:02DF2 06B0         cpc r11, r16
C:02DF4 F454         brge L788
C:02DF6 D05D         rcall L799
C:02DF8 3382         cpi r24, 50
C:02DFA 4090         sbci r25, 0
C:02DFC F430         brcc L788
C:02DFE 8300         st Z, r16
C:02E00 8301         std Z+1, r16
C:02E02 01F3         movw r31:r30, r7:r6
C:02E04 8300         st Z, r16
C:02E06 8301         std Z+1, r16
C:02E08 C017         rjmp L791
C:02E0A D053 L788:   rcall L799
C:02E0C 3383         cpi r24, 51
C:02E0E 4090         sbci r25, 0
C:02E10 F0B8         brcs L792
C:02E12 9100         lds r16, 0x4BD
C:02E14 04BD
C:02E16 FF04         sbrs r16, 4
C:02E18 C004         rjmp L789
C:02E1A 9100         lds r16, 0x391
C:02E1C 0391
C:02E1E 2300         tst r16
C:02E20 F451         brne L790
C:02E22 8111 L789:   ldd r17, Z+1
C:02E24 3986         cpi r24, 150
C:02E26 E020         ldi r18, 0
C:02E28 4010         sbci r17, 0
C:02E2A F428         brcc L790
C:02E2C 8320         st Z, r18
C:02E2E 8321         std Z+1, r18
C:02E30 01F3         movw r31:r30, r7:r6
C:02E32 8320         st Z, r18
C:02E34 8321         std Z+1, r18
C:02E36 E000 L790:   ldi r16, 0
C:02E38 D04F L791:   rcall L805
C:02E3A 8306         std Z+6, r16
C:02E3C 8307         std Z+7, r16
C:02E3E C012         rjmp L795
C:02E40 E906 L792:   ldi r16, 150
C:02E42 16A0         cp r10, r16
C:02E44 E000         ldi r16, 0
C:02E46 06B0         cpc r11, r16
C:02E48 F444         brge L793
C:02E4A 9100         lds r16, 0x4BE
C:02E4C 04BE
C:02E4E FD05         sbrc r16, 5
C:02E50 C004         rjmp L793
C:02E52 E000         ldi r16, 0
C:02E54 8306         std Z+6, r16
C:02E56 8307         std Z+7, r16
C:02E58 C002         rjmp L794
C:02E5A 82A6 L793:   std Z+6, r10
C:02E5C 82B7         std Z+7, r11
C:02E5E E000 L794:   ldi r16, 0
C:02E60 8300         st Z, r16
C:02E62 8301         std Z+1, r16
C:02E64 9100 L795:   lds r16, 0x496
C:02E66 0496
C:02E68 300A         cpi r16, 10
C:02E6A F018         brcs L796
C:02E6C E000         ldi r16, 0
C:02E6E 9300         sts 0x496, r16
C:02E70 0496
C:02E72 DE8B L796:   rcall L741
C:02E74 9120         lds r18, 0x496
C:02E76 0496
C:02E78 E032         ldi r19, 2
C:02E7A 9F23         mul r18, r19
C:02E7C 01F3         movw r31:r30, r7:r6
C:02E7E DE0F         rcall L730
C:02E80 8302         std Z+2, r16
C:02E82 8313         std Z+3, r17
C:02E84 E9E6         ldi r30, 150
C:02E86 E0F4         ldi r31, 4
C:02E88 D047         rcall L813
C:02E8A D017         rcall L801
C:02E8C D040         rcall L812
C:02E8E D04C L797:   rcall L815
C:02E90 D014         rcall L801
C:02E92 D038         rcall L811
C:02E94 F3E0         brcs L797
C:02E96 D018         rcall L804
C:02E98 8306         std Z+6, r16
C:02E9A 8317         std Z+7, r17
C:02E9C E1E0         ldi r30, 16
C:02E9E 940C         jmp L1509
C:02EA0 289E
C:02EA2 9551 L798:   neg r21
C:02EA4 9541         neg r20
C:02EA6 4050         sbci r21, 0
C:02EA8 E9E4         ldi r30, 148
C:02EAA E0F4         ldi r31, 4
C:02EAC 8340         st Z, r20
C:02EAE 8351         std Z+1, r21
C:02EB0 9508         ret



C:02EB2 D012 L799:   rcall L805
C:02EB4 8180 L800:   ld r24, Z
C:02EB6 8191         ldd r25, Z+1
C:02EB8 9508         ret



C:02EBA 8102 L801:   ldd r16, Z+2
C:02EBC 8113         ldd r17, Z+3
C:02EBE 9508         ret



C:02EC0 DDFD L802:   rcall L735
C:02EC2 ECE0 L803:   ldi r30, 192
C:02EC4 E0F5         ldi r31, 5
C:02EC6 9508         ret



C:02EC8 E040 L804:   ldi r20, 0
C:02ECA E050         ldi r21, 0
C:02ECC E260         ldi r22, 32
C:02ECE E471         ldi r23, 65
C:02ED0 2F08         mov r16, r24
C:02ED2 DDD1         rcall L722
C:02ED4 940E         call L1403
C:02ED6 266A
C:02ED8 E2E5 L805:   ldi r30, 37
C:02EDA E0F4         ldi r31, 4
C:02EDC 9508         ret



C:02EDE 0128 L806:   movw r5:r4, r17:r16
C:02EE0 0139         movw r7:r6, r19:r18
C:02EE2 9508         ret



C:02EE4 2F21 L807:   mov r18, r17
C:02EE6 0F22         lsl r18
C:02EE8 0B22         sbc r18, r18
C:02EEA 2F32         mov r19, r18
C:02EEC 940C         jmp L1399
C:02EEE 2653
C:02EF0 DDD2 L808:   rcall L728
C:02EF2 D002         rcall L809
C:02EF4 DDC7         rcall L725
C:02EF6 CE51         rjmp L744
C:02EF8 01AC L809:   movw r21:r20, r25:r24
C:02EFA 01BD         movw r23:r22, r27:r26
C:02EFC 9508         ret



C:02EFE DFF2 L810:   rcall L807
C:02F00 DFFB         rcall L809
C:02F02 C020         rjmp L817
; Inner averaging loop of the motor current measurement (L774) [Unverified]
C:02F04 DFF5 L811:   rcall L808
C:02F06 9483         inc r8
C:02F08 E00A         ldi r16, 10
C:02F0A 1680         cp r8, r16
C:02F0C 9508         ret



C:02F0E DDC3 L812:   rcall L728
C:02F10 DE44         rcall L744
C:02F12 2488         clr r8
C:02F14 9483         inc r8
C:02F16 9508         ret



C:02F18 8100 L813:   ld r16, Z
C:02F1A 9503         inc r16
C:02F1C 8300         st Z, r16
C:02F1E 01F3         movw r31:r30, r7:r6
C:02F20 9508         ret



; Accumulate one ADC result (via L767) [Unverified]
C:02F22 DEA6 L814:   rcall L767
C:02F24 944A         dec r4
C:02F26 9508         ret



C:02F28 E002 L815:   ldi r16, 2
C:02F2A 9E80         mul r8, r16
C:02F2C 01F3         movw r31:r30, r7:r6
C:02F2E CDB7         rjmp L730
C:02F30 DDAD L816:   rcall L727
C:02F32 D00F         rcall L819
C:02F34 0184         movw r17:r16, r9:r8
C:02F36 0195         movw r19:r18, r11:r10
C:02F38 DD9E         rcall L722
C:02F3A DE2F         rcall L744
C:02F3C D00B         rcall L820
C:02F3E D004         rcall L818
C:02F40 01A6         movw r21:r20, r13:r12
C:02F42 01B7         movw r23:r22, r15:r14
C:02F44 940C L817:   jmp L1438
C:02F46 271D
C:02F48 E000 L818:   ldi r16, 0
C:02F4A E010         ldi r17, 0
C:02F4C E820         ldi r18, 128
C:02F4E E33F         ldi r19, 63
C:02F50 CD9B         rjmp L726
C:02F52 DFC8 L819:   rcall L807
C:02F54 01A8 L820:   movw r21:r20, r17:r16
C:02F56 01B9         movw r23:r22, r19:r18
C:02F58 9508         ret



; Read the BQ77 output voltage via ADC7 (ADMUX = 199) with averaging
; (L771/L755/L772); result stored in 0x49A.
C:02F5A DE97 L821:   rcall L771
C:02F5C D008         rcall L823
C:02F5E E9EC         ldi r30, 156
C:02F60 E0F4         ldi r31, 4
C:02F62 CE8E         rjmp L768
; Same measurement as L821 but stores the result to 0x49C (second phase of
; the charge/charger evaluation).
C:02F64 DE92 L822:   rcall L771
C:02F66 D003         rcall L823
C:02F68 E9EA         ldi r30, 154
C:02F6A E0F4         ldi r31, 4
C:02F6C CE89         rjmp L768
; Voltage conversion helper using the divider constants 54.9f / 48.69f
; [Unverified]
C:02F6E DE41 L823:   rcall L755
C:02F70 EC07         ldi r16, 199
C:02F72 DE32         rcall Padmx
C:02F74 E005         ldi r16, 5
C:02F76 2E40         mov r4, r16
C:02F78 DFD4 L824:   rcall L814
C:02F7A F7F1         brne L824
C:02F7C DE4A         rcall L757
C:02F7E DD8D         rcall L729
C:02F80 EC4D         ldi r20, 205
C:02F82 EC5C         ldi r21, 204
C:02F84 E566         ldi r22, 86
C:02F86 E472         ldi r23, 66
C:02F88 DFDD         rcall L817
C:02F8A 940E         call L1402
C:02F8C 2660
C:02F8E DE05         rcall L744
C:02F90 3E09         cpi r16, 233
C:02F92 EF0D         ldi r16, 253
C:02F94 0790         cpc r25, r16
C:02F96 40A0         sbci r26, 0
C:02F98 40B0         sbci r27, 0
C:02F9A F010         brcs L825
C:02F9C EE88         ldi r24, 232
C:02F9E EF9D         ldi r25, 253
C:02FA0 9508 L825:   ret



C:02FA2 D1FF L826:   rcall L905
C:02FA4 F489         brne L827
C:02FA6 D1FA         rcall L904
C:02FA8 700C         andi r16, 12
C:02FAA F471         brne L827
C:02FAC 9100         lds r16, 0x4BB
C:02FAE 04BB
C:02FB0 720A         andi r16, 42
C:02FB2 F451         brne L827
C:02FB4 D1EF         rcall L902
C:02FB6 F441         brne L827
C:02FB8 D1EA         rcall L901
C:02FBA F431         brne L827
C:02FBC D1E5         rcall L900
C:02FBE F421         brne L827
C:02FC0 D1F6         rcall L907
C:02FC2 8500         ldd r16, Z+8
C:02FC4 2300         tst r16
C:02FC6 F009         breq L828
C:02FC8 C003 L827:   rjmp L829
C:02FCA E000 L828:   ldi r16, 0
C:02FCC 8701         std Z+9, r16
C:02FCE 9508         ret



C:02FD0 D17D L829:   rcall L874
C:02FD2 D1D1         rcall L897
C:02FD4 7D0F         andi r16, 223
C:02FD6 8300         st Z, r16
C:02FD8 E001         ldi r16, 1
C:02FDA 9300         sts 0x4A9, r16
C:02FDC 04A9
C:02FDE 9508         ret



; Charger detection, every 10 ms from F10ms.
; Compares the measured pack/VOUT voltage against the thresholds
; 8000 / 22000 / 32000 mV and sets the charger-present flags used by the
; charge state machine (L841).
C:02FE0 940E L830:   call L1507
C:02FE2 2898
C:02FE4 2E40         mov r4, r16
C:02FE6 9100         lds r16, 0x4FC
C:02FE8 04FC
C:02FEA 3005         cpi r16, 5
C:02FEC F419         brne L831
C:02FEE E800         ldi r16, 128
C:02FF0 E31E         ldi r17, 62
C:02FF2 C009         rjmp L833
C:02FF4 3007 L831:   cpi r16, 7
C:02FF6 F029         breq L832
C:02FF8 300A         cpi r16, 10
C:02FFA F419         brne L832
C:02FFC E000         ldi r16, 0
C:02FFE E71D         ldi r17, 125
C:03000 C002         rjmp L833
C:03002 EF00 L832:   ldi r16, 240
C:03004 E515         ldi r17, 85
C:03006 E1EE L833:   ldi r30, 30
C:03008 E0F4         ldi r31, 4
C:0300A 8120         ld r18, Z
C:0300C 8131         ldd r19, Z+1
C:0300E 1702         cp r16, r18
C:03010 0713         cpc r17, r19
C:03012 F010         brcs L834
C:03014 D035         rcall L838
C:03016 C016         rjmp L835
C:03018 D035 L834:   rcall L840
C:0301A D19B         rcall L894
C:0301C 2D04         mov r16, r4
C:0301E D194         rcall L893
C:03020 E1EE         ldi r30, 30
C:03022 E0F4         ldi r31, 4
C:03024 8100         ld r16, Z
C:03026 8111         ldd r17, Z+1
C:03028 D197         rcall L895
C:0302A D02A         rcall L838
C:0302C D169         rcall L882
C:0302E 940E         call L1428
C:03030 2700
C:03032 E040         ldi r20, 0
C:03034 E050         ldi r21, 0
C:03036 E768         ldi r22, 120
C:03038 E472         ldi r23, 66
C:0303A D160         rcall L881
C:0303C D168         rcall L885
C:0303E D144         rcall L873
C:03040 D15F         rcall L882
C:03042 D15A         rcall L880
C:03044 D186 L835:   rcall L894
C:03046 D15F         rcall L883
C:03048 D159         rcall L881
C:0304A 940E         call L1403
C:0304C 266A
C:0304E E9EE         ldi r30, 158
C:03050 E0F4         ldi r31, 4
C:03052 8300         st Z, r16
C:03054 8311         std Z+1, r17
C:03056 D157         rcall L883
C:03058 940E         call L1482
C:0305A 2837
C:0305C F428         brcc L836
C:0305E E080         ldi r24, 0
C:03060 E090         ldi r25, 0
C:03062 ECA8         ldi r26, 200
C:03064 E4B2         ldi r27, 66
C:03066 C008         rjmp L837
C:03068 E060 L836:   ldi r22, 0
C:0306A E070         ldi r23, 0
C:0306C D143         rcall L879
C:0306E F420         brcc L837
C:03070 E080         ldi r24, 0
C:03072 E090         ldi r25, 0
C:03074 E0A0         ldi r26, 0
C:03076 E0B0         ldi r27, 0
C:03078 D147 L837:   rcall L884
C:0307A E0E5         ldi r30, 5
C:0307C 940C         jmp L1515
C:0307E 28A9
C:03080 2D04 L838:   mov r16, r4
C:03082 E010 L839:   ldi r17, 0
C:03084 E020 L840:   ldi r18, 0
C:03086 E030         ldi r19, 0
C:03088 940C         jmp L1401
C:0308A 265E
; Charge control state machine (CC/CV), every 10 ms from F10ms.
; State flags 0x4A8..0x4AD; ramps the charge PWM (OCR1A via L1256) using the
; float setpoints stored at 0x509/0x50A; coordinates with the charger detect
; (L830) and the BQ77 charge flags.
C:0308C 940E L841:   call L1504
C:0308E 2891
C:03090 9110         lds r17, 0x4BB
C:03092 04BB
C:03094 721A         andi r17, 42
C:03096 D185         rcall L905
C:03098 F449         brne L842
C:0309A D180         rcall L904
C:0309C 7007         andi r16, 7
C:0309E F431         brne L842
C:030A0 2311         tst r17
C:030A2 F421         brne L842
C:030A4 D177         rcall L902
C:030A6 F411         brne L842
C:030A8 D172         rcall L901
C:030AA F011         breq L843
C:030AC E001 L842:   ldi r16, 1
C:030AE C001         rjmp L844
C:030B0 E000 L843:   ldi r16, 0
C:030B2 9300 L844:   sts 0x4A8, r16
C:030B4 04A8
C:030B6 9070         lds r7, 0x4BF
C:030B8 04BF
C:030BA E003         ldi r16, 3
C:030BC 2270         and r7, r16
C:030BE D171         rcall L905
C:030C0 F469         brne L845
C:030C2 D16C         rcall L904
C:030C4 700C         andi r16, 12
C:030C6 F451         brne L845
C:030C8 2311         tst r17
C:030CA F441         brne L845
C:030CC D163         rcall L902
C:030CE F431         brne L845
C:030D0 D15E         rcall L901
C:030D2 F421         brne L845
C:030D4 9100         lds r16, 0x4A8
C:030D6 04A8
C:030D8 FF00         sbrs r16, 0
C:030DA C00A         rjmp L846
C:030DC D0F7 L845:   rcall L874
C:030DE D14B         rcall L897
C:030E0 7D0F         andi r16, 223
C:030E2 8300         st Z, r16
C:030E4 E000         ldi r16, 0
C:030E6 9300         sts 0x4AB, r16
C:030E8 04AB
C:030EA D12A         rcall L892
C:030EC 9300         sts 0x4A9, r16
C:030EE 04A9
C:030F0 9100 L846:   lds r16, 0x4BD
C:030F2 04BD
C:030F4 FD01         sbrc r16, 1
C:030F6 C0DE         rjmp L870
C:030F8 2077         tst r7
C:030FA F409         brne L847
C:030FC C0DB         rjmp L870
C:030FE E001 L847:   ldi r16, 1
C:03100 1670         cp r7, r16
C:03102 F429         brne L848
C:03104 9100         lds r16, 0x508
C:03106 0508
C:03108 D107         rcall L886
C:0310A D12D         rcall L896
C:0310C C02D         rjmp L856
C:0310E E002 L848:   ldi r16, 2
C:03110 1670         cp r7, r16
C:03112 F471         brne L851
C:03114 D143         rcall L904
C:03116 FD02         sbrc r16, 2
C:03118 D126         rcall L896
C:0311A D134         rcall L899
C:0311C F011         breq L849
C:0311E D10C         rcall L890
C:03120 C002         rjmp L850
C:03122 8101 L849:   ldd r16, Z+1
C:03124 D0F9         rcall L886
C:03126 D15C L850:   rcall L911
C:03128 F4F9         brne L856
C:0312A 9100         lds r16, 0x524
C:0312C 0524
C:0312E C010         rjmp L854
C:03130 E003 L851:   ldi r16, 3
C:03132 1670         cp r7, r16
C:03134 F489         brne L855
C:03136 D132         rcall L904
C:03138 FD02         sbrc r16, 2
C:0313A D115         rcall L896
C:0313C D123         rcall L899
C:0313E F011         breq L852
C:03140 D0FB         rcall L890
C:03142 C002         rjmp L853
C:03144 8100 L852:   ld r16, Z
C:03146 D0E8         rcall L886
C:03148 D14B L853:   rcall L911
C:0314A F471         brne L856
C:0314C 9100         lds r16, 0x523
C:0314E 0523
C:03150 D0E5 L854:   rcall L887
C:03152 0148         movw r9:r8, r17:r16
C:03154 0159         movw r11:r10, r19:r18
C:03156 C008         rjmp L856
C:03158 D0C8 L855:   rcall L878
C:0315A 2477         clr r7
C:0315C E001         ldi r16, 1
C:0315E 9300         sts 0x4AC, r16
C:03160 04AC
C:03162 D0ED         rcall L891
C:03164 9270         sts 0x4AB, r7
C:03166 04AB
C:03168 9100 L856:   lds r16, 0x4A8
C:0316A 04A8
C:0316C 2300         tst r16
C:0316E F009         breq L857
C:03170 C044         rjmp L863
C:03172 9100 L857:   lds r16, 0x4AC
C:03174 04AC
C:03176 3001         cpi r16, 1
C:03178 F031         breq L858
C:0317A 9100         lds r16, 0x4AA
C:0317C 04AA
C:0317E 9110         lds r17, 0x509
C:03180 0509
C:03182 1701         cp r16, r17
C:03184 F0A1         breq L859
C:03186 D0B1 L858:   rcall L878
C:03188 9100         lds r16, 0x509
C:0318A 0509
C:0318C 940E         call L1254
C:0318E 22DA
C:03190 9100         lds r16, 0x509
C:03192 0509
C:03194 9300         sts 0x4AA, r16
C:03196 04AA
C:03198 D0CA         rcall L889
C:0319A 940E         call L1256
C:0319C 22E9
C:0319E D104         rcall L906
C:031A0 8300         st Z, r16
C:031A2 8301         std Z+1, r16
C:031A4 8322         std Z+2, r18
C:031A6 8333         std Z+3, r19
C:031A8 D09B         rcall L876
C:031AA 940E         call L1264
C:031AC 2326
C:031AE 2077 L859:   tst r7
C:031B0 F079         breq L860
C:031B2 9100         lds r16, 0x4AC
C:031B4 04AC
C:031B6 9060         lds r6, 0x50A
C:031B8 050A
C:031BA 1660         cp r6, r16
C:031BC F048         brcs L860
C:031BE D0C4         rcall L893
C:031C0 2D06         mov r16, r6
C:031C2 E010         ldi r17, 0
C:031C4 D0C9         rcall L895
C:031C6 D0FC         rcall L909
C:031C8 8504         ldd r16, Z+12
C:031CA 9503         inc r16
C:031CC 8704         std Z+12, r16
C:031CE C012         rjmp L862
C:031D0 D097 L860:   rcall L882
C:031D2 D0F0         rcall L908
C:031D4 940E         call L1474
C:031D6 2815
C:031D8 F069         breq L862
C:031DA D08C         rcall L879
C:031DC F448         brcc L861
C:031DE 01A8         movw r21:r20, r17:r16
C:031E0 01B9         movw r23:r22, r19:r18
C:031E2 D092         rcall L884
C:031E4 D09C         rcall L888
C:031E6 F420         brcc L861
C:031E8 E040         ldi r20, 0
C:031EA D0E4         rcall L908
C:031EC D085         rcall L880
C:031EE D0B1         rcall L894
C:031F0 D08B L861:   rcall L884
C:031F2 D0E6         rcall L909
C:031F4 D0C0 L862:   rcall L897
C:031F6 6100         ori r16, 16
C:031F8 C004         rjmp L864
C:031FA D0EA L863:   rcall L910
C:031FC E001         ldi r16, 1
C:031FE 8704         std Z+12, r16
C:03200 D0BE         rcall L898
C:03202 8300 L864:   st Z, r16
C:03204 9100         lds r16, 0x4A9
C:03206 04A9
C:03208 2300         tst r16
C:0320A F009         breq L865
C:0320C C05A         rjmp L872
C:0320E 9100 L865:   lds r16, 0x4AD
C:03210 04AD
C:03212 3001         cpi r16, 1
C:03214 F469         brne L866
C:03216 D08B         rcall L889
C:03218 D061         rcall L875
C:0321A D0C6         rcall L906
C:0321C 8304         std Z+4, r16
C:0321E 8305         std Z+5, r16
C:03220 8326         std Z+6, r18
C:03222 8337         std Z+7, r19
C:03224 D05D         rcall L876
C:03226 9100         lds r16, 0x80
C:03228 0080
C:0322A 6200         ori r16, 32
C:0322C 9300         sts 0x80, r16
C:0322E 0080
C:03230 2077 L866:   tst r7
C:03232 F0F1         breq L867
C:03234 9100         lds r16, 0x4AD
C:03236 04AD
C:03238 9180         lds r24, 0x50A
C:0323A 050A
C:0323C 1780         cp r24, r16
C:0323E F0C0         brcs L867
C:03240 DF20         rcall L839
C:03242 01A4         movw r21:r20, r9:r8
C:03244 01B5         movw r23:r22, r11:r10
C:03246 D05A         rcall L881
C:03248 0148         movw r9:r8, r17:r16
C:0324A 0159         movw r11:r10, r19:r18
C:0324C 2F08         mov r16, r24
C:0324E DF19         rcall L839
C:03250 01A8         movw r21:r20, r17:r16
C:03252 01B9         movw r23:r22, r19:r18
C:03254 0184         movw r17:r16, r9:r8
C:03256 0195         movw r19:r18, r11:r10
C:03258 D037         rcall L873
C:0325A D07B         rcall L894
C:0325C D03F         rcall L875
C:0325E D0A7         rcall L907
C:03260 8384         std Z+4, r24
C:03262 8395         std Z+5, r25
C:03264 83A6         std Z+6, r26
C:03266 83B7         std Z+7, r27
C:03268 8505         ldd r16, Z+13
C:0326A 9503         inc r16
C:0326C 8705         std Z+13, r16
C:0326E C01F         rjmp L869
C:03270 D09E L867:   rcall L907
C:03272 8184         ldd r24, Z+4
C:03274 8195         ldd r25, Z+5
C:03276 81A6         ldd r26, Z+6
C:03278 81B7         ldd r27, Z+7
C:0327A 01A4         movw r21:r20, r9:r8
C:0327C 01B5         movw r23:r22, r11:r10
C:0327E D044         rcall L884
C:03280 940E         call L1474
C:03282 2815
C:03284 F0A1         breq L869
C:03286 D036         rcall L879
C:03288 F450         brcc L868
C:0328A D03A         rcall L882
C:0328C 0184         movw r17:r16, r9:r8
C:0328E 0195         movw r19:r18, r11:r10
C:03290 D046         rcall L888
C:03292 F428         brcc L868
C:03294 E040         ldi r20, 0
C:03296 D038         rcall L884
C:03298 D02F         rcall L880
C:0329A 0148         movw r9:r8, r17:r16
C:0329C 0159         movw r11:r10, r19:r18
C:0329E 0184 L868:   movw r17:r16, r9:r8
C:032A0 0195         movw r19:r18, r11:r10
C:032A2 D01C         rcall L875
C:032A4 D084         rcall L907
C:032A6 8284         std Z+4, r8
C:032A8 8295         std Z+5, r9
C:032AA 82A6         std Z+6, r10
C:032AC 82B7         std Z+7, r11
C:032AE D063 L869:   rcall L897
C:032B0 6200         ori r16, 32
C:032B2 C006         rjmp L871
C:032B4 D08D L870:   rcall L910
C:032B6 D057         rcall L896
C:032B8 E001         ldi r16, 1
C:032BA 9300         sts 0x4AC, r16
C:032BC 04AC
C:032BE D05F         rcall L898
C:032C0 8300 L871:   st Z, r16
C:032C2 E0EC L872:   ldi r30, 12
C:032C4 940C         jmp L1512
C:032C6 28A2
C:032C8 940C L873:   jmp L1455
C:032CA 2796
C:032CC 9100 L874:   lds r16, 0x80
C:032CE 0080
C:032D0 7D0F         andi r16, 223
C:032D2 9300         sts 0x80, r16
C:032D4 0080
C:032D6 9A22         sbi 0x04, 2; DDRB2: Motor Brush as output
C:032D8 982A         cbi 0x05, 2; Turn off Motor brush
C:032DA 9508         ret



C:032DC 940C L875:   jmp L1258
C:032DE 22F3
C:032E0 E003 L876:   ldi r16, 3
C:032E2 950A L877:   dec r16
C:032E4 F7F1         brne L877
C:032E6 0000         nop
C:032E8 9508         ret



C:032EA 940E L878:   call L1266
C:032EC 232E
C:032EE 9A21         sbi 0x04, 1 ; DDRB1: Vacuum Motor as output
C:032F0 9829         cbi 0x05, 1 ; turn off vacuum motor
C:032F2 9508         ret



C:032F4 940C L879:   jmp L1475
C:032F6 281F
C:032F8 940C L880:   jmp L1420
C:032FA 26BC
C:032FC 940C L881:   jmp L1438
C:032FE 271D
C:03300 01AC L882:   movw r21:r20, r25:r24
C:03302 01BD         movw r23:r22, r27:r26
C:03304 9508         ret



C:03306 D003 L883:   rcall L885
C:03308 018C L884:   movw r17:r16, r25:r24
C:0330A 019D         movw r19:r18, r27:r26
C:0330C 9508         ret



C:0330E E040 L885:   ldi r20, 0
C:03310 E050         ldi r21, 0
C:03312 EC68         ldi r22, 200
C:03314 E472         ldi r23, 66
C:03316 9508         ret



C:03318 D001 L886:   rcall L887
C:0331A C01B         rjmp L894
C:0331C CE61 L887:   rjmp L830
C:0331E 940E L888:   call L1428
C:03320 2700
C:03322 E041         ldi r20, 1
C:03324 E050         ldi r21, 0
C:03326 E060         ldi r22, 0
C:03328 E37F         ldi r23, 63
C:0332A 940C         jmp L1482
C:0332C 2837
C:0332E E000 L889:   ldi r16, 0
C:03330 E010         ldi r17, 0
C:03332 E820         ldi r18, 128
C:03334 E33F         ldi r19, 63
C:03336 9508         ret



C:03338 8102 L890:   ldd r16, Z+2
C:0333A DFF0         rcall L887
C:0333C D00A         rcall L894
C:0333E DE48 L891:   rcall L829
C:03340 E001 L892:   ldi r16, 1
C:03342 9300         sts 0x4AD, r16
C:03344 04AD
C:03346 9508         ret



C:03348 DE9C L893:   rcall L839
C:0334A 01AC         movw r21:r20, r25:r24
C:0334C 01BD         movw r23:r22, r27:r26
C:0334E 940E         call L1438
C:03350 271D
C:03352 01C8 L894:   movw r25:r24, r17:r16
C:03354 01D9         movw r27:r26, r19:r18
C:03356 9508         ret



C:03358 DE95 L895:   rcall L840
C:0335A 01A8         movw r21:r20, r17:r16
C:0335C 01B9         movw r23:r22, r19:r18
C:0335E 018C         movw r17:r16, r25:r24
C:03360 019D         movw r19:r18, r27:r26
C:03362 DFB2         rcall L873
C:03364 CFF6         rjmp L894
C:03366 DE34 L896:   rcall L829
C:03368 E001         ldi r16, 1
C:0336A 9300         sts 0x4AD, r16
C:0336C 04AD
C:0336E E000         ldi r16, 0
C:03370 9300         sts 0x4AB, r16
C:03372 04AB
C:03374 9508         ret



C:03376 EBEE L897:   ldi r30, 190
C:03378 E0F4         ldi r31, 4
C:0337A 8100         ld r16, Z
C:0337C 9508         ret



C:0337E DFFB L898:   rcall L897
C:03380 7E0F         andi r16, 239
C:03382 9508         ret



C:03384 E0E6 L899:   ldi r30, 6
C:03386 E0F5         ldi r31, 5
C:03388 9100 L900:   lds r16, 0x393
C:0338A 0393
C:0338C C005         rjmp L903
C:0338E 9100 L901:   lds r16, 0x392
C:03390 0392
C:03392 C002         rjmp L903
C:03394 9100 L902:   lds r16, 0x391
C:03396 0391
C:03398 2300 L903:   tst r16
C:0339A 9508         ret



C:0339C 9100 L904:   lds r16, 0x4BE
C:0339E 04BE
C:033A0 9508         ret



C:033A2 9100 L905:   lds r16, 0x4BC
C:033A4 04BC
C:033A6 CFF8         rjmp L903
C:033A8 E000 L906:   ldi r16, 0
C:033AA E820         ldi r18, 128
C:033AC E33F         ldi r19, 63
C:033AE EAE0 L907:   ldi r30, 160
C:033B0 E0F4         ldi r31, 4
C:033B2 9508         ret



C:033B4 DFFC L908:   rcall L907
C:033B6 8100         ld r16, Z
C:033B8 8111         ldd r17, Z+1
C:033BA 8122         ldd r18, Z+2
C:033BC 8133         ldd r19, Z+3
C:033BE 9508         ret



C:033C0 940E L909:   call L1256
C:033C2 22E9
C:033C4 DFF4         rcall L907
C:033C6 8380         st Z, r24
C:033C8 8391         std Z+1, r25
C:033CA 83A2         std Z+2, r26
C:033CC 83B3         std Z+3, r27
C:033CE 9508         ret



C:033D0 DF8C L910:   rcall L878
C:033D2 E000         ldi r16, 0
C:033D4 DFEC         rcall L907
C:033D6 8300         st Z, r16
C:033D8 8301         std Z+1, r16
C:033DA 8302         std Z+2, r16
C:033DC 8303         std Z+3, r16
C:033DE 9508         ret



C:033E0 DFE6 L911:   rcall L907
C:033E2 8500         ldd r16, Z+8
C:033E4 7001         andi r16, 1
C:033E6 8513         ldd r17, Z+11
C:033E8 7011         andi r17, 1
C:033EA 2B01         or r16, r17
C:033EC F421         brne L912
C:033EE DDD9         rcall L826
C:033F0 E001         ldi r16, 1
C:033F2 9300         sts 0x4AB, r16
C:033F4 04AB
C:033F6 9100 L912:   lds r16, 0x4A9
C:033F8 04A9
C:033FA CFCE         rjmp L903



; Watchdog timeout interrupt
C:033FC 930A Iwdto:  st -Y, r16
C:033FE E001         ldi r16, 1
C:03400 9300         sts 0x4B0, r16
C:03402 04B0
C:03404 9109         ld r16, Y+
C:03406 9518         reti



C:03408 94F8 Fsslp:  cli
C:0340A B703         in r16, 0x33 ; SMCR (Sleep mode control)
C:0340C 6007         ori r16, 7 ; 0b(0000 0111)
C:0340E BF03         out 0x33, r16 ; SMCR (set bits SM1, SM0, SE)
C:03410 9478 L915:   sei
C:03412 9508         ret



; Uptime/timeout check: compares the counter in 0x4B3 against the limit in
; 0x532 and acts on expiry [Unverified]
C:03414 019C L916:   movw r19:r18, r25:r24
C:03416 9100         lds r16, 0x4BF
C:03418 04BF
C:0341A 7003         andi r16, 3
C:0341C F491         brne L917
C:0341E 9100         lds r16, 0x4BD
C:03420 04BD
C:03422 FD01         sbrc r16, 1
C:03424 C00E         rjmp L917
C:03426 9100         lds r16, 0x74C
C:03428 074C
C:0342A 3003         cpi r16, 3
C:0342C F050         brcs L917
C:0342E 9100         lds r16, 0x391
C:03430 0391
C:03432 2300         tst r16
C:03434 F431         brne L917
C:03436 EBE3         ldi r30, 179
C:03438 E0F4         ldi r31, 4
C:0343A 8100         ld r16, Z
C:0343C 9503         inc r16
C:0343E 8300         st Z, r16
C:03440 C003         rjmp L918
C:03442 E000 L917:   ldi r16, 0
C:03444 9300         sts 0x4B3, r16
C:03446 04B3
C:03448 9100 L918:   lds r16, 0x4B3
C:0344A 04B3
C:0344C E010         ldi r17, 0
C:0344E 9180         lds r24, 0x532
C:03450 0532
C:03452 E090         ldi r25, 0
C:03454 9703         sbiw r25:r24, 3
C:03456 1708         cp r16, r24
C:03458 0719         cpc r17, r25
C:0345A F024         brlt L919
C:0345C 9310         sts 0x4B3, r17
C:0345E 04B3
C:03460 E001         ldi r16, 1
C:03462 C001         rjmp L920
C:03464 E000 L919:   ldi r16, 0
C:03466 01C9 L920:   movw r25:r24, r19:r18
C:03468 9508         ret



; Blocking UART send (tail call to L1303); callers preset r16 with the byte
; ('1'/'2'/'3' progress markers used by L935).
C:0346A 940C L921:   jmp L1303
C:0346C 2455
C:0346E E002 L922:   ldi r16, 2
C:03470 CFFC         rjmp L921
; UART progress send helper used by L935 [Unverified]
C:03472 DFFB L923:   rcall L921
C:03474 E001         ldi r16, 1
C:03476 CFF9         rjmp L921
; UART progress send helper used by L935 [Unverified]
C:03478 DFFA L924:   rcall L922
C:0347A DFF9         rcall L922
C:0347C CFF8         rjmp L922
C:0347E 940C L925:   jmp L1275
C:03480 235E
; BQ77-related counter handling (0x4B2/0x531, Z = 0x4AE, uses L982)
; [Unverified]
C:03482 E2EF L926:   ldi r30, 47
C:03484 E0F5         ldi r31, 5
C:03486 D024         rcall L934
C:03488 E2E3         ldi r30, 35
C:0348A E0F4         ldi r31, 4
C:0348C D15B         rcall L982
C:0348E F0B8         brcs L929
C:03490 E2E5         ldi r30, 37
C:03492 E0F4         ldi r31, 4
C:03494 D01D         rcall L934
C:03496 3605         cpi r16, 101
C:03498 4010         sbci r17, 0
C:0349A F488         brcc L929
C:0349C EAEE         ldi r30, 174
C:0349E E0F4         ldi r31, 4
C:034A0 8102         ldd r16, Z+2
C:034A2 2300         tst r16
C:034A4 8104         ldd r16, Z+4
C:034A6 F011         breq L927
C:034A8 5F06         subi r16, 246
C:034AA C001         rjmp L928
C:034AC 9503 L927:   inc r16
C:034AE 8304 L928:   std Z+4, r16
C:034B0 8104         ldd r16, Z+4
C:034B2 9110         lds r17, 0x531
C:034B4 0531
C:034B6 1701         cp r16, r17
C:034B8 F028         brcs L930
C:034BA E001         ldi r16, 1
C:034BC 9508         ret



C:034BE E000 L929:   ldi r16, 0
C:034C0 9300         sts 0x4B2, r16
C:034C2 04B2
C:034C4 E000 L930:   ldi r16, 0
C:034C6 9508         ret



C:034C8 0DE2 L931:   add r30, r2
C:034CA 1DF3         adc r31, r3
C:034CC 0DE0 L932:   add r30, r0
C:034CE 1DF1 L933:   adc r31, r1
C:034D0 8100 L934:   ld r16, Z
C:034D2 8111         ldd r17, Z+1
C:034D4 9508         ret



; Read all BQ77 cell voltages over TWI: iterates 2 banks x 10 cells (loop
; helpers L975..L983), stores the values into the cell arrays, persists
; selected data to EEPROM (offsets 157/224/226) and reports progress over
; UART ('1'/'2'/'3' via L921/L923/L924).
C:034D6 E060 L935:   ldi r22, 0
C:034D8 E070         ldi r23, 0
C:034DA E030         ldi r19, 0
C:034DC D04C L936:   rcall L948
C:034DE E002 L937:   ldi r16, 2
C:034E0 9F20         mul r18, r16
C:034E2 D120         rcall L977
C:034E4 D043         rcall L947
C:034E6 E042         ldi r20, 2
C:034E8 E051         ldi r21, 1
C:034EA D04A         rcall L950
C:034EC F3C0         brcs L937
C:034EE D127         rcall L981
C:034F0 F3A8         brcs L936
C:034F2 E030         ldi r19, 0
C:034F4 E020 L938:   ldi r18, 0
C:034F6 E004 L939:   ldi r16, 4
C:034F8 9F30         mul r19, r16
C:034FA E04A         ldi r20, 10
C:034FC E051         ldi r21, 1
C:034FE D043         rcall L951
C:03500 F3D0         brcs L939
C:03502 9533         inc r19
C:03504 303A         cpi r19, 10
C:03506 F3B0         brcs L938
C:03508 E342         ldi r20, 50
C:0350A E051         ldi r21, 1
C:0350C D02F         rcall L947
C:0350E E344         ldi r20, 52
C:03510 E051         ldi r21, 1
C:03512 D02C         rcall L947
C:03514 E440         ldi r20, 64
C:03516 D029         rcall L946
C:03518 E442         ldi r20, 66
C:0351A C021         rjmp L945
C:0351C E060 L940:   ldi r22, 0
C:0351E E070         ldi r23, 0
C:03520 E030         ldi r19, 0
C:03522 D029 L941:   rcall L948
C:03524 E002 L942:   ldi r16, 2
C:03526 9F20         mul r18, r16
C:03528 E052         ldi r21, 2
C:0352A D0E9         rcall L972
C:0352C D01F         rcall L947
C:0352E E048         ldi r20, 8
C:03530 E052         ldi r21, 2
C:03532 D026         rcall L950
C:03534 F3B8         brcs L942
C:03536 D103         rcall L981
C:03538 F3A0         brcs L941
C:0353A E030         ldi r19, 0
C:0353C E020 L943:   ldi r18, 0
C:0353E E004 L944:   ldi r16, 4
C:03540 9F30         mul r19, r16
C:03542 E140         ldi r20, 16
C:03544 E052         ldi r21, 2
C:03546 D01F         rcall L951
C:03548 F3D0         brcs L944
C:0354A 9533         inc r19
C:0354C 303A         cpi r19, 10
C:0354E F3B0         brcs L943
C:03550 E348         ldi r20, 56
C:03552 D00B         rcall L946
C:03554 E34A         ldi r20, 58
C:03556 D009         rcall L946
C:03558 E444         ldi r20, 68
C:0355A D007         rcall L946
C:0355C E446         ldi r20, 70
C:0355E E052 L945:   ldi r21, 2
C:03560 940E         call Feer2
C:03562 2545
C:03564 0F06         add r16, r22
C:03566 1F17         adc r17, r23
C:03568 9508         ret



C:0356A E052 L946:   ldi r21, 2
C:0356C 940E L947:   call Feer2
C:0356E 2545
C:03570 0F60         add r22, r16
C:03572 1F71         adc r23, r17
C:03574 9508         ret



C:03576 E020 L948:   ldi r18, 0
C:03578 E004         ldi r16, 4
C:0357A 9F30         mul r19, r16
C:0357C 0110 L949:   movw r3:r2, r1:r0
C:0357E 9508         ret



C:03580 0D42 L950:   add r20, r2
C:03582 1D53         adc r21, r3
C:03584 C003         rjmp L952
C:03586 D0D2 L951:   rcall L978
C:03588 E002         ldi r16, 2
C:0358A 9F20         mul r18, r16
C:0358C D0CF L952:   rcall L978
C:0358E DFEE         rcall L947
C:03590 9523         inc r18
C:03592 3022         cpi r18, 2
C:03594 9508         ret



; UART command 35 handler: initializes the TWI, reads the full BQ77 register
; set / cell voltages (L935) and prints them [Unverified]
C:03596 938A L953:   st -Y, r24
C:03598 2F80         mov r24, r16
C:0359A E040         ldi r20, 0
C:0359C E050         ldi r21, 0
C:0359E E021         ldi r18, 1
C:035A0 E030         ldi r19, 0
C:035A2 E002         ldi r16, 2
C:035A4 940E         call L216
C:035A6 05FE
C:035A8 E5E6         ldi r30, 86
C:035AA E0F6         ldi r31, 6
C:035AC 8104         ldd r16, Z+4
C:035AE 8115         ldd r17, Z+5
C:035B0 5F0F         subi r16, 255
C:035B2 4F1F         sbci r17, 255
C:035B4 8304         std Z+4, r16
C:035B6 8315         std Z+5, r17
C:035B8 94F8         cli
C:035BA E94D         ldi r20, 157
C:035BC D0A3         rcall L973
C:035BE 9100         lds r16, 0x6EA
C:035C0 06EA
C:035C2 E010         ldi r17, 0
C:035C4 E9ED         ldi r30, 157
C:035C6 E0F6         ldi r31, 6
C:035C8 8300         st Z, r16
C:035CA 8311         std Z+1, r17
C:035CC 94F8         cli
C:035CE EE40         ldi r20, 224
C:035D0 D099         rcall L973
C:035D2 9100         lds r16, 0x4BD
C:035D4 04BD
C:035D6 FF02         sbrs r16, 2
C:035D8 C004         rjmp L954
C:035DA E001         ldi r16, 1
C:035DC D085         rcall L969
C:035DE E051         ldi r21, 1
C:035E0 C003         rjmp L955
C:035E2 E000 L954:   ldi r16, 0
C:035E4 D081         rcall L969
C:035E6 E051         ldi r21, 1
C:035E8 940E L955:   call Feew1
C:035EA 255C
C:035EC 9478         sei
C:035EE 95A8         wdr
C:035F0 DF72         rcall L935
C:035F2 EEE4         ldi r30, 228
C:035F4 E0F6         ldi r31, 6
C:035F6 D0A6         rcall L982
C:035F8 F171         breq L960
C:035FA E020         ldi r18, 0
C:035FC D08B L956:   rcall L975
C:035FE D0A7 L957:   rcall L983
C:03600 2D60         mov r22, r0
C:03602 EBE8         ldi r30, 184
C:03604 E0F5         ldi r31, 5
C:03606 DF60         rcall L931
C:03608 D08D         rcall L977
C:0360A D073         rcall L970
C:0360C ECE0         ldi r30, 192
C:0360E E0F5         ldi r31, 5
C:03610 0DE2         add r30, r2
C:03612 1DF3         adc r31, r3
C:03614 0FE6         add r30, r22
C:03616 DF5B         rcall L933
C:03618 E042         ldi r20, 2
C:0361A E051         ldi r21, 1
C:0361C D08A         rcall L979
C:0361E F378         brcs L957
C:03620 9523         inc r18
C:03622 3022         cpi r18, 2
C:03624 F358         brcs L956
C:03626 E020         ldi r18, 0
C:03628 D070 L958:   rcall L974
C:0362A D091 L959:   rcall L983
C:0362C ECE8         ldi r30, 200
C:0362E E0F5         ldi r31, 5
C:03630 0FE6         add r30, r22
C:03632 1FF7         adc r31, r23
C:03634 DF4B         rcall L932
C:03636 E04A         ldi r20, 10
C:03638 E051         ldi r21, 1
C:0363A D070         rcall L976
C:0363C F3B0         brcs L959
C:0363E 9523         inc r18
C:03640 302A         cpi r18, 10
C:03642 F390         brcs L958
C:03644 EFE0         ldi r30, 240
C:03646 E0F5         ldi r31, 5
C:03648 DF43         rcall L934
C:0364A E342         ldi r20, 50
C:0364C E051         ldi r21, 1
C:0364E D053         rcall L971
C:03650 E344         ldi r20, 52
C:03652 E051         ldi r21, 1
C:03654 C033         rjmp L965
C:03656 DF62 L960:   rcall L940
C:03658 EEE6         ldi r30, 230
C:0365A E0F6         ldi r31, 6
C:0365C D073         rcall L982
C:0365E F181         breq L966
C:03660 E020         ldi r18, 0
C:03662 D058 L961:   rcall L975
C:03664 D074 L962:   rcall L983
C:03666 2D60         mov r22, r0
C:03668 EAE0         ldi r30, 160
C:0366A E0F6         ldi r31, 6
C:0366C DF2D         rcall L931
C:0366E E052         ldi r21, 2
C:03670 D046         rcall L972
C:03672 D03F         rcall L970
C:03674 EAE8         ldi r30, 168
C:03676 E0F6         ldi r31, 6
C:03678 0DE2         add r30, r2
C:0367A 1DF3         adc r31, r3
C:0367C 0FE6         add r30, r22
C:0367E DF27         rcall L933
C:03680 E048         ldi r20, 8
C:03682 E052         ldi r21, 2
C:03684 D056         rcall L979
C:03686 F370         brcs L962
C:03688 9523         inc r18
C:0368A 3022         cpi r18, 2
C:0368C F350         brcs L961
C:0368E E020         ldi r18, 0
C:03690 D03C L963:   rcall L974
C:03692 D05D L964:   rcall L983
C:03694 EBE0         ldi r30, 176
C:03696 E0F6         ldi r31, 6
C:03698 0FE6         add r30, r22
C:0369A 1FF7         adc r31, r23
C:0369C DF17         rcall L932
C:0369E E140         ldi r20, 16
C:036A0 E052         ldi r21, 2
C:036A2 D03C         rcall L976
C:036A4 F3B0         brcs L964
C:036A6 9523         inc r18
C:036A8 302A         cpi r18, 10
C:036AA F390         brcs L963
C:036AC EDE8         ldi r30, 216
C:036AE E0F6         ldi r31, 6
C:036B0 DF0F         rcall L934
C:036B2 E348         ldi r20, 56
C:036B4 E052         ldi r21, 2
C:036B6 D01F         rcall L971
C:036B8 E34A         ldi r20, 58
C:036BA E052         ldi r21, 2
C:036BC D01A L965:   rcall L970
C:036BE 95A8         wdr
C:036C0 3081 L966:   cpi r24, 1
C:036C2 F461         brne L968
C:036C4 9100 L967:   lds r16, 0x779
C:036C6 0779
C:036C8 2300         tst r16
C:036CA F7E1         brne L967
C:036CC DED5         rcall L924
C:036CE E203         ldi r16, 35
C:036D0 DED0         rcall L923
C:036D2 E203         ldi r16, 35
C:036D4 DECA         rcall L921
C:036D6 E003         ldi r16, 3
C:036D8 DEC8         rcall L921
C:036DA 95A8         wdr
C:036DC E001 L968:   ldi r16, 1
C:036DE DECF         rcall L925
C:036E0 940E         call L1342
C:036E2 250A
C:036E4 9189         ld r24, Y+
C:036E6 9508         ret



C:036E8 9300 L969:   sts 0x69F, r16
C:036EA 069F
C:036EC 94F8         cli
C:036EE EE42         ldi r20, 226
C:036F0 9508         ret



C:036F2 940C L970:   jmp Feew2
C:036F4 2560
C:036F6 DFFD L971:   rcall L970
C:036F8 8102         ldd r16, Z+2
C:036FA 8113         ldd r17, Z+3
C:036FC 9508         ret



C:036FE 2D42 L972:   mov r20, r2
C:03700 0D53         add r21, r3
C:03702 C014         rjmp L978
C:03704 E051 L973:   ldi r21, 1
C:03706 DFF5         rcall L970
C:03708 CE83         rjmp L915
C:0370A E030 L974:   ldi r19, 0
C:0370C E004         ldi r16, 4
C:0370E 9F20         mul r18, r16
C:03710 01B0         movw r23:r22, r1:r0
C:03712 9508         ret



; Cell loop helper of L935 (bank/cell index handling) [Unverified]
C:03714 E030 L975:   ldi r19, 0
C:03716 E004         ldi r16, 4
C:03718 9F20         mul r18, r16
C:0371A CF30         rjmp L949
C:0371C 0F46 L976:   add r20, r22
C:0371E 1F57         adc r21, r23
C:03720 0D40         add r20, r0
C:03722 C00A         rjmp L980
C:03724 EF4A L977:   ldi r20, 250
C:03726 E050         ldi r21, 0
C:03728 0D42         add r20, r2
C:0372A 1D53         adc r21, r3
C:0372C 0D40 L978:   add r20, r0
C:0372E 1D51         adc r21, r1
C:03730 9508         ret



C:03732 0D42 L979:   add r20, r2
C:03734 1D53         adc r21, r3
C:03736 0F46         add r20, r22
C:03738 1D51 L980:   adc r21, r1
C:0373A 940E         call Feew2
C:0373C 2560
C:0373E 9533 L981:   inc r19
C:03740 3032         cpi r19, 2
C:03742 9508         ret



C:03744 8120 L982:   ld r18, Z
C:03746 8131         ldd r19, Z+1
C:03748 1702         cp r16, r18
C:0374A 0713         cpc r17, r19
C:0374C 9508         ret



C:0374E E002 L983:   ldi r16, 2
C:03750 9F30         mul r19, r16
C:03752 9508         ret



C:03754 2300 L984:   tst r16
C:03756 F039         breq L987
C:03758 1724         cp r18, r20
C:0375A 0735         cpc r19, r21
C:0375C F438         brcc L988
C:0375E E000 L985:   ldi r16, 0
C:03760 01FB         movw r31:r30, r23:r22
C:03762 8300         st Z, r16
C:03764 C0CC L986:   rjmp L1022
C:03766 1742 L987:   cp r20, r18
C:03768 0753         cpc r21, r19
C:0376A F3C8         brcs L985
C:0376C 01FB L988:   movw r31:r30, r23:r22
C:0376E 8100         ld r16, Z
C:03770 9503         inc r16
C:03772 8300         st Z, r16
C:03774 1701         cp r16, r17
C:03776 F3B0         brcs L986
C:03778 C00A         rjmp L993
C:0377A 2300 L989:   tst r16
C:0377C F021         breq L991
C:0377E 1724         cp r18, r20
C:03780 0735         cpc r19, r21
C:03782 F420         brcc L992
C:03784 C0BC L990:   rjmp L1022
C:03786 1742 L991:   cp r20, r18
C:03788 0753         cpc r21, r19
C:0378A F3E0         brcs L990
C:0378C C002 L992:   rjmp L994
C:0378E E000 L993:   ldi r16, 0
C:03790 8300         st Z, r16
C:03792 E001 L994:   ldi r16, 1
C:03794 9508         ret



; Poll the BQ77 status (shadow register 0x4F9) and update the protection/error
; flags [Unverified]
C:03796 9110 L995:   lds r17, 0x4F9
C:03798 04F9
C:0379A 7011         andi r17, 1
C:0379C 9120         lds r18, 0x4BB
C:0379E 04BB
C:037A0 D0C3         rcall L1025
C:037A2 F049         breq L996
C:037A4 D03A         rcall L1005
C:037A6 D112         rcall L1046
C:037A8 D35E         rcall L1110
C:037AA D10B         rcall L1043
C:037AC F021         breq L996
C:037AE D032         rcall L1004
C:037B0 D018         rcall L999
C:037B2 FD01         sbrc r16, 1
C:037B4 D01F         rcall L1000
C:037B6 D075 L996:   rcall L1016
C:037B8 FD00         sbrc r16, 0
C:037BA C009         rjmp L997
C:037BC D05B         rcall L1011
C:037BE FF02         sbrs r16, 2
C:037C0 C006         rjmp L997
C:037C2 D205         rcall L1075
C:037C4 6401         ori r16, 65
C:037C6 8307         std Z+7, r16
C:037C8 D00C         rcall L999
C:037CA FD01         sbrc r16, 1
C:037CC D013         rcall L1000
C:037CE D069 L997:   rcall L1016
C:037D0 FF00         sbrs r16, 0
C:037D2 C006         rjmp L998
C:037D4 D027         rcall L1006
C:037D6 F021         breq L998
C:037D8 D04D         rcall L1011
C:037DA FD02         sbrc r16, 2
C:037DC D054         rcall L1014
C:037DE D016         rcall L1002
C:037E0 9508 L998:   ret



C:037E2 E5E6 L999:   ldi r30, 86
C:037E4 E0F6         ldi r31, 6
C:037E6 D00A         rcall L1001
C:037E8 E94F         ldi r20, 159
C:037EA E051         ldi r21, 1
C:037EC D0BF         rcall L1030
C:037EE 9100         lds r16, 0x4BD
C:037F0 04BD
C:037F2 9508         ret



C:037F4 D0BE L1000:  rcall L1031
C:037F6 D002         rcall L1001
C:037F8 ED4E         ldi r20, 222
C:037FA C0B7         rjmp L1029
C:037FC 8106 L1001:  ldd r16, Z+6
C:037FE 8117         ldd r17, Z+7
C:03800 5F0F         subi r16, 255
C:03802 4F1F         sbci r17, 255
C:03804 8306         std Z+6, r16
C:03806 8317         std Z+7, r17
C:03808 94F8         cli
C:0380A 9508         ret



C:0380C D1E0 L1002:  rcall L1075
C:0380E 7F0E         andi r16, 254
C:03810 8307 L1003:  std Z+7, r16
C:03812 9508         ret



C:03814 D1DC L1004:  rcall L1075
C:03816 6001         ori r16, 1
C:03818 CFFB         rjmp L1003
C:0381A ECE4 L1005:  ldi r30, 196
C:0381C E0F4         ldi r31, 4
C:0381E EC61         ldi r22, 193
C:03820 E074         ldi r23, 4
C:03822 9508         ret



C:03824 ECE4 L1006:  ldi r30, 196
C:03826 E0F4         ldi r31, 4
C:03828 8143         ldd r20, Z+3
C:0382A 8154         ldd r21, Z+4
C:0382C D31C         rcall L1110
C:0382E E000         ldi r16, 0
C:03830 C0CA         rjmp L1044
C:03832 D130 L1007:  rcall L1058
C:03834 FF01         sbrs r16, 1
C:03836 C007         rjmp L1008
C:03838 D034         rcall L1016
C:0383A FD01         sbrc r16, 1
C:0383C C004         rjmp L1008
C:0383E D034         rcall L1017
C:03840 F011         breq L1008
C:03842 D01B         rcall L1012
C:03844 D03B         rcall L1018
C:03846 D02D L1008:  rcall L1016
C:03848 FD01         sbrc r16, 1
C:0384A C006         rjmp L1009
C:0384C D013         rcall L1011
C:0384E FF03         sbrs r16, 3
C:03850 C003         rjmp L1009
C:03852 D1BD         rcall L1075
C:03854 6402         ori r16, 66
C:03856 D032         rcall L1018
C:03858 D024 L1009:  rcall L1016
C:0385A FF01         sbrs r16, 1
C:0385C C00A         rjmp L1010
C:0385E D018         rcall L1015
C:03860 F041         breq L1010
C:03862 9100         lds r16, 0x4BF
C:03864 04BF
C:03866 7003         andi r16, 3
C:03868 F421         brne L1010
C:0386A D004         rcall L1011
C:0386C FD03         sbrc r16, 3
C:0386E D00B         rcall L1014
C:03870 D007         rcall L1013
C:03872 9508 L1010:  ret



C:03874 9100 L1011:  lds r16, 0x77D
C:03876 077D
C:03878 9508         ret



C:0387A D1A9 L1012:  rcall L1075
C:0387C 6002         ori r16, 2
C:0387E 9508         ret



C:03880 D1A6 L1013:  rcall L1075
C:03882 7F0D         andi r16, 253
C:03884 CFC5         rjmp L1003
C:03886 D1A3 L1014:  rcall L1075
C:03888 7B0F         andi r16, 191
C:0388A 8307         std Z+7, r16
C:0388C 940C         jmp L1347
C:0388E 251A
C:03890 ECEC L1015:  ldi r30, 204
C:03892 E0F4         ldi r31, 4
C:03894 8143         ldd r20, Z+3
C:03896 8154         ldd r21, Z+4
C:03898 E2E3         ldi r30, 35
C:0389A E0F4         ldi r31, 4
C:0389C D2E6         rcall L1111
C:0389E E001         ldi r16, 1
C:038A0 C092         rjmp L1044
C:038A2 9100 L1016:  lds r16, 0x4BB
C:038A4 04BB
C:038A6 9508         ret



C:038A8 ECEC L1017:  ldi r30, 204
C:038AA E0F4         ldi r31, 4
C:038AC EC62         ldi r22, 194
C:038AE E074         ldi r23, 4
C:038B0 D08D         rcall L1046
C:038B2 E2E3         ldi r30, 35
C:038B4 E0F4         ldi r31, 4
C:038B6 D2D9         rcall L1111
C:038B8 E000         ldi r16, 0
C:038BA C083         rjmp L1043
C:038BC 8307 L1018:  std Z+7, r16
C:038BE E5E6         ldi r30, 86
C:038C0 E0F6         ldi r31, 6
C:038C2 8500         ldd r16, Z+8
C:038C4 8511         ldd r17, Z+9
C:038C6 D180         rcall L1074
C:038C8 8700         std Z+8, r16
C:038CA 8711         std Z+9, r17
C:038CC 94F8         cli
C:038CE EA41         ldi r20, 161
C:038D0 E051         ldi r21, 1
C:038D2 D04C         rcall L1030
C:038D4 9100         lds r16, 0x4F2
C:038D6 04F2
C:038D8 2300         tst r16
C:038DA F021         breq L1019
C:038DC D2BE         rcall L1108
C:038DE 8501         ldd r16, Z+9
C:038E0 6800         ori r16, 128
C:038E2 8701         std Z+9, r16
C:038E4 9508 L1019:  ret



C:038E6 2B01 L1020:  or r16, r17
C:038E8 F439         brne L1021
C:038EA 01FA         movw r31:r30, r21:r20
C:038EC 8100         ld r16, Z
C:038EE 9503         inc r16
C:038F0 8300         st Z, r16
C:038F2 1702         cp r16, r18
C:038F4 F020         brcs L1022
C:038F6 CF4B         rjmp L993
C:038F8 E000 L1021:  ldi r16, 0
C:038FA 01FA         movw r31:r30, r21:r20
C:038FC 8300         st Z, r16
C:038FE E000 L1022:  ldi r16, 0
C:03900 9508         ret



; Poll the BQ77 status register 0x4FB - companion of L995 [Unverified]
C:03902 9110 L1023:  lds r17, 0x4FB
C:03904 04FB
C:03906 7011         andi r17, 1
C:03908 9120         lds r18, 0x4BE
C:0390A 04BE
C:0390C D00D         rcall L1025
C:0390E F059         breq L1024
C:03910 E0EB         ldi r30, 11
C:03912 E0F5         ldi r31, 5
C:03914 EB64         ldi r22, 180
C:03916 E074         ldi r23, 4
C:03918 D02F         rcall L1032
C:0391A D2A7         rcall L1111
C:0391C D052         rcall L1043
C:0391E F019         breq L1024
C:03920 D048         rcall L1038
C:03922 6001         ori r16, 1
C:03924 D019         rcall L1028
C:03926 9508 L1024:  ret



; Bit test helper: computes ((r18 & 1) ^ 1) & (r17 & 1) - Z flag set when
; both input bits are equal [Unverified]
C:03928 7021 L1025:  andi r18, 1
C:0392A E001         ldi r16, 1
C:0392C 2720         eor r18, r16
C:0392E 2312         and r17, r18
C:03930 9508         ret



C:03932 9100 L1026:  lds r16, 0x4FB
C:03934 04FB
C:03936 FF01         sbrs r16, 1
C:03938 C00E         rjmp L1027
C:0393A 9100         lds r16, 0x4BE
C:0393C 04BE
C:0393E FD01         sbrc r16, 1
C:03940 C00A         rjmp L1027
C:03942 E0EE         ldi r30, 14
C:03944 E0F5         ldi r31, 5
C:03946 EB65         ldi r22, 181
C:03948 E074         ldi r23, 4
C:0394A D016         rcall L1032
C:0394C D038         rcall L1041
C:0394E F019         breq L1027
C:03950 D030         rcall L1038
C:03952 6002         ori r16, 2
C:03954 D001         rcall L1028
C:03956 9508 L1027:  ret



C:03958 8702 L1028:  std Z+10, r16
C:0395A D00B         rcall L1031
C:0395C 8502         ldd r16, Z+10
C:0395E 8513         ldd r17, Z+11
C:03960 D133         rcall L1074
C:03962 8702         std Z+10, r16
C:03964 8713         std Z+11, r17
C:03966 94F8         cli
C:03968 EE42         ldi r20, 226
C:0396A E050 L1029:  ldi r21, 0
C:0396C D1D9 L1030:  rcall L1088
C:0396E 9478         sei
C:03970 9508         ret



C:03972 EDE7 L1031:  ldi r30, 215
C:03974 E0F4         ldi r31, 4
C:03976 9508         ret



C:03978 D029 L1032:  rcall L1046
C:0397A E2E7 L1033:  ldi r30, 39
C:0397C E0F4         ldi r31, 4
C:0397E 9508         ret



C:03980 9100 L1034:  lds r16, 0x4BE
C:03982 04BE
C:03984 FD03         sbrc r16, 3
C:03986 C009         rjmp L1035
C:03988 ECE9         ldi r30, 201
C:0398A E0F4         ldi r31, 4
C:0398C EB67         ldi r22, 183
C:0398E E074         ldi r23, 4
C:03990 D07D         rcall L1057
C:03992 D015         rcall L1041
C:03994 F011         breq L1035
C:03996 D00D         rcall L1038
C:03998 D001         rcall L1036
C:0399A 9508 L1035:  ret



C:0399C 6008 L1036:  ori r16, 8
C:0399E 8702         std Z+10, r16
C:039A0 DFE8 L1037:  rcall L1031
C:039A2 8504         ldd r16, Z+12
C:039A4 8515         ldd r17, Z+13
C:039A6 D110         rcall L1074
C:039A8 8704         std Z+12, r16
C:039AA 8715         std Z+13, r17
C:039AC 94F8         cli
C:039AE EE44         ldi r20, 228
C:039B0 CFDC         rjmp L1029
C:039B2 D253 L1038:  rcall L1108
C:039B4 8502 L1039:  ldd r16, Z+10
C:039B6 9508         ret



C:039B8 D009 L1040:  rcall L1046
C:039BA E2E0         ldi r30, 32
C:039BC E0F4         ldi r31, 4
C:039BE D255 L1041:  rcall L1111
C:039C0 E001 L1042:  ldi r16, 1
C:039C2 DEC8 L1043:  rcall L984
C:039C4 C001         rjmp L1045
C:039C6 DED9 L1044:  rcall L989
C:039C8 2300 L1045:  tst r16
C:039CA 9508         ret



C:039CC 8112 L1046:  ldd r17, Z+2
C:039CE 8140         ld r20, Z
C:039D0 8151         ldd r21, Z+1
C:039D2 9508         ret



; BQ77 alert handler: decodes the alert bits and sets flags in 0x4B4..0x4C0
; [Unverified]
C:039D4 93BA L1047:  st -Y, r27
C:039D6 93AA         st -Y, r26
C:039D8 EBA4         ldi r26, 180
C:039DA E0B4         ldi r27, 4
C:039DC D05B         rcall L1058
C:039DE FF04         sbrs r16, 4
C:039E0 C01C         rjmp L1049
C:039E2 D051         rcall L1055
C:039E4 FD04         sbrc r16, 4
C:039E6 C00B         rjmp L1048
C:039E8 E2E7         ldi r30, 39
C:039EA E0F5         ldi r31, 5
C:039EC EC63         ldi r22, 195
C:039EE E074         ldi r23, 4
C:039F0 DFED         rcall L1046
C:039F2 D1C5         rcall L1098
C:039F4 DFE4         rcall L1041
C:039F6 F019         breq L1048
C:039F8 D046         rcall L1055
C:039FA 6100         ori r16, 16
C:039FC 8307         std Z+7, r16
C:039FE D043 L1048:  rcall L1055
C:03A00 FF04         sbrs r16, 4
C:03A02 C00B         rjmp L1049
C:03A04 EC43         ldi r20, 195
C:03A06 E054         ldi r21, 4
C:03A08 9120         lds r18, 0x52A
C:03A0A 052A
C:03A0C D1B4         rcall L1096
C:03A0E DF6B         rcall L1020
C:03A10 2300         tst r16
C:03A12 F019         breq L1049
C:03A14 D038         rcall L1055
C:03A16 7E0F         andi r16, 239
C:03A18 8307         std Z+7, r16
C:03A1A 9100 L1049:  lds r16, 0x4FB
C:03A1C 04FB
C:03A1E FF03         sbrs r16, 3
C:03A20 C00C         rjmp L1050
C:03A22 D02F         rcall L1054
C:03A24 FD03         sbrc r16, 3
C:03A26 C009         rjmp L1050
C:03A28 E1E3         ldi r30, 19
C:03A2A E0F5         ldi r31, 5
C:03A2C EB66         ldi r22, 182
C:03A2E E074         ldi r23, 4
C:03A30 D02D         rcall L1057
C:03A32 DFC5         rcall L1041
C:03A34 F011         breq L1050
C:03A36 D025         rcall L1054
C:03A38 DFB1         rcall L1036
C:03A3A D023 L1050:  rcall L1054
C:03A3C FD03         sbrc r16, 3
C:03A3E C00A         rjmp L1051
C:03A40 DF19         rcall L1011
C:03A42 7003         andi r16, 3
C:03A44 F039         breq L1051
C:03A46 8502         ldd r16, Z+10
C:03A48 6008         ori r16, 8
C:03A4A 8702         std Z+10, r16
C:03A4C 8107         ldd r16, Z+7
C:03A4E 6400         ori r16, 64
C:03A50 8307         std Z+7, r16
C:03A52 DFA6         rcall L1037
C:03A54 D016 L1051:  rcall L1054
C:03A56 FF03         sbrs r16, 3
C:03A58 C011         rjmp L1053
C:03A5A 8503         ldd r16, Z+11
C:03A5C 7003         andi r16, 3
C:03A5E F471         brne L1053
C:03A60 DF09         rcall L1011
C:03A62 7003         andi r16, 3
C:03A64 F029         breq L1052
C:03A66 940E         call L1347
C:03A68 251A
C:03A6A D00D         rcall L1055
C:03A6C 7B0F         andi r16, 191
C:03A6E 8307         std Z+7, r16
C:03A70 8502 L1052:  ldd r16, Z+10
C:03A72 7F07         andi r16, 247
C:03A74 8702         std Z+10, r16
C:03A76 E000         ldi r16, 0
C:03A78 8302         std Z+2, r16
C:03A7A 8303         std Z+3, r16
C:03A7C 91A9 L1053:  ld r26, Y+
C:03A7E 91B9         ld r27, Y+
C:03A80 9508         ret



C:03A82 01FD L1054:  movw r31:r30, r27:r26
C:03A84 CF97         rjmp L1039
C:03A86 01FD L1055:  movw r31:r30, r27:r26
C:03A88 8107 L1056:  ldd r16, Z+7
C:03A8A 9508         ret



C:03A8C DF9F L1057:  rcall L1046
C:03A8E E2EB         ldi r30, 43
C:03A90 E0F4         ldi r31, 4
C:03A92 9508         ret



C:03A94 9100 L1058:  lds r16, 0x4F9
C:03A96 04F9
C:03A98 9508         ret



; React to the BQ77 status in 0x4FB (UV/OV/OC conditions) [Unverified]
C:03A9A 9100 L1059:  lds r16, 0x4FB
C:03A9C 04FB
C:03A9E FF02         sbrs r16, 2
C:03AA0 C01C         rjmp L1061
C:03AA2 DF6B         rcall L1033
C:03AA4 D169         rcall L1097
C:03AA6 E2EB         ldi r30, 43
C:03AA8 E0F4         ldi r31, 4
C:03AAA D1DF         rcall L1111
C:03AAC 0F02         add r16, r18
C:03AAE 1F13         adc r17, r19
C:03AB0 3101         cpi r16, 17
C:03AB2 4217         sbci r17, 39
C:03AB4 F460         brcc L1060
C:03AB6 E1EE         ldi r30, 30
C:03AB8 E0F4         ldi r31, 4
C:03ABA D15E         rcall L1097
C:03ABC E1E1         ldi r30, 17
C:03ABE E0F5         ldi r31, 5
C:03AC0 D1D4         rcall L1111
C:03AC2 1702         cp r16, r18
C:03AC4 0713         cpc r17, r19
C:03AC6 F418         brcc L1060
C:03AC8 DF74         rcall L1038
C:03ACA 6004         ori r16, 4
C:03ACC 8702         std Z+10, r16
C:03ACE D153 L1060:  rcall L1096
C:03AD0 2B01         or r16, r17
C:03AD2 F019         breq L1061
C:03AD4 DF6E         rcall L1038
C:03AD6 7F0B         andi r16, 251
C:03AD8 8702         std Z+10, r16
C:03ADA 9508 L1061:  ret



C:03ADC 2300 L1062:  tst r16
C:03ADE F019         breq L1064
C:03AE0 1712         cp r17, r18
C:03AE2 F41C         brge L1065
C:03AE4 CF0C L1063:  rjmp L1022
C:03AE6 1721 L1064:  cp r18, r17
C:03AE8 F3EC         brlt L1063
C:03AEA CE53 L1065:  rjmp L994
; Protection processing: compares cell voltages against the limits in
; 0x4D1..0x4D6 [Unverified]
C:03AEC 940E L1066:  call Fprlg
C:03AEE 2899
C:03AF0 E5A6         ldi r26, 86
C:03AF2 E0B6         ldi r27, 6
C:03AF4 DFCF         rcall L1058
C:03AF6 FF02         sbrs r16, 2
C:03AF8 C035         rjmp L1069
C:03AFA DED3         rcall L1016
C:03AFC FD02         sbrc r16, 2
C:03AFE C022         rjmp L1068
C:03B00 9120         lds r18, 0x4D1
C:03B02 04D1
C:03B04 D1BB         rcall L1114
C:03B06 F421         brne L1067
C:03B08 9120         lds r18, 0x4D2
C:03B0A 04D2
C:03B0C D064         rcall L1077
C:03B0E F0D1         breq L1068
C:03B10 D05E L1067:  rcall L1075
C:03B12 6004         ori r16, 4
C:03B14 8307         std Z+7, r16
C:03B16 01FD         movw r31:r30, r27:r26
C:03B18 8102         ldd r16, Z+2
C:03B1A 8113         ldd r17, Z+3
C:03B1C D055         rcall L1074
C:03B1E 8302         std Z+2, r16
C:03B20 8313         std Z+3, r17
C:03B22 94F8         cli
C:03B24 E94B         ldi r20, 155
C:03B26 D04E         rcall L1073
C:03B28 9100         lds r16, 0x4BD
C:03B2A 04BD
C:03B2C FF01         sbrs r16, 1
C:03B2E C00A         rjmp L1068
C:03B30 DF20         rcall L1031
C:03B32 8500         ldd r16, Z+8
C:03B34 8511         ldd r17, Z+9
C:03B36 D048         rcall L1074
C:03B38 8700         std Z+8, r16
C:03B3A 8711         std Z+9, r17
C:03B3C 94F8         cli
C:03B3E EE40         ldi r20, 224
C:03B40 E050         ldi r21, 0
C:03B42 DF14         rcall L1030
C:03B44 DEAE L1068:  rcall L1016
C:03B46 FF02         sbrs r16, 2
C:03B48 C00D         rjmp L1069
C:03B4A 9180         lds r24, 0x4D3
C:03B4C 04D3
C:03B4E 9120         lds r18, 0x4D1
C:03B50 04D1
C:03B52 D040         rcall L1076
C:03B54 F039         breq L1069
C:03B56 9120         lds r18, 0x4D2
C:03B58 04D2
C:03B5A D18F         rcall L1113
C:03B5C F019         breq L1069
C:03B5E D037         rcall L1075
C:03B60 7F0B         andi r16, 251
C:03B62 8307         std Z+7, r16
C:03B64 DF97 L1069:  rcall L1058
C:03B66 FF03         sbrs r16, 3
C:03B68 C02A         rjmp L1072
C:03B6A DE9B         rcall L1016
C:03B6C FD03         sbrc r16, 3
C:03B6E C013         rjmp L1071
C:03B70 9120         lds r18, 0x4D4
C:03B72 04D4
C:03B74 D183         rcall L1114
C:03B76 F421         brne L1070
C:03B78 9120         lds r18, 0x4D5
C:03B7A 04D5
C:03B7C D02C         rcall L1077
C:03B7E F059         breq L1071
C:03B80 D026 L1070:  rcall L1075
C:03B82 6008         ori r16, 8
C:03B84 8307         std Z+7, r16
C:03B86 910D         ld r16, X+
C:03B88 911C         ld r17, X
C:03B8A D01E         rcall L1074
C:03B8C 931C         st X, r17
C:03B8E 930E         st -X, r16
C:03B90 94F8         cli
C:03B92 E949         ldi r20, 153
C:03B94 D017         rcall L1073
C:03B96 DE85 L1071:  rcall L1016
C:03B98 FF03         sbrs r16, 3
C:03B9A C011         rjmp L1072
C:03B9C 9180         lds r24, 0x4D6
C:03B9E 04D6
C:03BA0 9120         lds r18, 0x4D4
C:03BA2 04D4
C:03BA4 D017         rcall L1076
C:03BA6 F059         breq L1072
C:03BA8 9120         lds r18, 0x4D5
C:03BAA 04D5
C:03BAC D166         rcall L1113
C:03BAE F039         breq L1072
C:03BB0 9100         lds r16, 0x4BF
C:03BB2 04BF
C:03BB4 7003         andi r16, 3
C:03BB6 F419         brne L1072
C:03BB8 D00A         rcall L1075
C:03BBA 7F07         andi r16, 247
C:03BBC 8307         std Z+7, r16
C:03BBE E0E4 L1072:  ldi r30, 4
C:03BC0 940C         jmp L1516
C:03BC2 28AA
C:03BC4 E051 L1073:  ldi r21, 1
C:03BC6 CED2         rjmp L1030
C:03BC8 5F0F L1074:  subi r16, 255
C:03BCA 4F1F         sbci r17, 255
C:03BCC 9508         ret



C:03BCE EBE4 L1075:  ldi r30, 180
C:03BD0 E0F4         ldi r31, 4
C:03BD2 CF5A         rjmp L1056
C:03BD4 1B28 L1076:  sub r18, r24
C:03BD6 9110 L1077:  lds r17, 0x499
C:03BD8 0499
C:03BDA E000         ldi r16, 0
C:03BDC DF7F L1078:  rcall L1062
C:03BDE CEF4         rjmp L1045
C:03BE0 2F3B L1079:  mov r19, r27
C:03BE2 2E2A         mov r2, r26
C:03BE4 E060         ldi r22, 0
C:03BE6 E6EA         ldi r30, 106
C:03BE8 E0F6         ldi r31, 6
C:03BEA E000         ldi r16, 0
C:03BEC E022         ldi r18, 2
C:03BEE D02E L1080:  rcall L1083
C:03BF0 930D         st X+, r16
C:03BF2 930C         st X, r16
C:03BF4 9563         inc r22
C:03BF6 306A         cpi r22, 10
C:03BF8 F3D0         brcs L1080
C:03BFA 8B04         std Z+20, r16
C:03BFC 8B05         std Z+21, r16
C:03BFE 8B06         std Z+22, r16
C:03C00 8B07         std Z+23, r16
C:03C02 8F00         std Z+24, r16
C:03C04 8F01         std Z+25, r16
C:03C06 8F02         std Z+26, r16
C:03C08 8F03         std Z+27, r16
C:03C0A 8F04         std Z+28, r16
C:03C0C 8F05         std Z+29, r16
C:03C0E 8F06         std Z+30, r16
C:03C10 8F07         std Z+31, r16
C:03C12 E060         ldi r22, 0
C:03C14 D01B L1081:  rcall L1083
C:03C16 910D         ld r16, X+
C:03C18 911C         ld r17, X
C:03C1A D084         rcall L1089
C:03C1C F3D8         brcs L1081
C:03C1E E000         ldi r16, 0
C:03C20 D089         rcall L1090
C:03C22 E010         ldi r17, 0
C:03C24 D07B         rcall L1087
C:03C26 E051         ldi r21, 1
C:03C28 EC44         ldi r20, 196
C:03C2A D07A         rcall L1088
C:03C2C EC46         ldi r20, 198
C:03C2E E051         ldi r21, 1
C:03C30 D077         rcall L1088
C:03C32 EC48         ldi r20, 200
C:03C34 D080         rcall L1091
C:03C36 EC49         ldi r20, 201
C:03C38 D07E         rcall L1091
C:03C3A EC4A         ldi r20, 202
C:03C3C D07C         rcall L1091
C:03C3E EC4B         ldi r20, 203
C:03C40 D07A         rcall L1091
C:03C42 EC4C         ldi r20, 204
C:03C44 D078         rcall L1091
C:03C46 2DA2         mov r26, r2
C:03C48 2FB3 L1082:  mov r27, r19
C:03C4A 9508         ret



C:03C4C 9F62 L1083:  mul r22, r18
C:03C4E 01DF         movw r27:r26, r31:r30
C:03C50 0DA0         add r26, r0
C:03C52 1DB1         adc r27, r1
C:03C54 9508         ret



C:03C56 019D L1084:  movw r19:r18, r27:r26
C:03C58 E060         ldi r22, 0
C:03C5A E6AA         ldi r26, 106
C:03C5C E0B6         ldi r27, 6
C:03C5E E002 L1085:  ldi r16, 2
C:03C60 9F60         mul r22, r16
C:03C62 01F0         movw r31:r30, r1:r0
C:03C64 5FE6         subi r30, 246
C:03C66 4FFB         sbci r31, 251
C:03C68 D069         rcall L1092
C:03C6A 0DE0         add r30, r0
C:03C6C 1DF1         adc r31, r1
C:03C6E 8300         st Z, r16
C:03C70 8311         std Z+1, r17
C:03C72 9563         inc r22
C:03C74 306A         cpi r22, 10
C:03C76 F398         brcs L1085
C:03C78 9100         lds r16, 0x499
C:03C7A 0499
C:03C7C 9300         sts 0x67E, r16
C:03C7E 067E
C:03C80 D07E         rcall L1098
C:03C82 D05C         rcall L1092
C:03C84 8B05         std Z+21, r16
C:03C86 8B16         std Z+22, r17
C:03C88 DE78         rcall L1033
C:03C8A D058         rcall L1092
C:03C8C 8B07         std Z+23, r16
C:03C8E 8F10         std Z+24, r17
C:03C90 E2EB         ldi r30, 43
C:03C92 E0F4         ldi r31, 4
C:03C94 D053         rcall L1092
C:03C96 8F01         std Z+25, r16
C:03C98 8F12         std Z+26, r17
C:03C9A DF99         rcall L1075
C:03C9C 9300         sts 0x685, r16
C:03C9E 0685
C:03CA0 8500         ldd r16, Z+8
C:03CA2 9300         sts 0x686, r16
C:03CA4 0686
C:03CA6 8501         ldd r16, Z+9
C:03CA8 9300         sts 0x687, r16
C:03CAA 0687
C:03CAC 8502         ldd r16, Z+10
C:03CAE 9300         sts 0x688, r16
C:03CB0 0688
C:03CB2 8503         ldd r16, Z+11
C:03CB4 9300         sts 0x689, r16
C:03CB6 0689
C:03CB8 94F8         cli
C:03CBA E060         ldi r22, 0
C:03CBC E002 L1086:  ldi r16, 2
C:03CBE 9F60         mul r22, r16
C:03CC0 01FD         movw r31:r30, r27:r26
C:03CC2 0DE0         add r30, r0
C:03CC4 1DF1         adc r31, r1
C:03CC6 D058         rcall L1097
C:03CC8 D02D         rcall L1089
C:03CCA F3C0         brcs L1086
C:03CCC 9100         lds r16, 0x67E
C:03CCE 067E
C:03CD0 D031         rcall L1090
C:03CD2 01FD         movw r31:r30, r27:r26
C:03CD4 8905         ldd r16, Z+21
C:03CD6 8916         ldd r17, Z+22
C:03CD8 D021         rcall L1087
C:03CDA 8907         ldd r16, Z+23
C:03CDC 8D10         ldd r17, Z+24
C:03CDE E051         ldi r21, 1
C:03CE0 EC44         ldi r20, 196
C:03CE2 D01E         rcall L1088
C:03CE4 8D01         ldd r16, Z+25
C:03CE6 8D12         ldd r17, Z+26
C:03CE8 EC46         ldi r20, 198
C:03CEA E051         ldi r21, 1
C:03CEC D019         rcall L1088
C:03CEE 9100         lds r16, 0x685
C:03CF0 0685
C:03CF2 EC48         ldi r20, 200
C:03CF4 D020         rcall L1091
C:03CF6 9100         lds r16, 0x686
C:03CF8 0686
C:03CFA EC49         ldi r20, 201
C:03CFC D01C         rcall L1091
C:03CFE 9100         lds r16, 0x687
C:03D00 0687
C:03D02 EC4A         ldi r20, 202
C:03D04 D018         rcall L1091
C:03D06 9100         lds r16, 0x688
C:03D08 0688
C:03D0A EC4B         ldi r20, 203
C:03D0C D014         rcall L1091
C:03D0E 9100         lds r16, 0x689
C:03D10 0689
C:03D12 EC4C         ldi r20, 204
C:03D14 D010         rcall L1091
C:03D16 9478         sei
C:03D18 01D9         movw r27:r26, r19:r18
C:03D1A 9508         ret



C:03D1C E051 L1087:  ldi r21, 1
C:03D1E EC42         ldi r20, 194
C:03D20 940C L1088:  jmp Feew2
C:03D22 2560
C:03D24 EA4D L1089:  ldi r20, 173
C:03D26 E051         ldi r21, 1
C:03D28 0D40         add r20, r0
C:03D2A 1D51         adc r21, r1
C:03D2C DFF9         rcall L1088
C:03D2E 9563         inc r22
C:03D30 306A         cpi r22, 10
C:03D32 9508         ret



C:03D34 EC41 L1090:  ldi r20, 193
C:03D36 E051 L1091:  ldi r21, 1
C:03D38 940C         jmp Feew1
C:03D3A 255C
C:03D3C 8100 L1092:  ld r16, Z
C:03D3E 8111         ldd r17, Z+1
C:03D40 01FD         movw r31:r30, r27:r26
C:03D42 9508         ret



; Protection helper (calls L1109) [Unverified]
C:03D44 D08D L1093:  rcall L1109
C:03D46 FD04         sbrc r16, 4
C:03D48 C012         rjmp L1094
C:03D4A 8502         ldd r16, Z+10
C:03D4C FD04         sbrc r16, 4
C:03D4E C00F         rjmp L1094
C:03D50 DE14         rcall L1033
C:03D52 D012         rcall L1097
C:03D54 3809         cpi r16, 137
C:03D56 4113         sbci r17, 19
C:03D58 F050         brcs L1094
C:03D5A D07F         rcall L1108
C:03D5C 8504         ldd r16, Z+12
C:03D5E 9503         inc r16
C:03D60 8704         std Z+12, r16
C:03D62 3302         cpi r16, 50
C:03D64 F038         brcs L1095
C:03D66 8500         ldd r16, Z+8
C:03D68 6100         ori r16, 16
C:03D6A 8700         std Z+8, r16
C:03D6C CF74         rjmp L1084
C:03D6E E000 L1094:  ldi r16, 0
C:03D70 9300         sts 0x4C0, r16
C:03D72 04C0
C:03D74 9508 L1095:  ret



C:03D76 D003 L1096:  rcall L1098
C:03D78 8100 L1097:  ld r16, Z
C:03D7A 8111         ldd r17, Z+1
C:03D7C 9508         ret



C:03D7E E2E5 L1098:  ldi r30, 37
C:03D80 E0F4         ldi r31, 4
C:03D82 9508         ret



; Protection flag processing: threshold compares against 0x4D1..0x4D6, flags
; at 0x4B4+7/+8, persistence via L1084 [Unverified]
C:03D84 940E L1099:  call Fprlg
C:03D86 2899
C:03D88 E080         ldi r24, 0
C:03D8A 9100         lds r16, 0x4FA
C:03D8C 04FA
C:03D8E FF00         sbrs r16, 0
C:03D90 C00F         rjmp L1101
C:03D92 D066         rcall L1109
C:03D94 FD00         sbrc r16, 0
C:03D96 C00B         rjmp L1100
C:03D98 E3E3         ldi r30, 51
C:03D9A E0F5         ldi r31, 5
C:03D9C EB68         ldi r22, 184
C:03D9E E074         ldi r23, 4
C:03DA0 DE0B         rcall L1040
C:03DA2 F031         breq L1101
C:03DA4 D05D         rcall L1109
C:03DA6 6001         ori r16, 1
C:03DA8 8700         std Z+8, r16
C:03DAA E081         ldi r24, 1
C:03DAC C001         rjmp L1101
C:03DAE 8384 L1100:  std Z+4, r24
C:03DB0 9100 L1101:  lds r16, 0x4FA
C:03DB2 04FA
C:03DB4 FF02         sbrs r16, 2
C:03DB6 C019         rjmp L1103
C:03DB8 D053         rcall L1109
C:03DBA FD02         sbrc r16, 2
C:03DBC C016         rjmp L1103
C:03DBE 9120         lds r18, 0x536
C:03DC0 0536
C:03DC2 D05C         rcall L1114
C:03DC4 F079         breq L1102
C:03DC6 D049         rcall L1108
C:03DC8 8105         ldd r16, Z+5
C:03DCA 9503         inc r16
C:03DCC 8305         std Z+5, r16
C:03DCE 9110         lds r17, 0x537
C:03DD0 0537
C:03DD2 1701         cp r16, r17
C:03DD4 F050         brcs L1103
C:03DD6 E000         ldi r16, 0
C:03DD8 8305         std Z+5, r16
C:03DDA 8500         ldd r16, Z+8
C:03DDC 6004         ori r16, 4
C:03DDE 8700         std Z+8, r16
C:03DE0 E081         ldi r24, 1
C:03DE2 C003         rjmp L1103
C:03DE4 E000 L1102:  ldi r16, 0
C:03DE6 9300         sts 0x4B9, r16
C:03DE8 04B9
C:03DEA 9100 L1103:  lds r16, 0x4FA
C:03DEC 04FA
C:03DEE FF06         sbrs r16, 6
C:03DF0 C030         rjmp L1105
C:03DF2 EBA4         ldi r26, 180
C:03DF4 E0B4         ldi r27, 4
C:03DF6 01FD         movw r31:r30, r27:r26
C:03DF8 8500         ldd r16, Z+8
C:03DFA FD06         sbrc r16, 6
C:03DFC C02A         rjmp L1105
C:03DFE E328         ldi r18, 56
C:03E00 E035         ldi r19, 5
C:03E02 E2E0         ldi r30, 32
C:03E04 E0F4         ldi r31, 4
C:03E06 DFB8         rcall L1097
C:03E08 01F9         movw r31:r30, r19:r18
C:03E0A D032         rcall L1112
C:03E0C F0F8         brcs L1104
C:03E0E 01FD         movw r31:r30, r27:r26
C:03E10 8501         ldd r16, Z+9
C:03E12 FD00         sbrc r16, 0
C:03E14 C01B         rjmp L1104
C:03E16 01F9         movw r31:r30, r19:r18
C:03E18 8102         ldd r16, Z+2
C:03E1A 8113         ldd r17, Z+3
C:03E1C DFB0         rcall L1098
C:03E1E D028         rcall L1112
C:03E20 F0A8         brcs L1104
C:03E22 EB6A         ldi r22, 186
C:03E24 E074         ldi r23, 4
C:03E26 9110         lds r17, 0x53E
C:03E28 053E
C:03E2A 01F9         movw r31:r30, r19:r18
C:03E2C 8144         ldd r20, Z+4
C:03E2E 8155         ldd r21, Z+5
C:03E30 D01A         rcall L1110
C:03E32 E2E3         ldi r30, 35
C:03E34 E0F4         ldi r31, 4
C:03E36 8000         ld r0, Z
C:03E38 8011         ldd r1, Z+1
C:03E3A 1920         sub r18, r0
C:03E3C 0931         sbc r19, r1
C:03E3E DDC0         rcall L1042
C:03E40 F041         breq L1105
C:03E42 01FD         movw r31:r30, r27:r26
C:03E44 8500         ldd r16, Z+8
C:03E46 6400         ori r16, 64
C:03E48 8700         std Z+8, r16
C:03E4A C005         rjmp L1106
C:03E4C E000 L1104:  ldi r16, 0
C:03E4E 9300         sts 0x4BA, r16
C:03E50 04BA
C:03E52 FB80 L1105:  bst r24, 0
C:03E54 F40E         brtc L1107
C:03E56 DEFF L1106:  rcall L1084
C:03E58 CEB2 L1107:  rjmp L1072
C:03E5A EBE4 L1108:  ldi r30, 180
C:03E5C E0F4         ldi r31, 4
C:03E5E 9508         ret



C:03E60 DFFC L1109:  rcall L1108
C:03E62 8500         ldd r16, Z+8
C:03E64 9508         ret



C:03E66 E2E0 L1110:  ldi r30, 32
C:03E68 E0F4         ldi r31, 4
C:03E6A 8120 L1111:  ld r18, Z
C:03E6C 8131         ldd r19, Z+1
C:03E6E 9508         ret



C:03E70 8140 L1112:  ld r20, Z
C:03E72 8151         ldd r21, Z+1
C:03E74 1704         cp r16, r20
C:03E76 0715         cpc r17, r21
C:03E78 9508         ret



C:03E7A 0F28 L1113:  add r18, r24
C:03E7C 9110 L1114:  lds r17, 0x499
C:03E7E 0499
C:03E80 E001         ldi r16, 1
C:03E82 CEAC         rjmp L1078
; Protection glue helper [Unverified]
C:03E84 2F3B L1115:  mov r19, r27
C:03E86 2F4A         mov r20, r26
C:03E88 DFE8         rcall L1108
C:03E8A 8503         ldd r16, Z+11
C:03E8C 7003         andi r16, 3
C:03E8E EFAB         ldi r26, 251
C:03E90 E0B4         ldi r27, 4
C:03E92 911C         ld r17, X
C:03E94 7011         andi r17, 1
C:03E96 8522         ldd r18, Z+10
C:03E98 7021         andi r18, 1
C:03E9A 2312         and r17, r18
C:03E9C F039         breq L1116
C:03E9E 2300         tst r16
C:03EA0 F429         brne L1116
C:03EA2 8512         ldd r17, Z+10
C:03EA4 7F1E         andi r17, 254
C:03EA6 8712         std Z+10, r17
C:03EA8 E010         ldi r17, 0
C:03EAA 8310         st Z, r17
C:03EAC 911C L1116:  ld r17, X
C:03EAE FF11         sbrs r17, 1
C:03EB0 C00A         rjmp L1117
C:03EB2 8512         ldd r17, Z+10
C:03EB4 FF11         sbrs r17, 1
C:03EB6 C007         rjmp L1117
C:03EB8 2300         tst r16
C:03EBA F429         brne L1117
C:03EBC 2F01         mov r16, r17
C:03EBE 7F0D         andi r16, 253
C:03EC0 8702         std Z+10, r16
C:03EC2 E000         ldi r16, 0
C:03EC4 8301         std Z+1, r16
C:03EC6 2FA4 L1117:  mov r26, r20
C:03EC8 CEBF         rjmp L1082
; Re-poll and clear BQ77 protection flags (L995/L1047/L1066 sequence)
; [Unverified]
C:03ECA DC65 L1118:  rcall L995
C:03ECC DD83         rcall L1047
C:03ECE DE0E         rcall L1066
C:03ED0 CFD9         rjmp L1115


; 10 ms worker [Unverified AI], called from the main loop (L697) when the
; 10 ms flag (0x6EC bit 0, set by the Timer0 ISR Lit0) was seen. Central
; scheduler: dispatches on the state 0x4FE (0..9) and mode 0x4FC to the
; periodic workers:
;   motor current (L774), gauge (L715), temperature (L700), BQ77 VOUT
;   (L821/L822), buttons (L419), pressure switch + LEDs (L460), SoC display
;   (L564), charge control (L841), charger detect (L830), BQ77 status and
;   protection (L995/L1023/L1047/L1059/L1066/L1093/L1099/L1115/L1118),
;   balancing timers (L661/L663/L673), min/max (L1224), uptime/timeout
;   (L916), tick counters (L1233/L1239/L1246).
; Ends via the epilogue helper jmp L1516.
C:03ED2 940E F10ms:  call Fprlg
C:03ED4 2899
C:03ED6 EDA7         ldi r26, 215 ; X pointer = 0x4D7
C:03ED8 E0B4         ldi r27, 4
C:03EDA D174         rcall L1175
C:03EDC E6EC         ldi r30, 108 ; Z pointer = 0x6C
C:03EDE E0F0         ldi r31, 0
C:03EE0 940C         jmp L1486
C:03EE2 2848
C:03EE4 D196         rcall L1184
C:03EE6 C00E         rjmp L1121
C:03EE8 D18C         rcall L1183
C:03EEA C00C         rjmp L1121
C:03EEC D177         rcall L1178
C:03EEE F0A8         brcs L1124
C:03EF0 D0EA         rcall L1153
C:03EF2 C008         rjmp L1121
C:03EF4 3086         cpi r24, 6
C:03EF6 F008         brcs L1120
C:03EF8 D0DE         rcall L1151
C:03EFA 9100 L1120:  lds r16, 0x4FC
C:03EFC 04FC
C:03EFE 3008         cpi r16, 8
C:03F00 F060         brcs L1124
C:03F02 D0DB         rcall L1152
C:03F04 D157 L1121:  rcall L1172
C:03F06 C0BE         rjmp L1145
C:03F08 3088         cpi r24, 8
C:03F0A F010         brcs L1122
C:03F0C D170         rcall L1180
C:03F0E C001         rjmp L1123
C:03F10 D153 L1122:  rcall L1173
C:03F12 940E L1123:  call L1332
C:03F14 24F1
C:03F16 C0B6         rjmp L1145
C:03F18 D15D         rcall L1177
C:03F1A D14E L1124:  rcall L1173
C:03F1C C0B3         rjmp L1145
C:03F1E D157         rcall L1176
C:03F20 D14B         rcall L1173
C:03F22 940E         call L700
C:03F24 1469
C:03F26 D1F8         rcall L1205
C:03F28 FD04         sbrc r16, 4
C:03F2A C007         rjmp L1125
C:03F2C 01FD         movw r31:r30, r27:r26
C:03F2E 8D04         ldd r16, Z+28
C:03F30 8D15         ldd r17, Z+29
C:03F32 E9EA         ldi r30, 154
C:03F34 E0F4         ldi r31, 4
C:03F36 D23E         rcall L1212
C:03F38 F060         brcs L1126
C:03F3A D10E L1125:  rcall L1162
C:03F3C F119         breq L1129
C:03F3E E1EE         ldi r30, 30
C:03F40 E0F4         ldi r31, 4
C:03F42 8120         ld r18, Z
C:03F44 8131         ldd r19, Z+1
C:03F46 D105         rcall L1161
C:03F48 5408         subi r16, 72
C:03F4A 4F14         sbci r17, 244
C:03F4C 1720         cp r18, r16
C:03F4E 0731         cpc r19, r17
C:03F50 F4C8         brcc L1129
C:03F52 9100 L1126:  lds r16, 0x4FD
C:03F54 04FD
C:03F56 9110         lds r17, 0x504
C:03F58 0504
C:03F5A 1701         cp r16, r17
C:03F5C F470         brcc L1128
C:03F5E E001         ldi r16, 1
C:03F60 9300         sts 0x391, r16
C:03F62 0391
C:03F64 9100 L1127:  lds r16, 0x503
C:03F66 0503
C:03F68 2300         tst r16
C:03F6A F489         brne L1130
C:03F6C D0FB         rcall L1164
C:03F6E 3001         cpi r16, 1
C:03F70 F471         brne L1130
C:03F72 E001         ldi r16, 1
C:03F74 9300         sts 0x501, r16
C:03F76 0501
C:03F78 C011         rjmp L1131
C:03F7A 01FD L1128:  movw r31:r30, r27:r26
C:03F7C 2F01         mov r16, r17
C:03F7E 9503         inc r16
C:03F80 A705         lds r0, 0x75
C:03F82 CFF0         rjmp L1127
C:03F84 E000 L1129:  ldi r16, 0
C:03F86 9300         sts 0x504, r16
C:03F88 0504
C:03F8A 9300         sts 0x391, r16
C:03F8C 0391
C:03F8E 9100 L1130:  lds r16, 0x501
C:03F90 0501
C:03F92 2300         tst r16
C:03F94 D0E7         rcall L1164
C:03F96 F069         breq L1132
C:03F98 2300         tst r16
C:03F9A F069         breq L1133
C:03F9C 01FD L1131:  movw r31:r30, r27:r26
C:03F9E A100         ldd r16, Z+32
C:03FA0 A111         ldd r17, Z+33
C:03FA2 320C         cpi r16, 44
C:03FA4 E021         ldi r18, 1
C:03FA6 0712         cpc r17, r18
C:03FA8 F460         brcc L1134
C:03FAA D231         rcall L1221
C:03FAC A300         lds r0, 0x30
C:03FAE A311         lds r1, 0x31
C:03FB0 C008         rjmp L1134
C:03FB2 2300 L1132:  tst r16
C:03FB4 F431         brne L1134
C:03FB6 E000 L1133:  ldi r16, 0
C:03FB8 9300         sts 0x501, r16
C:03FBA 0501
C:03FBC 01FD         movw r31:r30, r27:r26
C:03FBE A300         lds r0, 0x30
C:03FC0 A301         lds r0, 0x31
C:03FC2 D0D0 L1134:  rcall L1164
C:03FC4 9300         sts 0x503, r16
C:03FC6 0503
C:03FC8 C05D         rjmp L1145
C:03FCA D0F2         rcall L1171
C:03FCC D0F5         rcall L1173
C:03FCE 940E         call L1034
C:03FD0 1CC0
C:03FD2 940E         call L1093
C:03FD4 1EA2
C:03FD6 D26F         rcall L1233
C:03FD8 2300         tst r16
C:03FDA F409         brne L1135
C:03FDC C053         rjmp L1145
C:03FDE D09B L1135:  rcall L1158
C:03FE0 F031         breq L1137
C:03FE2 9100         lds r16, 0x502
C:03FE4 0502
C:03FE6 2300         tst r16
C:03FE8 F009         breq L1136
C:03FEA D060         rcall L1150
C:03FEC D0B8 L1136:  rcall L1163
C:03FEE 940E L1137:  call L916
C:03FF0 1A0A
C:03FF2 2300         tst r16
C:03FF4 F031         breq L1139
C:03FF6 9100         lds r16, 0x502
C:03FF8 0502
C:03FFA 2300         tst r16
C:03FFC F009         breq L1138
C:03FFE D056         rcall L1150
C:04000 D0AE L1138:  rcall L1163
C:04002 9100 L1139:  lds r16, 0x74C
C:04004 074C
C:04006 3004         cpi r16, 4
C:04008 F5E8         brcc L1145
C:0400A 9503         inc r16
C:0400C 9300         sts 0x74C, r16
C:0400E 074C
C:04010 C039         rjmp L1145
C:04012 940E         call L1339
C:04014 24FE
C:04016 D0D0         rcall L1173
C:04018 D270         rcall L1239
C:0401A 2300         tst r16
C:0401C F199         breq L1145
C:0401E D1FA         rcall L1222
C:04020 D0C3         rcall L1170
C:04022 FF07         sbrs r16, 7
C:04024 C010         rjmp L1141
C:04026 9100         lds r16, 0x500
C:04028 0500
C:0402A 9110         lds r17, 0x4F2
C:0402C 04F2
C:0402E 1701         cp r16, r17
C:04030 F038         brcs L1140
C:04032 8100         ld r16, Z
C:04034 770F         andi r16, 127
C:04036 8300         st Z, r16
C:04038 E000         ldi r16, 0
C:0403A 9300         sts 0x500, r16
C:0403C 0500
C:0403E C003         rjmp L1141
C:04040 01FD L1140:  movw r31:r30, r27:r26
C:04042 9503         inc r16
C:04044 A701         lds r0, 0x71
C:04046 D02D L1141:  rcall L1148
C:04048 F041         breq L1142
C:0404A 01FD         movw r31:r30, r27:r26
C:0404C A503         ldd r16, Z+43
C:0404E 9503         inc r16
C:04050 A703         lds r0, 0x73
C:04052 300A         cpi r16, 10
C:04054 F010         brcs L1142
C:04056 D06A         rcall L1159
C:04058 A703         lds r0, 0x73
C:0405A D267 L1142:  rcall L1246
C:0405C 2300         tst r16
C:0405E F091         breq L1145
C:04060 940E         call L663
C:04062 1350
C:04064 C00F         rjmp L1145
C:04066 D0C0         rcall L1179
C:04068 D04D         rcall L1157
C:0406A 9100         lds r16, 0x385
C:0406C 0385
C:0406E 3001         cpi r16, 1
C:04070 F431         brne L1143
C:04072 9A2B         sbi 0x05, 3 ; Turn on all LEDs (3x Battery, 2x sensor-control)
C:04074 9A2C         sbi 0x05, 4
C:04076 9A2D         sbi 0x05, 5
C:04078 9A2E         sbi 0x05, 6
C:0407A 9A2F         sbi 0x05, 7
C:0407C C001         rjmp L1144
C:0407E D03E L1143:  rcall L1156
C:04080 940E L1144:  call L642
C:04082 12B9
C:04084 D09B L1145:  rcall L1174
C:04086 F020         brcs L1146
C:04088 E000         ldi r16, 0
C:0408A 9300         sts 0x4FE, r16
C:0408C 04FE
C:0408E C003         rjmp L1147
C:04090 01FD L1146:  movw r31:r30, r27:r26
C:04092 9503         inc r16
C:04094 A307         lds r0, 0x37
C:04096 D01D L1147:  rcall L1154
C:04098 940E         call L661
C:0409A 133F
C:0409C E0E4         ldi r30, 4
C:0409E 940C         jmp L1516
C:040A0 28AA
C:040A2 E2E7 L1148:  ldi r30, 39
C:040A4 E0F4         ldi r31, 4
C:040A6 D23E L1149:  rcall L1245
C:040A8 2B01         or r16, r17
C:040AA 9508         ret



C:040AC E010 L1150:  ldi r17, 0
C:040AE 01FD         movw r31:r30, r27:r26
C:040B0 D015         rcall L1155
C:040B2 A703         lds r0, 0x73
C:040B4 9508         ret



C:040B6 E006 L1151:  ldi r16, 6
C:040B8 C09F         rjmp L1181
C:040BA E007 L1152:  ldi r16, 7
C:040BC D09F         rcall L1182
C:040BE E007         ldi r16, 7
C:040C0 D09B         rcall L1181
C:040C2 E008         ldi r16, 8
C:040C4 9508         ret



C:040C6 E005 L1153:  ldi r16, 5
C:040C8 D099         rcall L1182
C:040CA E005         ldi r16, 5
C:040CC D095         rcall L1181
C:040CE E006         ldi r16, 6
C:040D0 9508         ret



; 10 ms helper: averaging step via L1229 [Unverified]
C:040D2 D1D4 L1154:  rcall L1229
C:040D4 940E         call L841
C:040D6 1846
C:040D8 940C         jmp L1026
C:040DA 1C99
C:040DC 8546 L1155:  ldd r20, Z+14
C:040DE 8557         ldd r21, Z+15
C:040E0 8960         ldd r22, Z+16
C:040E2 8971         ldd r23, Z+17
C:040E4 0F40         add r20, r16
C:040E6 1F51         adc r21, r17
C:040E8 1F61         adc r22, r17
C:040EA 1F71         adc r23, r17
C:040EC 8746         std Z+14, r20
C:040EE 8757         std Z+15, r21
C:040F0 8B60         std Z+16, r22
C:040F2 8B71         std Z+17, r23
C:040F4 94F8         cli
C:040F6 018A         movw r17:r16, r21:r20
C:040F8 019B         movw r19:r18, r23:r22
C:040FA C025         rjmp L1160
C:040FC 940E L1156:  call L460
C:040FE 0DFE
C:04100 940C         jmp L564
C:04102 1066
; 10 ms helper (calls L1007) [Unverified]
C:04104 940E L1157:  call L1007
C:04106 1C19
C:04108 940E         call L1023
C:0410A 1C81
C:0410C 940E         call L1059
C:0410E 1D4D
C:04110 940E         call L419
C:04112 0D1D
C:04114 C18E         rjmp L1224
C:04116 940E L1158:  call L1118
C:04118 1F65
C:0411A 940E         call L1099
C:0411C 1EC2
C:0411E D14F         rcall L1214
C:04120 D0FE         rcall L1206
C:04122 D023         rcall L1165
C:04124 940E         call L926
C:04126 1A41
C:04128 2300         tst r16
C:0412A 9508         ret



C:0412C 8506 L1159:  ldd r16, Z+14
C:0412E 8517         ldd r17, Z+15
C:04130 8920         ldd r18, Z+16
C:04132 8931         ldd r19, Z+17
C:04134 5F06         subi r16, 246
C:04136 4F1F         sbci r17, 255
C:04138 4F2F         sbci r18, 255
C:0413A 4F3F         sbci r19, 255
C:0413C 8706         std Z+14, r16
C:0413E 8717         std Z+15, r17
C:04140 8B20         std Z+16, r18
C:04142 8B31         std Z+17, r19
C:04144 94F8         cli
C:04146 EE46 L1160:  ldi r20, 230
C:04148 E050         ldi r21, 0
C:0414A 940E         call Feew4
C:0414C 2567
C:0414E 9478         sei
C:04150 C1E0         rjmp L1241
C:04152 E9EA L1161:  ldi r30, 154
C:04154 E0F4         ldi r31, 4
C:04156 C1E6         rjmp L1245
C:04158 E2E5 L1162:  ldi r30, 37
C:0415A E0F4         ldi r31, 4
C:0415C CFA4         rjmp L1149
C:0415E E000 L1163:  ldi r16, 0
C:04160 940C         jmp L953
C:04162 1ACB
C:04164 9100 L1164:  lds r16, 0x391
C:04166 0391
C:04168 9508         ret



C:0416A 9100 L1165:  lds r16, 0x4BC
C:0416C 04BC
C:0416E 2300         tst r16
C:04170 F471         brne L1166
C:04172 D0D2         rcall L1205
C:04174 7804         andi r16, 132
C:04176 F459         brne L1166
C:04178 9100         lds r16, 0x4BB
C:0417A 04BB
C:0417C 7B0D         andi r16, 189
C:0417E F439         brne L1166
C:04180 9100         lds r16, 0x4BF
C:04182 04BF
C:04184 7003         andi r16, 3
C:04186 F039         breq L1167
C:04188 DFED         rcall L1164
C:0418A 2300         tst r16
C:0418C F421         brne L1167
C:0418E E040 L1166:  ldi r20, 0
C:04190 D007         rcall L1169
C:04192 7E0F         andi r16, 239
C:04194 C003         rjmp L1168
C:04196 E044 L1167:  ldi r20, 4
C:04198 D003         rcall L1169
C:0419A 6100         ori r16, 16
C:0419C 8300 L1168:  st Z, r16
C:0419E 9508         ret



C:041A0 E050 L1169:  ldi r21, 0
C:041A2 E021         ldi r18, 1
C:041A4 E030         ldi r19, 0
C:041A6 D084         rcall L1197
C:041A8 EBED L1170:  ldi r30, 189
C:041AA E0F4         ldi r31, 4
C:041AC 8100         ld r16, Z
C:041AE 9508         ret



C:041B0 940C L1171:  jmp L774
C:041B2 164C
C:041B4 940C L1172:  jmp L1328
C:041B6 24E3
C:041B8 940C L1173:  jmp L715
C:041BA 14D5
C:041BC 9100 L1174:  lds r16, 0x4FE
C:041BE 04FE
C:041C0 3009         cpi r16, 9
C:041C2 9508         ret



; Load ???
C:041C4 9180 L1175:  lds r24, 0x4FC
C:041C6 04FC
C:041C8 9100         lds r16, 0x4FE
C:041CA 04FE
C:041CC 9508         ret



C:041CE 940E L1176:  call L822
C:041D0 17B2
C:041D2 C079         rjmp L1199
C:041D4 940E L1177:  call L821
C:041D6 17AD
C:041D8 940C         jmp L1336
C:041DA 24F7
C:041DC E004 L1178:  ldi r16, 4
C:041DE D00C         rcall L1181
C:041E0 9100         lds r16, 0x4FC
C:041E2 04FC
C:041E4 3006         cpi r16, 6
C:041E6 9508         ret



C:041E8 E000 L1179:  ldi r16, 0
C:041EA D008         rcall L1182
C:041EC C064         rjmp L1198
C:041EE E008 L1180:  ldi r16, 8
C:041F0 D003         rcall L1181
C:041F2 E009         ldi r16, 9
C:041F4 D003         rcall L1182
C:041F6 E009         ldi r16, 9
C:041F8 940C L1181:  jmp L753
C:041FA 15EE
C:041FC 940E L1182:  call L1328
C:041FE 24E3
C:04200 CFDB         rjmp L1173
C:04202 E002 L1183:  ldi r16, 2
C:04204 DFF9         rcall L1181
C:04206 E003         ldi r16, 3
C:04208 DFF9         rcall L1182
C:0420A E003         ldi r16, 3
C:0420C DFF5         rcall L1181
C:0420E E004         ldi r16, 4
C:04210 9508         ret



C:04212 E000 L1184:  ldi r16, 0
C:04214 DFF1         rcall L1181
C:04216 E001         ldi r16, 1
C:04218 DFF1         rcall L1182
C:0421A E001         ldi r16, 1
C:0421C DFED         rcall L1181
C:0421E E002         ldi r16, 2
C:04220 9508         ret



C:04222 D077 L1185:  rcall L1204
C:04224 D0F1         rcall L1220
C:04226 D06D         rcall L1202
C:04228 8922         ldd r18, Z+18
C:0422A 8933         ldd r19, Z+19
C:0422C D0C5         rcall L1213
C:0422E F0F0         brcs L1186
C:04230 8904         ldd r16, Z+20
C:04232 8915         ldd r17, Z+21
C:04234 E2A5         ldi r26, 37
C:04236 E0B4         ldi r27, 4
C:04238 912D         ld r18, X+
C:0423A 913C         ld r19, X
C:0423C D0BD         rcall L1213
C:0423E F0B0         brcs L1186
C:04240 EBAD         ldi r26, 189
C:04242 E0B4         ldi r27, 4
C:04244 910C         ld r16, X
C:04246 FD02         sbrc r16, 2
C:04248 C011         rjmp L1186
C:0424A A500         ldd r16, Z+40
C:0424C 9503         inc r16
C:0424E A700         lds r0, 0x70
C:04250 8916         ldd r17, Z+22
C:04252 1701         cp r16, r17
C:04254 F068         brcs L1187
C:04256 910C         ld r16, X
C:04258 6004         ori r16, 4
C:0425A 930C         st X, r16
C:0425C D163         rcall L1245
C:0425E D15B         rcall L1242
C:04260 94F8         cli
C:04262 ED48         ldi r20, 216
C:04264 D0A2         rcall L1211
C:04266 940E         call L682 ; uses carry from caller
C:04268 13E0
C:0426A C002         rjmp L1187
C:0426C E000 L1186:  ldi r16, 0
C:0426E A700         lds r0, 0x70
C:04270 C04D L1187:  rjmp L1203
C:04272 3008 L1188:  cpi r16, 8
C:04274 F448         brcc L1189
C:04276 2F40         mov r20, r16
C:04278 E001         ldi r16, 1
C:0427A E010         ldi r17, 0
C:0427C 940E         call Fshln
C:0427E 2574
C:04280 01A8         movw r21:r20, r17:r16
C:04282 D012         rcall L1194
C:04284 E042         ldi r20, 2
C:04286 C003         rjmp L1190
C:04288 F429 L1189:  brne L1191
C:0428A D00C         rcall L1193
C:0428C E442         ldi r20, 66
C:0428E E050 L1190:  ldi r21, 0
C:04290 E023         ldi r18, 3
C:04292 C00D         rjmp L1196
C:04294 3009 L1191:  cpi r16, 9
C:04296 F429         brne L1192
C:04298 D005         rcall L1193
C:0429A E842         ldi r20, 130
C:0429C E050         ldi r21, 0
C:0429E E023         ldi r18, 3
C:042A0 D004         rcall L1195
C:042A2 9508 L1192:  ret



C:042A4 E040 L1193:  ldi r20, 0
C:042A6 E050         ldi r21, 0
C:042A8 E024 L1194:  ldi r18, 4
C:042AA E030 L1195:  ldi r19, 0
C:042AC C001         rjmp L1197
C:042AE E030 L1196:  ldi r19, 0
C:042B0 E002 L1197:  ldi r16, 2
C:042B2 940C         jmp L216
C:042B4 05FE
C:042B6 E043 L1198:  ldi r20, 3
C:042B8 E050         ldi r21, 0
C:042BA 019A         movw r19:r18, r21:r20
C:042BC DFF9         rcall L1197
C:042BE E040         ldi r20, 0
C:042C0 E050         ldi r21, 0
C:042C2 E024         ldi r18, 4
C:042C4 CFF4         rjmp L1196
C:042C6 D025 L1199:  rcall L1204
C:042C8 D027         rcall L1205
C:042CA FF01         sbrs r16, 1
C:042CC C015         rjmp L1200
C:042CE E2EB         ldi r30, 43
C:042D0 E0F5         ldi r31, 5
C:042D2 D017         rcall L1202
C:042D4 D06F         rcall L1212
C:042D6 F080         brcs L1200
C:042D8 E2A3         ldi r26, 35
C:042DA E0B4         ldi r27, 4
C:042DC 912D         ld r18, X+
C:042DE 913C         ld r19, X
C:042E0 1B02         sub r16, r18
C:042E2 0B13         sbc r17, r19
C:042E4 8122         ldd r18, Z+2
C:042E6 8133         ldd r19, Z+3
C:042E8 D067         rcall L1213
C:042EA F030         brcs L1200
C:042EC 9100         lds r16, 0x422
C:042EE 0422
C:042F0 DFC0         rcall L1188
C:042F2 DF5A         rcall L1170
C:042F4 6008         ori r16, 8
C:042F6 C003         rjmp L1201
C:042F8 DFDE L1200:  rcall L1198
C:042FA DF56         rcall L1170
C:042FC 7F07         andi r16, 247
C:042FE 8300 L1201:  st Z, r16
C:04300 C005         rjmp L1203
C:04302 E2A0 L1202:  ldi r26, 32
C:04304 E0B4         ldi r27, 4
C:04306 910D         ld r16, X+
C:04308 911C         ld r17, X
C:0430A 9508         ret



C:0430C 91A9 L1203:  ld r26, Y+
C:0430E 91B9         ld r27, Y+
C:04310 9508         ret



C:04312 93BA L1204:  st -Y, r27
C:04314 93AA         st -Y, r26
C:04316 9508         ret



C:04318 9100 L1205:  lds r16, 0x4BD
C:0431A 04BD
C:0431C 9508         ret



C:0431E DFF9 L1206:  rcall L1204
C:04320 EDA7         ldi r26, 215
C:04322 E0B4         ldi r27, 4
C:04324 DFF9         rcall L1205
C:04326 FF01         sbrs r16, 1
C:04328 C01C         rjmp L1207
C:0432A DF7B         rcall L1185
C:0432C 01FD         movw r31:r30, r27:r26
C:0432E A102         ldd r16, Z+34
C:04330 FF07         sbrs r16, 7
C:04332 C037         rjmp L1209
C:04334 8D06         ldd r16, Z+30
C:04336 8D17         ldd r17, Z+31
C:04338 8D21         ldd r18, Z+25
C:0433A 8D32         ldd r19, Z+26
C:0433C D03D         rcall L1213
C:0433E F188         brcs L1209
C:04340 EBEB         ldi r30, 187
C:04342 E0F4         ldi r31, 4
C:04344 8100         ld r16, Z
C:04346 FD07         sbrc r16, 7
C:04348 C02C         rjmp L1209
C:0434A 6800         ori r16, 128
C:0434C 8300         st Z, r16
C:0434E 01FD         movw r31:r30, r27:r26
C:04350 8104         ldd r16, Z+4
C:04352 8115         ldd r17, Z+5
C:04354 D05C         rcall L1221
C:04356 8304         std Z+4, r16
C:04358 8315         std Z+5, r17
C:0435A 94F8         cli
C:0435C ED4C         ldi r20, 220
C:0435E D025         rcall L1211
C:04360 C020         rjmp L1209
C:04362 01FD L1207:  movw r31:r30, r27:r26
C:04364 A102         ldd r16, Z+34
C:04366 FF07         sbrs r16, 7
C:04368 C00C         rjmp L1208
C:0436A 9100         lds r16, 0x4BB
C:0436C 04BB
C:0436E FF07         sbrs r16, 7
C:04370 C008         rjmp L1208
C:04372 DFD2         rcall L1205
C:04374 FF00         sbrs r16, 0
C:04376 C005         rjmp L1208
C:04378 EBEB         ldi r30, 187
C:0437A E0F4         ldi r31, 4
C:0437C 8100         ld r16, Z
C:0437E 770F         andi r16, 127
C:04380 8300         st Z, r16
C:04382 E000 L1208:  ldi r16, 0
C:04384 9300         sts 0x4FF, r16
C:04386 04FF
C:04388 DFC7         rcall L1205
C:0438A FF02         sbrs r16, 2
C:0438C C00A         rjmp L1209
C:0438E D00A         rcall L1210
C:04390 D0C9         rcall L1245
C:04392 01FD         movw r31:r30, r27:r26
C:04394 8927         ldd r18, Z+23
C:04396 8D30         ldd r19, Z+24
C:04398 D00F         rcall L1213
C:0439A F418         brcc L1209
C:0439C DF05         rcall L1170
C:0439E 7F0B         andi r16, 251
C:043A0 8300         st Z, r16
C:043A2 CFB4 L1209:  rjmp L1203
C:043A4 E2E0 L1210:  ldi r30, 32
C:043A6 E0F4         ldi r31, 4
C:043A8 9508         ret



; EEPROM write helper (block select in r21) [Unverified]
C:043AA E050 L1211:  ldi r21, 0
C:043AC 940E         call Feew2
C:043AE 2560
C:043B0 9478         sei
C:043B2 9508         ret



C:043B4 8120 L1212:  ld r18, Z
C:043B6 8131         ldd r19, Z+1
C:043B8 1702 L1213:  cp r16, r18
C:043BA 0713         cpc r17, r19
C:043BC 9508         ret



C:043BE 9100 L1214:  lds r16, 0x4BF
C:043C0 04BF
C:043C2 7003         andi r16, 3
C:043C4 F059         breq L1216
C:043C6 DE6D         rcall L1148
C:043C8 F421         brne L1215
C:043CA E2EB         ldi r30, 43
C:043CC E0F4         ldi r31, 4
C:043CE DE6B         rcall L1149
C:043D0 F029         breq L1216
C:043D2 DEEA L1215:  rcall L1170
C:043D4 7F0D         andi r16, 253
C:043D6 8300         st Z, r16
C:043D8 6001         ori r16, 1
C:043DA C012         rjmp L1218
C:043DC DEBD L1216:  rcall L1162
C:043DE F089         breq L1219
C:043E0 DF9B         rcall L1205
C:043E2 FD01         sbrc r16, 1
C:043E4 C009         rjmp L1217
C:043E6 D010         rcall L1220
C:043E8 8102         ldd r16, Z+2
C:043EA 8113         ldd r17, Z+3
C:043EC D010         rcall L1221
C:043EE 8302         std Z+2, r16
C:043F0 8313         std Z+3, r17
C:043F2 94F8         cli
C:043F4 ED4A         ldi r20, 218
C:043F6 DFD9         rcall L1211
C:043F8 DED7 L1217:  rcall L1170
C:043FA 7F0E         andi r16, 254
C:043FC 8300         st Z, r16
C:043FE 6002         ori r16, 2
C:04400 CECD L1218:  rjmp L1168
C:04402 DED2 L1219:  rcall L1170
C:04404 7F0C         andi r16, 252
C:04406 CFFC         rjmp L1218
C:04408 EDE7 L1220:  ldi r30, 215
C:0440A E0F4         ldi r31, 4
C:0440C 9508         ret



C:0440E 5F0F L1221:  subi r16, 255
C:04410 4F1F         sbci r17, 255
C:04412 9508         ret



C:04414 DF81 L1222:  rcall L1205
C:04416 FF01         sbrs r16, 1
C:04418 C007         rjmp L1223
C:0441A DFF6         rcall L1220
C:0441C 8D06         ldd r16, Z+30
C:0441E 8D17         ldd r17, Z+31
C:04420 DFF6         rcall L1221
C:04422 8F06         std Z+30, r16
C:04424 8F17         std Z+31, r17
C:04426 9508         ret



C:04428 E000 L1223:  ldi r16, 0
C:0442A DFEE         rcall L1220
C:0442C 8F06         std Z+30, r16
C:0442E 8F07         std Z+31, r16
C:04430 9508         ret



; Update the running min/max statistics (via L1244) [Unverified]
C:04432 D076 L1224:  rcall L1244
C:04434 E2E3         ldi r30, 35
C:04436 E0F4         ldi r31, 4
C:04438 D070         rcall L1243
C:0443A DFB4         rcall L1210
C:0443C D06E         rcall L1243
C:0443E E000         ldi r16, 0
C:04440 9300         sts 0x422, r16
C:04442 0422
C:04444 E001         ldi r16, 1
C:04446 C015         rjmp L1228
C:04448 D02E L1225:  rcall L1232
C:0444A DFAC         rcall L1210
C:0444C 8140         ld r20, Z
C:0444E 8151         ldd r21, Z+1
C:04450 1742         cp r20, r18
C:04452 0753         cpc r21, r19
C:04454 F420         brcc L1226
C:04456 8320         st Z, r18
C:04458 8331         std Z+1, r19
C:0445A 9300         sts 0x422, r16
C:0445C 0422
C:0445E E2E3 L1226:  ldi r30, 35
C:04460 E0F4         ldi r31, 4
C:04462 8140         ld r20, Z
C:04464 8151         ldd r21, Z+1
C:04466 1724         cp r18, r20
C:04468 0735         cpc r19, r21
C:0446A F410         brcc L1227
C:0446C 8320         st Z, r18
C:0446E 8331         std Z+1, r19
C:04470 9503 L1227:  inc r16
C:04472 9110 L1228:  lds r17, 0x4FC
C:04474 04FC
C:04476 1701         cp r16, r17
C:04478 F338         brcs L1225
C:0447A 9508         ret



; Running-average update helper (via L1244) [Unverified]
C:0447C D051 L1229:  rcall L1244
C:0447E E1EE         ldi r30, 30
C:04480 E0F4         ldi r31, 4
C:04482 D04B         rcall L1243
C:04484 E001         ldi r16, 1
C:04486 C00A         rjmp L1231
C:04488 D00E L1230:  rcall L1232
C:0448A E1EE         ldi r30, 30
C:0448C E0F4         ldi r31, 4
C:0448E 8140         ld r20, Z
C:04490 8151         ldd r21, Z+1
C:04492 0F42         add r20, r18
C:04494 1F53         adc r21, r19
C:04496 8340         st Z, r20
C:04498 8351         std Z+1, r21
C:0449A 9503         inc r16
C:0449C 9110 L1231:  lds r17, 0x4FC
C:0449E 04FC
C:044A0 1701         cp r16, r17
C:044A2 F390         brcs L1230
C:044A4 9508         ret



C:044A6 E012 L1232:  ldi r17, 2
C:044A8 9F01         mul r16, r17
C:044AA 01F0         movw r31:r30, r1:r0
C:044AC 5FE6         subi r30, 246
C:044AE 4FFB         sbci r31, 251
C:044B0 8120         ld r18, Z
C:044B2 8131         ldd r19, Z+1
C:044B4 9508         ret



; 10 ms housekeeping helper (Z = 0x625) [Unverified]
C:044B6 E2E5 L1233:  ldi r30, 37
C:044B8 E0F5         ldi r31, 5
C:044BA 8101         ldd r16, Z+1
C:044BC 300A         cpi r16, 10
C:044BE F0C0         brcs L1237
C:044C0 E000         ldi r16, 0
C:044C2 8301         std Z+1, r16
C:044C4 9100         lds r16, 0x77C
C:044C6 077C
C:044C8 2300         tst r16
C:044CA F021         breq L1234
C:044CC E000         ldi r16, 0
C:044CE 9300         sts 0x77C, r16
C:044D0 077C
C:044D2 C00C         rjmp L1235
C:044D4 9100 L1234:  lds r16, 0x383
C:044D6 0383
C:044D8 2300         tst r16
C:044DA F049         breq L1236
C:044DC 8100         ld r16, Z
C:044DE 9503         inc r16
C:044E0 8300         st Z, r16
C:044E2 3103         cpi r16, 19
C:044E4 F020         brcs L1236
C:044E6 E000         ldi r16, 0
C:044E8 9300         sts 0x383, r16
C:044EA 0383
C:044EC 8300 L1235:  st Z, r16
C:044EE C003 L1236:  rjmp L1238
C:044F0 9503 L1237:  inc r16
C:044F2 8301         std Z+1, r16
C:044F4 C00E         rjmp L1241
C:044F6 E001 L1238:  ldi r16, 1
C:044F8 9508         ret



; 10 ms housekeeping helper (Z = 0x6E8) [Unverified]
C:044FA EEE8 L1239:  ldi r30, 232
C:044FC E0F6         ldi r31, 6
C:044FE D012         rcall L1245
C:04500 3508         cpi r16, 88
C:04502 E022         ldi r18, 2
C:04504 0712         cpc r17, r18
C:04506 F020         brcs L1240
C:04508 E000         ldi r16, 0
C:0450A 8300         st Z, r16
C:0450C 8301         std Z+1, r16
C:0450E CFF3         rjmp L1238
C:04510 D002 L1240:  rcall L1242
C:04512 E000 L1241:  ldi r16, 0
C:04514 9508         ret



; EEPROM address increment helper (subi r16, 255 = +1).
C:04516 5F0F L1242:  subi r16, 255
C:04518 4F1F         sbci r17, 255
C:0451A 8300 L1243:  st Z, r16
C:0451C 8311         std Z+1, r17
C:0451E 9508         ret



C:04520 E0EA L1244:  ldi r30, 10
C:04522 E0F4         ldi r31, 4
C:04524 8100 L1245:  ld r16, Z
C:04526 8111         ldd r17, Z+1
C:04528 9508         ret



; Handles the 0x6EA soft counter (initialized from 0x69D; ~0.3 s tick)
; [Unverified]
C:0452A 9100 L1246:  lds r16, 0x6EA
C:0452C 06EA
C:0452E 310E         cpi r16, 30
C:04530 F020         brcs L1247
C:04532 E000         ldi r16, 0
C:04534 9300         sts 0x6EA, r16
C:04536 06EA
C:04538 CFDE         rjmp L1238
C:0453A 9503 L1247:  inc r16
C:0453C 9300         sts 0x6EA, r16
C:0453E 06EA
C:04540 CFE8         rjmp L1241



; TIMER0 COMPA interrupt
; timer 0 compare match interrupt (every 1 ms)
C:04542 93FA Lit0:   st -Y, r31 ; stack away registers
C:04544 93EA         st -Y, r30
C:04546 931A         st -Y, r17
C:04548 930A         st -Y, r16
C:0454A B71F         in r17, 0x3F ; SREG
C:0454C 9100         lds r16, 0x6EB
C:0454E 06EB
C:04550 2300         tst r16
C:04552 F449         brne L1249 ; Skip if r16 is not zero.
C:04554 E009         ldi r16, 9
C:04556 9300         sts 0x6EB, r16 ; reset counter to 9
C:04558 06EB
C:0455A EEEB         ldi r30, 235 ; set Z register 0x06EB
C:0455C E0F6         ldi r31, 6
C:0455E 8101         ldd r16, Z+1 ; load SRAM:0x6EB
C:04560 6001         ori r16, 1 ; r16 = 0x1001 | 0x1
C:04562 8301         std Z+1, r16 ; store to SRAM:0x6EC
C:04564 C003         rjmp L1250
C:04566 950A L1249:  dec r16 ; decrement counter
C:04568 9300         sts 0x6EB, r16
C:0456A 06EB
C:0456C BF1F L1250:  out 0x3F, r17 ; SREG
C:0456E 9109         ld r16, Y+
C:04570 9119         ld r17, Y+
C:04572 91E9         ld r30, Y+
C:04574 91F9         ld r31, Y+
C:04576 9518         reti



; Timer 2 overflow interrupt
C:04578 931A L1251:  st -Y, r17 ; Save used registers (r16, r17)
C:0457A 930A         st -Y, r16
C:0457C B71F         in r17, 0x3F ; save SREG
C:0457E 9100         lds r16, 0x6EE; 3 instructions for incrementing 0x6EE
C:04580 06EE
C:04582 9503         inc r16
C:04584 9300         sts 0x6EE, r16
C:04586 06EE
C:04588 3400         cpi r16, 64
C:0458A F030         brcs L1252 ; skip to L1252 unless counter r16 >= 64
C:0458C E001         ldi r16, 1 ; set flag
C:0458E 9300         sts 0x6EF, r16
C:04590 06EF
C:04592 E000         ldi r16, 0 ; reset counter
C:04594 9300         sts 0x6EE, r16
C:04596 06EE
C:04598 BF1F L1252:  out 0x3F, r17 ; restore SREG
C:0459A 9109         ld r16, Y+
C:0459C 9119         ld r17, Y+
C:0459E 9518         reti


; setup timer 0
C:045A0 E70C Ft0set: ldi r16, 124
C:045A2 BD07         out 0x27, r16 ; OCR0A timer 0 output compare register A
C:045A4 E002         ldi r16, 2
C:045A6 BD04         out 0x24, r16 ; TCCR0A
C:045A8 E003         ldi r16, 3
C:045AA BD05         out 0x25, r16 ; TCCR0B
C:045AC E002         ldi r16, 2 ; Enable Output Compare match A interrupt
C:045AE 9300         sts 0x6E, r16 ; TIMSK0 (Timer/Counter 0 Interrupt mask)
C:045B0 006E
C:045B2 9508         ret



; Set Timer1 PWM period (top value).
; Input: r16 = PWM frequency in kHz (accepted 1..40).
; Effect: ICR1 = 16000 / r16 (16-bit signed division via L1370).
; With r16 = 40 -> ICR1 = 400 -> 20 kHz fast PWM at the 8 MHz timer clock.
C:045B4 2F10 L1254:  mov r17, r16
C:045B6 951A         dec r17
C:045B8 3218         cpi r17, 40
C:045BA F450         brcc L1255
C:045BC 2F40         mov r20, r16
C:045BE E050         ldi r21, 0
C:045C0 E800         ldi r16, 128
C:045C2 E31E         ldi r17, 62
C:045C4 940E         call L1370
C:045C6 2592
C:045C8 9310         sts 0x87, r17 ; ICR1H (Timer/Counter 1 Input capture register high byte)
C:045CA 0087
C:045CC 9300         sts 0x86, r16 ; ICR1H (Timer/Counter 1 Input capture register high byte)
C:045CE 0086
C:045D0 9508 L1255:  ret



; Set vacuum motor PWM duty cycle (OCR1A, pin PB1).
; Input: float duty in percent in r19:r16 (e.g. 1.0).
; Effect: OCR1A = ICR1 * duty / 100 using float math (L1260/L1261);
; duties >= 100 are rejected (compare in L1260, branch to L1257).
C:045D2 D011 L1256:  rcall L1260
C:045D4 F428         brcc L1257
C:045D6 D01D         rcall L1261
C:045D8 9310         sts 0x89, r17
C:045DA 0089
C:045DC 9300         sts 0x88, r16
C:045DE 0088
C:045E0 E0E4 L1257:  ldi r30, 4
C:045E2 940C         jmp L1516
C:045E4 28AA
; Set brush motor PWM duty cycle (OCR1B, pin PB2). Same convention as L1256:
; Input float duty in percent in r19:r16, output OCR1B = ICR1 * duty / 100.
C:045E6 D007 L1258:  rcall L1260
C:045E8 F428         brcc L1259
C:045EA D013         rcall L1261
C:045EC 9310         sts 0x8B, r17
C:045EE 008B
C:045F0 9300         sts 0x8A, r16
C:045F2 008A
C:045F4 CFF5 L1259:  rjmp L1257
; Duty helper: compares the float duty (r19:r16) against 100.0f via the float
; compare L1475; branch flags decide whether the duty is applied.
C:045F6 940E L1260:  call Fprlg
C:045F8 2899
C:045FA 01C8         movw r25:r24, r17:r16
C:045FC 01D9         movw r27:r26, r19:r18
C:045FE 9000         lds r0, 0x86
C:04600 0086
C:04602 9010         lds r1, 0x87
C:04604 0087
C:04606 E041         ldi r20, 1
C:04608 E050         ldi r21, 0
C:0460A EC68         ldi r22, 200
C:0460C E472         ldi r23, 66
C:0460E 940C         jmp L1475
C:04610 281F
; Duty math: float(ICR1) * duty / 100.0f, rounded to an integer in r17:r16
; (int->float L1401, float mul L1438, float div L1455, float->int L1403).
C:04612 0180 L1261:  movw r17:r16, r1:r0
C:04614 E020         ldi r18, 0
C:04616 E030         ldi r19, 0
C:04618 940E         call L1401
C:0461A 265E
C:0461C 01AC         movw r21:r20, r25:r24
C:0461E 01BD         movw r23:r22, r27:r26
C:04620 940E         call L1438
C:04622 271D
C:04624 E040         ldi r20, 0
C:04626 E050         ldi r21, 0
C:04628 EC68         ldi r22, 200
C:0462A E472         ldi r23, 66
C:0462C 940E         call L1455
C:0462E 2796
C:04630 940C         jmp L1403
C:04632 266A



; Timer1 setup, jumped to from L269 during init.
; ICR1 = 400 (L1254 with 40 -> 20 kHz), OCR1A = 4 (L1256 with 1.0f),
; TCCR1A = 0x82 (COM1A1, WGM11), TCCR1B = 0x18 (WGM13|WGM12 -> fast PWM
; mode 14 with ICR1 as top, clock stopped), i.e. PWM is prepared but not
; running until L1264.
C:04634 E208 L1262:  ldi r16, 40 ; 0x28
C:04636 DFBE         rcall L1254
C:04638 E000         ldi r16, 0
C:0463A E010         ldi r17, 0
C:0463C E820         ldi r18, 128
C:0463E E33F         ldi r19, 63
C:04640 DFC8         rcall L1256
C:04642 D007         rcall L1265
C:04644 E108         ldi r16, 24
C:04646 9300 L1263:  sts 0x81, r16
C:04648 0081
C:0464A 9508         ret



; Start PWM: reset TCNT1 (L1265) and run the timer (TCCR1B = 0x19 = mode 14
; + prescaler 1).
C:0464C D002 L1264:  rcall L1265
C:0464E E109         ldi r16, 25
C:04650 CFFA         rjmp L1263
; PWM helper: reset TCNT1 (L1267), then TCCR1A = 0x82.
C:04652 D008 L1265:  rcall L1267
C:04654 E802         ldi r16, 130
C:04656 9300         sts 0x80, r16
C:04658 0080
C:0465A 9508         ret



; Stop/modify Timer1 clock: TCCR1B = r16 (r16 = 0 stops the timer).
C:0465C D003 L1266:  rcall L1267
C:0465E 9300         sts 0x80, r16
C:04660 0080
C:04662 CFF1         rjmp L1263
; Reset TCNT1 to 0.
C:04664 E000 L1267:  ldi r16, 0
C:04666 9300         sts 0x85, r16
C:04668 0085
C:0466A 9300         sts 0x84, r16
C:0466C 0084
C:0466E 9508         ret



; Disable watchdog: cli, wdr, clear MCUSR:WDRF, then the WDCE|WDE unlock
; sequence followed by 0 in WDTCSR (0x60). Ends with sei.
C:04670 94F8 L1268:  cli
C:04672 95A8         wdr
C:04674 B704         in r16, 0x34 ; MCUSR
C:04676 7F07         andi r16, 247
C:04678 BF04         out 0x34, r16 ; MCUSR
C:0467A 9100         lds r16, 0x60
C:0467C 0060
C:0467E 6108         ori r16, 24
C:04680 9300         sts 0x60, r16
C:04682 0060
C:04684 E000         ldi r16, 0
C:04686 9300         sts 0x60, r16
C:04688 0060
C:0468A 9478 L1269:  sei
C:0468C 9508         ret



; Configure watchdog timer.
; Input: r16 = timeout selector, validated against a small table (6 -> ~1 s).
; Uses the WDCE|WDE unlock sequence and writes the timeout to WDTCSR (0x60).
C:0468E 2F10 L1270:  mov r17, r16
C:04690 951A         dec r17
C:04692 301A         cpi r17, 10
C:04694 F490         brcc L1274
C:04696 3009         cpi r16, 9
C:04698 F410         brcc L1271
C:0469A 6018         ori r17, 8
C:0469C C004         rjmp L1273
C:0469E F411 L1271:  brne L1272
C:046A0 E218         ldi r17, 40
C:046A2 C001         rjmp L1273
C:046A4 E219 L1272:  ldi r17, 41
C:046A6 94F8 L1273:  cli
C:046A8 95A8         wdr
C:046AA 9100         lds r16, 0x60
C:046AC 0060
C:046AE 6108         ori r16, 24
C:046B0 9300         sts 0x60, r16
C:046B2 0060
C:046B4 9310         sts 0x60, r17
C:046B6 0060
C:046B8 CFE8         rjmp L1269
C:046BA CFDA L1274:  rjmp L1268
; Busy-wait delay.
; Input: r16 = milliseconds (inner loop of ~1999 cycles per millisecond).
C:046BC E010 L1275:  ldi r17, 0
C:046BE C008         rjmp L1279
C:046C0 EC2F L1276:  ldi r18, 207
C:046C2 E037         ldi r19, 7
C:046C4 5021 L1277:  subi r18, 1
C:046C6 4030         sbci r19, 0
C:046C8 F7E9         brne L1277
C:046CA C000         rjmp L1278
C:046CC 0000 L1278:  nop
C:046CE 9513         inc r17
C:046D0 1710 L1279:  cp r17, r16
C:046D2 F3B0         brcs L1276
C:046D4 9508         ret



; USART0 UDRE ISR: pops the next byte from the TX ring buffer (0x0800 area;
; head/tail indices 0x77A/0x77B, busy flag 0x779) into UDR0 and disables
; itself when the buffer is empty.
C:046D6 93FA L1280:  st -Y, r31
C:046D8 93EA         st -Y, r30
C:046DA 932A         st -Y, r18
C:046DC 931A         st -Y, r17
C:046DE 930A         st -Y, r16
C:046E0 B72F         in r18, 0x3F
C:046E2 9100 L1281:  lds r16, 0xC0
C:046E4 00C0
C:046E6 FF05         sbrs r16, 5
C:046E8 CFFC         rjmp L1281
C:046EA 91E0         lds r30, 0x77A
C:046EC 077A
C:046EE E0F0         ldi r31, 0
C:046F0 5AEF         subi r30, 175
C:046F2 4FF8         sbci r31, 248
C:046F4 8100         ld r16, Z
C:046F6 9300         sts 0xC6, r16
C:046F8 00C6
C:046FA 9100         lds r16, 0x77A
C:046FC 077A
C:046FE 9503         inc r16
C:04700 9300         sts 0x77A, r16
C:04702 077A
C:04704 9110         lds r17, 0x77B
C:04706 077B
C:04708 1701         cp r16, r17
C:0470A F441         brne L1282
C:0470C E000         ldi r16, 0
C:0470E 9300         sts 0x779, r16
C:04710 0779
C:04712 9100         lds r16, 0xC1
C:04714 00C1
C:04716 7B0F         andi r16, 191
C:04718 9300         sts 0xC1, r16
C:0471A 00C1
C:0471C BF2F L1282:  out 0x3F, r18
C:0471E 9109         ld r16, Y+
C:04720 9119         ld r17, Y+
C:04722 9129         ld r18, Y+
C:04724 91E9         ld r30, Y+
C:04726 91F9         ld r31, Y+
C:04728 9518         reti



; USART0 RX ISR: frame parser for the UART protocol.
; State machine state in 0x704E, flags 0x704F, frame buffer 0x704B..0x707F.
; Framing byte 0xA8; parses ASCII-hex payload (L5/L187), copies the 45-byte
; payload and sets the command-ready flag 0x6F0 for the dispatcher L77.
; The oscillator calibration byte goes to 0x66 and is persisted to EEPROM
; block 2 addresses 76/77 (via L1290/L1299).
C:0472A 93BA L1283:  st -Y, r27
C:0472C 93AA         st -Y, r26
C:0472E 939A         st -Y, r25
C:04730 938A         st -Y, r24
C:04732 93FA         st -Y, r31
C:04734 93EA         st -Y, r30
C:04736 920A         st -Y, r0
C:04738 936A         st -Y, r22
C:0473A 935A         st -Y, r21
C:0473C 934A         st -Y, r20
C:0473E 933A         st -Y, r19
C:04740 932A         st -Y, r18
C:04742 931A         st -Y, r17
C:04744 930A         st -Y, r16
C:04746 B76F         in r22, 0x3F
C:04748 EFE0         ldi r30, 240
C:0474A E0F6         ldi r31, 6
C:0474C E4AF         ldi r26, 79
C:0474E E0B7         ldi r27, 7
C:04750 910C         ld r16, X
C:04752 2300         tst r16
C:04754 9100         lds r16, 0xC6
C:04756 00C6
C:04758 F009         breq L1284
C:0475A C057         rjmp L1291
C:0475C E4AE L1284:  ldi r26, 78
C:0475E E0B7         ldi r27, 7
C:04760 911C         ld r17, X
C:04762 5010         subi r17, 0
C:04764 F029         breq L1285
C:04766 951A         dec r17
C:04768 F0E9         breq L1287
C:0476A 951A         dec r17
C:0476C F171         breq L1290
C:0476E C07A         rjmp L1298
C:04770 9110 L1285:  lds r17, 0xC0
C:04772 00C0
C:04774 FD14         sbrc r17, 4
C:04776 C011         rjmp L1286
C:04778 3A08         cpi r16, 168
C:0477A F479         brne L1286
C:0477C E5A0         ldi r26, 80
C:0477E E0B7         ldi r27, 7
C:04780 910C         ld r16, X
C:04782 9503         inc r16
C:04784 930C         st X, r16
C:04786 3004         cpi r16, 4
C:04788 F0B8         brcs L1289
C:0478A E001         ldi r16, 1
C:0478C E4AE         ldi r26, 78
C:0478E E0B7         ldi r27, 7
C:04790 D07C         rcall L1300
C:04792 5004         subi r16, 4
C:04794 9300         sts 0x39E, r16
C:04796 039E
C:04798 C00F         rjmp L1289
C:0479A E000 L1286:  ldi r16, 0
C:0479C E5A0         ldi r26, 80
C:0479E E0B7         ldi r27, 7
C:047A0 930C         st X, r16
C:047A2 C00A         rjmp L1289
C:047A4 9110 L1287:  lds r17, 0xC0
C:047A6 00C0
C:047A8 FD14         sbrc r17, 4
C:047AA C002         rjmp L1288
C:047AC 3A08         cpi r16, 168
C:047AE F021         breq L1289
C:047B0 E002 L1288:  ldi r16, 2
C:047B2 D06B         rcall L1300
C:047B4 9300         sts 0x39F, r16
C:047B6 039F
C:047B8 D069 L1289:  rcall L1301
C:047BA 5F0E         subi r16, 254
C:047BC 930C         st X, r16
C:047BE 5AE3         subi r30, 163
C:047C0 4FFF         sbci r31, 255
C:047C2 8100         ld r16, Z
C:047C4 9300         sts 0x66, r16
C:047C6 0066
C:047C8 C04D         rjmp L1298
C:047CA 9100 L1290:  lds r16, 0x39E
C:047CC 039E
C:047CE E010         ldi r17, 0
C:047D0 9120         lds r18, 0x39F
C:047D2 039F
C:047D4 0F02         add r16, r18
C:047D6 1F11         rol r17
C:047D8 9516         lsr r17
C:047DA 9507         ror r16
C:047DC 5002         subi r16, 2
C:047DE E4AD         ldi r26, 77
C:047E0 E0B7         ldi r27, 7
C:047E2 930C         st X, r16
C:047E4 910C         ld r16, X
C:047E6 9300         sts 0x66, r16
C:047E8 0066
C:047EA E004         ldi r16, 4
C:047EC E4AE         ldi r26, 78
C:047EE E0B7         ldi r27, 7
C:047F0 930C         st X, r16
C:047F2 94F8         cli
C:047F4 E001         ldi r16, 1
C:047F6 E44C         ldi r20, 76
C:047F8 D045         rcall L1299
C:047FA 9100         lds r16, 0x66
C:047FC 0066
C:047FE E44D         ldi r20, 77
C:04800 D041         rcall L1299
C:04802 9478         sei
C:04804 E001         ldi r16, 1
C:04806 5AE1         subi r30, 161
C:04808 C02B         rjmp L1297
C:0480A 3002 L1291:  cpi r16, 2
C:0480C F421         brne L1292
C:0480E E000         ldi r16, 0
C:04810 E4AB         ldi r26, 75
C:04812 E0B7         ldi r27, 7
C:04814 C022         rjmp L1295
C:04816 3003 L1292:  cpi r16, 3
C:04818 F489         brne L1294
C:0481A E080         ldi r24, 0
C:0481C E090         ldi r25, 0
C:0481E 01DF L1293:  movw r27:r26, r31:r30
C:04820 0FA8         add r26, r24
C:04822 1FB9         adc r27, r25
C:04824 9611         adiw r27:r26, 1
C:04826 910C         ld r16, X
C:04828 969D         adiw r27:r26, 45
C:0482A 930C         st X, r16
C:0482C 9601         adiw r25:r24, 1
C:0482E 328D         cpi r24, 45
C:04830 E000         ldi r16, 0
C:04832 0790         cpc r25, r16
C:04834 F3A4         brlt L1293
C:04836 E001         ldi r16, 1
C:04838 8300         st Z, r16
C:0483A C010         rjmp L1296
C:0483C E4AB L1294:  ldi r26, 75
C:0483E E0B7         ldi r27, 7
C:04840 912C         ld r18, X
C:04842 E030         ldi r19, 0
C:04844 01DF         movw r27:r26, r31:r30
C:04846 0FA2         add r26, r18
C:04848 1FB3         adc r27, r19
C:0484A 9611         adiw r27:r26, 1
C:0484C 930C         st X, r16
C:0484E 322C         cpi r18, 44
C:04850 F428         brcc L1296
C:04852 E4AB         ldi r26, 75
C:04854 E0B7         ldi r27, 7
C:04856 910C         ld r16, X
C:04858 9503         inc r16
C:0485A 930C L1295:  st X, r16
C:0485C E000 L1296:  ldi r16, 0
C:0485E 5AE4         subi r30, 164
C:04860 4FFF L1297:  sbci r31, 255
C:04862 8300         st Z, r16
C:04864 BF6F L1298:  out 0x3F, r22
C:04866 9109         ld r16, Y+
C:04868 9119         ld r17, Y+
C:0486A 9129         ld r18, Y+
C:0486C 9139         ld r19, Y+
C:0486E 9149         ld r20, Y+
C:04870 9159         ld r21, Y+
C:04872 9169         ld r22, Y+
C:04874 9009         ld r0, Y+
C:04876 91E9         ld r30, Y+
C:04878 91F9         ld r31, Y+
C:0487A 9189         ld r24, Y+
C:0487C 9199         ld r25, Y+
C:0487E 91A9         ld r26, Y+
C:04880 91B9         ld r27, Y+
C:04882 9518         reti


; Write a byte to EEPROM block 2 (the mirrored copy): sets the block select
; r21 = 2 and tail-calls Feew2.
C:04884 E052 L1299:  ldi r21, 2
C:04886 940C         jmp Feew1
C:04888 255C
C:0488A 930C L1300:  st X, r16
C:0488C E4AD L1301:  ldi r26, 77
C:0488E E0B7         ldi r27, 7
C:04890 910C         ld r16, X
C:04892 9508         ret



; USART0 init.
; Input: r17:r16 = UBRR0 value (callers pass 51 -> 9600 baud 8N1 at 8 MHz).
; Sets UBRR0H/L, UCSR0B = 0x98 (RXCIE0|TXEN0|RXEN0) and UCSR0C = 0x06 (8N1).
C:04894 9310 L1302:  sts 0xC5, r17
C:04896 00C5
C:04898 9300         sts 0xC4, r16
C:0489A 00C4
C:0489C E908         ldi r16, 152
C:0489E 9300         sts 0xC1, r16
C:048A0 00C1
C:048A2 E006         ldi r16, 6
C:048A4 9300         sts 0xC2, r16
C:048A6 00C2
C:048A8 9508         ret



; Blocking UART transmit: wait for UCSR0A:UDRE0, then write r16 to UDR0.
C:048AA 9110 L1303:  lds r17, 0xC0
C:048AC 00C0
C:048AE FF15         sbrs r17, 5
C:048B0 CFFC         rjmp L1303
C:048B2 9300         sts 0xC6, r16
C:048B4 00C6
C:048B6 9508         ret



; BQ77 EEPROM write handshake: performs a TWI write sequence while controlling
; PC2 (BQ77 EEPROM write-control line) with delays (L1345), verifies the
; result (L1311/L1339) against the magic bytes C3 05 1F 40 and calls the
; fatal error handler (L1342) on mismatch.
C:048B8 9721 L1304:  sbiw r29:r28, 1
C:048BA EC42         ldi r20, 194
C:048BC E050         ldi r21, 0
C:048BE E022         ldi r18, 2
C:048C0 D045         rcall L1314
C:048C2 D03F         rcall L1311
C:048C4 F019         breq L1305
C:048C6 D0B6         rcall L1347
C:048C8 D099         rcall L1339
C:048CA C038         rjmp L1309
C:048CC EC40 L1305:  ldi r20, 192
C:048CE E050         ldi r21, 0
C:048D0 E023         ldi r18, 3
C:048D2 D03C         rcall L1314
C:048D4 EF4F         ser r20
C:048D6 E050         ldi r21, 0
C:048D8 E024         ldi r18, 4
C:048DA D038         rcall L1314
C:048DC E00A         ldi r16, 10
C:048DE D0A4         rcall L1345
C:048E0 E14F         ldi r20, 31
C:048E2 E050         ldi r21, 0
C:048E4 E029         ldi r18, 9
C:048E6 D032         rcall L1314
C:048E8 E045         ldi r20, 5
C:048EA E050         ldi r21, 0
C:048EC E028         ldi r18, 8
C:048EE D02E         rcall L1314
C:048F0 E440         ldi r20, 64
C:048F2 E050         ldi r21, 0
C:048F4 E02A         ldi r18, 10
C:048F6 D02A         rcall L1314
C:048F8 EC43         ldi r20, 195
C:048FA E050         ldi r21, 0
C:048FC E026         ldi r18, 6
C:048FE D026         rcall L1314
C:04900 E04D         ldi r20, 13
C:04902 E050         ldi r21, 0
C:04904 E027         ldi r18, 7
C:04906 D022         rcall L1314
C:04908 E642         ldi r20, 98
C:0490A D01E         rcall L1313
C:0490C D01A         rcall L1311
C:0490E F089         breq L1307
C:04910 E441         ldi r20, 65
C:04912 D01A         rcall L1313
C:04914 D088         rcall L1344
C:04916 EF0F         ser r16
C:04918 8308         st Y, r16
C:0491A D01A L1306:  rcall L1315
C:0491C F7F1         brne L1306
C:0491E 8108         ld r16, Y
C:04920 FF05         sbrs r16, 5
C:04922 C007         rjmp L1307
C:04924 9A42         sbi 0x08, 2 ; set EEPROM write HIGH
C:04926 D07F         rcall L1344
C:04928 E040         ldi r20, 0
C:0492A D00E         rcall L1313
C:0492C 9842         cbi 0x08, 2 ; set EEPROM write LOW (BQ77 writes now)
C:0492E D009         rcall L1311
C:04930 F419         brne L1308
C:04932 D012 L1307:  rcall L1317
C:04934 E000         ldi r16, 0
C:04936 C003         rjmp L1310
C:04938 D00F L1308:  rcall L1317
C:0493A D04E         rcall L1329
C:0493C E001 L1309:  ldi r16, 1
C:0493E 9621 L1310:  adiw r29:r28, 1
C:04940 9508         ret



; TWI multi-byte transaction step (via L1318); returns the comparison result
; in the Z flag [Unverified]
C:04942 D00E L1311:  rcall L1318
C:04944 2300 L1312:  tst r16
C:04946 9508         ret



C:04948 E050 L1313:  ldi r21, 0
C:0494A E02B         ldi r18, 11
C:0494C E030 L1314:  ldi r19, 0
C:0494E C047         rjmp L1331
C:04950 01AE L1315:  movw r21:r20, r29:r28
C:04952 E020         ldi r18, 0
C:04954 D05C L1316:  rcall L1341
C:04956 CFF6         rjmp L1312
C:04958 E043 L1317:  ldi r20, 3
C:0495A D071         rcall L1348
C:0495C E024         ldi r18, 4
C:0495E C044         rjmp L1334
C:04960 9724 L1318:  sbiw r29:r28, 4
C:04962 E000         ldi r16, 0
C:04964 E020         ldi r18, 0
C:04966 01FE L1319:  movw r31:r30, r29:r28
C:04968 0FE0         add r30, r16
C:0496A 1FF2         adc r31, r18
C:0496C 8320         st Z, r18
C:0496E 9503         inc r16
C:04970 3004         cpi r16, 4
C:04972 F3C8         brcs L1319
C:04974 01AE L1320:  movw r21:r20, r29:r28
C:04976 E026         ldi r18, 6
C:04978 DFED         rcall L1316
C:0497A F7E1         brne L1320
C:0497C 01AE L1321:  movw r21:r20, r29:r28
C:0497E 5F4F         subi r20, 255
C:04980 4F5F         sbci r21, 255
C:04982 E028         ldi r18, 8
C:04984 DFE7         rcall L1316
C:04986 F7D1         brne L1321
C:04988 01AE L1322:  movw r21:r20, r29:r28
C:0498A 5F4E         subi r20, 254
C:0498C 4F5F         sbci r21, 255
C:0498E E029         ldi r18, 9
C:04990 DFE1         rcall L1316
C:04992 F7D1         brne L1322
C:04994 01AE L1323:  movw r21:r20, r29:r28
C:04996 5F4D         subi r20, 253
C:04998 4F5F         sbci r21, 255
C:0499A E02A         ldi r18, 10
C:0499C DFDB         rcall L1316
C:0499E F7D1         brne L1323
C:049A0 E001         ldi r16, 1
C:049A2 8118         ld r17, Y
C:049A4 3C13         cpi r17, 195
C:049A6 F009         breq L1324
C:049A8 E000         ldi r16, 0
C:049AA 8119 L1324:  ldd r17, Y+1
C:049AC 3015         cpi r17, 5
C:049AE F009         breq L1325
C:049B0 E000         ldi r16, 0
C:049B2 811A L1325:  ldd r17, Y+2
C:049B4 311F         cpi r17, 31
C:049B6 F009         breq L1326
C:049B8 E000         ldi r16, 0
C:049BA 811B L1326:  ldd r17, Y+3
C:049BC 3410         cpi r17, 64
C:049BE F009         breq L1327
C:049C0 E000         ldi r16, 0
C:049C2 9624 L1327:  adiw r29:r28, 4
C:049C4 9508         ret



C:049C6 938A L1328:  st -Y, r24
C:049C8 2F80         mov r24, r16
C:049CA D006         rcall L1329
C:049CC 2F48         mov r20, r24
C:049CE E050         ldi r21, 0
C:049D0 E025         ldi r18, 5
C:049D2 DFBC         rcall L1314
C:049D4 9189         ld r24, Y+
C:049D6 9508         ret



; TWI write to BQ77 register 3 (register in r20, data prepared by the caller)
; [Unverified]
C:049D8 E043 L1329:  ldi r20, 3
C:049DA E050 L1330:  ldi r21, 0
C:049DC 019A         movw r19:r18, r21:r20
C:049DE E002 L1331:  ldi r16, 2
C:049E0 C004         rjmp L1335
C:049E2 E143 L1332:  ldi r20, 19
C:049E4 D006 L1333:  rcall L1337
C:049E6 C001         rjmp L1335
C:049E8 D006 L1334:  rcall L1338
C:049EA 940C L1335:  jmp L216
C:049EC 05FE
C:049EE E04B L1336:  ldi r20, 11
C:049F0 CFF9         rjmp L1333
C:049F2 E050 L1337:  ldi r21, 0
C:049F4 E023         ldi r18, 3
C:049F6 E030 L1338:  ldi r19, 0
C:049F8 E002         ldi r16, 2
C:049FA 9508         ret



; Read a byte into 0x77D over TWI [Unverified]
C:049FC 9721 L1339:  sbiw r29:r28, 1
C:049FE E000         ldi r16, 0
C:04A00 8308         st Y, r16
C:04A02 DFA6 L1340:  rcall L1315
C:04A04 F7F1         brne L1340
C:04A06 8108         ld r16, Y
C:04A08 9300         sts 0x77D, r16
C:04A0A 077D
C:04A0C CF98         rjmp L1310
C:04A0E DFF3 L1341:  rcall L1338
C:04A10 940C         jmp L265
C:04A12 069B
; Fatal error handler: probe the BQ77 over TWI (register 0, then 67), delay
; ~100 ms, kick the watchdog and hang (reboot via WDT overflow).
C:04A14 D00B L1342:  rcall L1346
C:04A16 E604         ldi r16, 100
C:04A18 D007         rcall L1345
C:04A1A E443         ldi r20, 67
C:04A1C E050         ldi r21, 0
C:04A1E E022         ldi r18, 2
C:04A20 DF95         rcall L1314
C:04A22 95A8         wdr
C:04A24 CFFF L1343:  rjmp L1343
C:04A26 E001 L1344:  ldi r16, 1
C:04A28 940C L1345:  jmp L1275
C:04A2A 235E
; TWI probe helper used by the fatal error handler (L1342) [Unverified]
C:04A2C E040 L1346:  ldi r20, 0
C:04A2E E050         ldi r21, 0
C:04A30 E021         ldi r18, 1
C:04A32 CF8C         rjmp L1314
C:04A34 DFFB L1347:  rcall L1346
C:04A36 E041         ldi r20, 1
C:04A38 D002         rcall L1348
C:04A3A E021         ldi r18, 1
C:04A3C CFD5         rjmp L1334
C:04A3E DFCD L1348:  rcall L1330
C:04A40 E040         ldi r20, 0
C:04A42 E050         ldi r21, 0
C:04A44 9508         ret



; Enter idle sleep forever: sleep in a loop. Main (Lreset) ends up here after
; init; all real work happens in ISRs and the 10 ms worker.
C:04A46 0000 L1349:  nop
C:04A48 9588 L1350:  sleep
C:04A4A CFFE         rjmp L1350
; reset/ program start
C:04A4C E70F Lreset: ldi r16, 127
C:04A4E BF0D         out 0x3D, r16 ; SPL (Stack pointer). In total set to: 0x37F
C:04A50 E003         ldi r16, 3
C:04A52 BF0E         out 0x3E, r16 ; SPH
C:04A54 E0C0         ldi r28, 0 ; load 0x0300 to Y register
C:04A56 E0D3         ldi r29, 3
C:04A58 940E         call L1517
C:04A5A 28B3
C:04A5C 2300         tst r16 ; is 1 by call to L1517
C:04A5E F011         breq L1352 ; should never branch
C:04A60 940E         call L1521
C:04A62 28C3
C:04A64 940E L1352:  call L693 ; only called here. Some init
C:04A66 141C
C:04A68 940E         call L1349 ; sleep
C:04A6A 2523
C:04A6C 940C         jmp L1349 ; sleep
C:04A6E 2523



; Wait for EEPROM Write to finish
C:04A70 99F9 Feewt:  sbic 0x1F, 1  ; Wait for EECR:EEPE (Write enable) to be cleard
C:04A72 CFFE         rjmp Feewt
C:04A74 9508         ret


; Read next EEPROM byte
C:04A76 5F4F Feern:  subi r20, 255
C:04A78 4F5F         sbci r21, 255
; Read EEPROM
C:04A7A DFFA Feer:   rcall Feewt
C:04A7C BD41         out 0x21, r20 ; EEARL
C:04A7E BD52         out 0x22, r21 ; EEARH
C:04A80 9AF8         sbi 0x1F, 0 ; EECR:EERE triggers EEPROM read
C:04A82 9508         ret


; EEPROM read 1 byte
C:04A84 DFFA Feer1:  rcall Feer
C:04A86 B500         in r16, 0x20 ; EEDR (EEPROM data)
C:04A88 9508         ret


; EEPROM read 2 bytes
C:04A8A DFF7 Feer2:  rcall Feer
C:04A8C B500         in r16, 0x20 ; EEDR (EEPROM data)
C:04A8E DFF3         rcall Feern
C:04A90 B510         in r17, 0x20 ; EEDR (EEPROM data)
C:04A92 9508         ret


; EEPROM read 4 bytes
C:04A94 DFF2 Feer4:  rcall Feer
C:04A96 B500         in r16, 0x20 ; EEDR (EEPROM data)
C:04A98 DFEE         rcall Feern
C:04A9A B510         in r17, 0x20 ; EEDR (EEPROM data)
C:04A9C DFEC         rcall Feern
C:04A9E B520         in r18, 0x20 ; EEDR (EEPROM data)
C:04AA0 DFEA         rcall Feern
C:04AA2 B530         in r19, 0x20 ; EEDR (EEPROM data)
C:04AA4 9508         ret



; EEPROM
; Write to EEPROM again
; Gets only called at one location
C:04AA6 5F4F Feewn:  subi r20, 255
C:04AA8 4F5F         sbci r21, 255
;EEPROM
; Write EEDR to EEPROM at r21:r20
; referenced 3x jus below
C:04AAA BD41 Feew:   out 0x21, r20 ; EEARL. get EEPROM Address from registers 20:21
C:04AAC BD52         out 0x22, r21 ; EEARH
C:04AAE 94F8         cli
C:04AB0 9AFA         sbi 0x1F, 2 ; EECR:EEMPE (Master Write Enable)
C:04AB2 9AF9         sbi 0x1F, 1 ; EECR:EEPE (Write enable)
C:04AB4 BE0F         out 0x3F, r0 ; restore SREG
C:04AB6 9508         ret



; EEPROM
; Write r16 to EEPROM at Address r21:r20
; Gets referenced 4x:
;     2x call
;     2x jmp
C:04AB8 B60F Feew1:  in r0, 0x3F ; save SREG
C:04ABA DFDA         rcall Feewt ; Wait for EEPROM Write to finish
C:04ABC BD00         out 0x20, r16 ; r16 to EEDR
C:04ABE CFF5         rjmp Feew ; returns



; Write 2 bytes to eeprom
C:04AC0 B60F Feew2:  in r0, 0x3F ;SREG to r0
C:04AC2 DFD6         rcall Feewt
C:04AC4 BD00         out 0x20, r16 ; EEDR from r16
C:04AC6 DFF1         rcall Feew
C:04AC8 DFD3         rcall Feewt
C:04ACA BD10         out 0x20, r17 ; EEDR from r17
C:04ACC CFEC         rjmp Feewn ; this returns


; Write 4 bytes to eeprom
C:04ACE B60F Feew4:  in r0, 0x3F
C:04AD0 DFCF         rcall Feewt
C:04AD2 BD00         out 0x20, r16
C:04AD4 DFEA         rcall Feew
C:04AD6 DFCC         rcall Feewt
C:04AD8 BD10         out 0x20, r17
C:04ADA DFE5         rcall Feewn
C:04ADC DFC9         rcall Feewt
C:04ADE BD20         out 0x20, r18
C:04AE0 DFE2         rcall Feewn
C:04AE2 DFC6         rcall Feewt
C:04AE4 BD30         out 0x20, r19
C:04AE6 CFDF         rjmp Feewn ; this returns


; Shift word left multiple times
; r20 defines how often to shift
C:04AE8 954A Fshln:  dec r20
C:04AEA F01A         brmi L1365
C:04AEC 0F00         lsl r16
C:04AEE 1F11         rol r17
C:04AF0 CFFB         rjmp Fshln
C:04AF2 9508 L1365:  ret



; 16-bit unsigned division core (compiler helper, __udivmodhi4 style).
; Input: r17:r16 = dividend, r21:r20 = divisor.
; Output: r21:r20 = remainder, r17:r16 = quotient (complemented here; the
; callers compensate). [Unverified: return convention]
C:04AF4 2400 L1366:  clr r0                 ; only called from L1372
C:04AF6 2411         clr r1
C:04AF8 E0EF         ldi r30, 15
C:04AFA 1F00 L1367:  rol r16                ; only branched to from the one location below
C:04AFC 1F11         rol r17
C:04AFE 1C00         rol r0
C:04B00 1C11         rol r1
C:04B02 1604         cp r0, r20
C:04B04 0615         cpc r1, r21
C:04B06 F010         brcs L1368
C:04B08 1A04         sub r0, r20
C:04B0A 0A15         sbc r1, r21
C:04B0C 95EA L1368:  dec r30                ; only branched to from the one location above
C:04B0E F7AA         brpl L1367
C:04B10 1F00         rol r16
C:04B12 1F11         rol r17
C:04B14 01A0         movw r21:r20, r1:r0
C:04B16 9500         com r16
C:04B18 9510         com r17
C:04B1A 9508         ret



; Negate the 16-bit word r21:r20.
C:04B1C 9551 L1369:  neg r21                ; only referenced 2x and in the next few lines
C:04B1E 9541         neg r20
C:04B20 4050         sbci r21, 0
C:04B22 9508         ret

; 16-bit signed division/modulo entry (compiler helper).
; Input: r17:r16 = dividend, r21:r20 = divisor.
; Output: r17:r16 = quotient, r21:r20 = remainder.
; Used e.g. by L1254: ICR1 = 16000 / pwm_khz.
C:04B24 27FF L1370:  clr r31                ; only called once
C:04B26 2355         tst r21
C:04B28 F412         brpl L1371
C:04B2A 60F1         ori r31, 1
C:04B2C DFF7         rcall L1369
C:04B2E 2311 L1371:  tst r17                ; only branched to once from above
C:04B30 F412         brpl L1372
C:04B32 95F0         com r31
C:04B34 D007         rcall L1373
C:04B36 940E L1372:  call L1366             ; only branced to once from above
C:04B38 257A
C:04B3A FDF0         sbrc r31, 0
C:04B3C D003         rcall L1373
C:04B3E FDF1         sbrc r31, 1
C:04B40 CFED         rjmp L1369
C:04B42 9508         ret

; Negate the 16-bit word r17:r16.
C:04B44 9511 L1373:  neg r17                ; only called 2x in the few lines above
C:04B46 9501         neg r16
C:04B48 4010         sbci r17, 0
C:04B4A 9508         ret


; uint32 multiplication
; operand A: r19:r16
; operand B: r23:r20
; result replaces operand A
C:04B4C 2422 Fu32m:  clr r2         ; stays 0 during whole function
C:04B4E 9F34         mul r19, r20
C:04B50 2D30         mov r19, r0
C:04B52 9F25         mul r18, r21
C:04B54 0D30         add r19, r0
C:04B56 9F16         mul r17, r22
C:04B58 0D30         add r19, r0
C:04B5A 9F07         mul r16, r23
C:04B5C 0D30         add r19, r0
C:04B5E 9F24         mul r18, r20
C:04B60 2D20         mov r18, r0
C:04B62 0D31         add r19, r1
C:04B64 9F15         mul r17, r21
C:04B66 0D20         add r18, r0
C:04B68 1D31         adc r19, r1
C:04B6A 9F06         mul r16, r22
C:04B6C 0D20         add r18, r0
C:04B6E 1D31         adc r19, r1
C:04B70 9F14         mul r17, r20
C:04B72 2D10         mov r17, r0
C:04B74 0D21         add r18, r1
C:04B76 1D32         adc r19, r2
C:04B78 9F05         mul r16, r21
C:04B7A 0D10         add r17, r0
C:04B7C 1D21         adc r18, r1
C:04B7E 1D32         adc r19, r2
C:04B80 9F04         mul r16, r20
C:04B82 2D00         mov r16, r0
C:04B84 0D11         add r17, r1
C:04B86 1D22         adc r18, r2
C:04B88 1D32         adc r19, r2
C:04B8A 9508         ret



; Shift the 32-bit value r19:r16 right by r20 bit positions.
C:04B8C 954A L1375:  dec r20
C:04B8E F02A         brmi L1376
C:04B90 9536         lsr r19
C:04B92 9527         ror r18
C:04B94 9517         ror r17
C:04B96 9507         ror r16
C:04B98 CFF9         rjmp L1375
C:04B9A 9508 L1376:  ret



; 32-bit unsigned division core (restoring division, compiler helper).
; Input: r19:r16 = dividend, r23:r20 = divisor.
; Output: quotient and remainder (quotient complemented here; callers
; compensate). [Unverified: return convention]
C:04B9C 2400 L1377:  clr r0
C:04B9E 2411         clr r1
C:04BA0 0110         movw r3:r2, r1:r0
C:04BA2 E2E0         ldi r30, 32
C:04BA4 95EA L1378:  dec r30
C:04BA6 F092         brmi L1379
C:04BA8 1F00         rol r16
C:04BAA 1F11         rol r17
C:04BAC 1F22         rol r18
C:04BAE 1F33         rol r19
C:04BB0 1C00         rol r0
C:04BB2 1C11         rol r1
C:04BB4 1C22         rol r2
C:04BB6 1C33         rol r3
C:04BB8 1604         cp r0, r20
C:04BBA 0615         cpc r1, r21
C:04BBC 0626         cpc r2, r22
C:04BBE 0637         cpc r3, r23
C:04BC0 F388         brcs L1378
C:04BC2 1A04         sub r0, r20
C:04BC4 0A15         sbc r1, r21
C:04BC6 0A26         sbc r2, r22
C:04BC8 0A37         sbc r3, r23
C:04BCA CFEC         rjmp L1378
C:04BCC 1F00 L1379:  rol r16
C:04BCE 1F11         rol r17
C:04BD0 1F22         rol r18
C:04BD2 1F33         rol r19
C:04BD4 01A0         movw r21:r20, r1:r0
C:04BD6 01B1         movw r23:r22, r3:r2
C:04BD8 9500         com r16
C:04BDA 9510         com r17
C:04BDC 9520         com r18
C:04BDE 9530         com r19
C:04BE0 9508         ret



; 32-bit signed division entry (compiler helper).
; Input: r19:r16 = dividend, r23:r20 = divisor.
; Handles the operand signs via r31 and calls L1377.
C:04BE2 27FF L1380:  clr r31
C:04BE4 2377         tst r23
C:04BE6 F412         brpl L1381
C:04BE8 60F1         ori r31, 1
C:04BEA D015         rcall L1386
C:04BEC 2333 L1381:  tst r19
C:04BEE F412         brpl L1382
C:04BF0 95F0         com r31
C:04BF2 D009         rcall L1385
C:04BF4 940E L1382:  call L1377
C:04BF6 25CE
C:04BF8 95F6         lsr r31
C:04BFA F408         brcc L1383
C:04BFC D004         rcall L1385
C:04BFE 95F6 L1383:  lsr r31
C:04C00 F408         brcc L1384
C:04C02 C009         rjmp L1386
C:04C04 9508 L1384:  ret



; Negate the 32-bit word r19:r16.
C:04C06 9530 L1385:  com r19
C:04C08 9520         com r18
C:04C0A 9510         com r17
C:04C0C 9501         neg r16
C:04C0E 4F1F         sbci r17, 255
C:04C10 4F2F         sbci r18, 255
C:04C12 4F3F         sbci r19, 255
C:04C14 9508         ret



; Negate the 32-bit word r23:r20.
C:04C16 9570 L1386:  com r23
C:04C18 9560         com r22
C:04C1A 9550         com r21
C:04C1C 9541         neg r20
C:04C1E 4F5F         sbci r21, 255
C:04C20 4F6F         sbci r22, 255
C:04C22 4F7F         sbci r23, 255
C:04C24 9508         ret



; Float unpack/prepare helper of the compiler float library (operands:
; A = r19:r16, B = r23:r20) [Unverified]
C:04C26 27FF L1387:  clr r31
C:04C28 2411         clr r1
C:04C2A FB77         bst r23, 7
C:04C2C 0F66         lsl r22
C:04C2E 1F77         rol r23
C:04C30 9408         sec
C:04C32 F409         brne L1388
C:04C34 1F77         rol r23
C:04C36 9567 L1388:  ror r22
C:04C38 F817         bld r1, 7
C:04C3A 27EE L1389:  clr r30
C:04C3C 2400         clr r0
C:04C3E FB37         bst r19, 7
C:04C40 0F22         lsl r18
C:04C42 1F33         rol r19
C:04C44 9408         sec
C:04C46 F409         brne L1390
C:04C48 1F33         rol r19
C:04C4A 9527 L1390:  ror r18
C:04C4C F807         bld r0, 7
C:04C4E 9508         ret



C:04C50 FD27 L1391:  sbrc r18, 7
C:04C52 C00E         rjmp L1394
C:04C54 0FEE         lsl r30
C:04C56 1F00         rol r16
C:04C58 1F11         rol r17
C:04C5A 1F22         rol r18
C:04C5C 953A         dec r19
C:04C5E 3032 L1392:  cpi r19, 2
C:04C60 F7B8         brcc L1391
C:04C62 2333         tst r19
C:04C64 F419         brne L1393
C:04C66 FD27         sbrc r18, 7
C:04C68 E031         ldi r19, 1
C:04C6A C002         rjmp L1394
C:04C6C FF27 L1393:  sbrs r18, 7
C:04C6E E030         ldi r19, 0
C:04C70 38E0 L1394:  cpi r30, 128
C:04C72 F421         brne L1395
C:04C74 FF00         sbrs r16, 0
C:04C76 9408         sec
C:04C78 F40E         brtc L1395
C:04C7A 9488         clc
C:04C7C 4F0F L1395:  sbci r16, 255
C:04C7E 4F1F         sbci r17, 255
C:04C80 4F2F         sbci r18, 255
C:04C82 4F3F         sbci r19, 255
C:04C84 3032         cpi r19, 2
C:04C86 F438         brcc L1397
C:04C88 2333         tst r19
C:04C8A F419         brne L1396
C:04C8C FD27         sbrc r18, 7
C:04C8E E031         ldi r19, 1
C:04C90 C002         rjmp L1397
C:04C92 FF27 L1396:  sbrs r18, 7
C:04C94 E030         ldi r19, 0
C:04C96 3F3F L1397:  cpi r19, 255
C:04C98 F029         breq L1398
C:04C9A 0F22         lsl r18
C:04C9C 0C00         lsl r0
C:04C9E 9537         ror r19
C:04CA0 9527         ror r18
C:04CA2 9508         ret



C:04CA4 C0B6 L1398:  rjmp L1432
C:04CA6 2E03 L1399:  mov r0, r19
C:04CA8 2000         tst r0
C:04CAA F412         brpl L1400
C:04CAC 940E         call L1385
C:04CAE 2603
C:04CB0 2FE0 L1400:  mov r30, r16
C:04CB2 2F01         mov r16, r17
C:04CB4 2F12         mov r17, r18
C:04CB6 2F23         mov r18, r19
C:04CB8 E93E         ldi r19, 158
C:04CBA CFD1         rjmp L1392
; Convert a signed 16-bit integer (r17:r16) to a float in r19:r16
; (compiler runtime, __floatsisf).
C:04CBC 2400 L1401:  clr r0
C:04CBE CFF8         rjmp L1400
C:04CC0 2333 L1402:  tst r19
C:04CC2 F0AA         brmi L1405
C:04CC4 DFBA         rcall L1389
C:04CC6 2F43         mov r20, r19
C:04CC8 574F         subi r20, 127
C:04CCA F088         brcs L1405
C:04CCC 3240         cpi r20, 32
C:04CCE F088         brcs L1406
C:04CD0 EF3F         ser r19
C:04CD2 C009         rjmp L1404
; Convert the float in r19:r16 to a signed 16-bit integer in r17:r16
; (with rounding; compiler runtime, __fixsfsi).
C:04CD4 DFB2 L1403:  rcall L1389
C:04CD6 2F43         mov r20, r19
C:04CD8 574F         subi r20, 127
C:04CDA F048         brcs L1405
C:04CDC 314F         cpi r20, 31
C:04CDE F048         brcs L1406
C:04CE0 FC07         sbrc r0, 7
C:04CE2 C091         rjmp L1429
C:04CE4 E73F         ldi r19, 127
C:04CE6 EF2F L1404:  ser r18
C:04CE8 EF1F         ser r17
C:04CEA EF0F         ser r16
C:04CEC 9508         ret



C:04CEE 2733 L1405:  clr r19
C:04CF0 C08C         rjmp L1430
C:04CF2 2F32 L1406:  mov r19, r18
C:04CF4 2F21         mov r18, r17
C:04CF6 2F10         mov r17, r16
C:04CF8 2F0E         mov r16, r30
C:04CFA 514F         subi r20, 31
C:04CFC 9541         neg r20
C:04CFE 940E         call L1375
C:04D00 25C6
C:04D02 FE07         sbrs r0, 7
C:04D04 9508         ret



C:04D06 940C         jmp L1385
C:04D08 2603
C:04D0A 01F9 L1407:  movw r31:r30, r19:r18
C:04D0C 0FEE         lsl r30
C:04D0E 1FFF         rol r31
C:04D10 FB37         bst r19, 7
C:04D12 3FFF         cpi r31, 255
C:04D14 F031         breq L1408
C:04D16 2BEF         or r30, r31
C:04D18 2BE1         or r30, r17
C:04D1A 2BE0         or r30, r16
C:04D1C 9488         clc
C:04D1E 94B8         clv
C:04D20 9508         ret



C:04D22 2BE0 L1408:  or r30, r16
C:04D24 2BE1         or r30, r17
C:04D26 F021         breq L1410
C:04D28 9408 L1409:  sec
C:04D2A 9498         clz
C:04D2C 94B8         clv
C:04D2E 9508         ret



C:04D30 9498 L1410:  clz
C:04D32 9488         clc
C:04D34 9438         sev
C:04D36 9508         ret



C:04D38 01FB L1411:  movw r31:r30, r23:r22
C:04D3A 0FEE         lsl r30
C:04D3C 1FFF         rol r31
C:04D3E FB77         bst r23, 7
C:04D40 3FFF         cpi r31, 255
C:04D42 F031         breq L1412
C:04D44 2BEF         or r30, r31
C:04D46 2BE5         or r30, r21
C:04D48 2BE4         or r30, r20
C:04D4A 9488         clc
C:04D4C 94B8         clv
C:04D4E 9508         ret



C:04D50 2BE4 L1412:  or r30, r20
C:04D52 2BE5         or r30, r21
C:04D54 F369         breq L1410
C:04D56 CFE8         rjmp L1409
C:04D58 DFEF L1413:  rcall L1411
C:04D5A F068         brcs L1419
C:04D5C F421         brne L1415
C:04D5E 2337         and r19, r23
C:04D60 2F26 L1414:  mov r18, r22
C:04D62 018A         movw r17:r16, r21:r20
C:04D64 9508         ret



C:04D66 2F37 L1415:  mov r19, r23
C:04D68 CFFB         rjmp L1414
C:04D6A DFE6 L1416:  rcall L1411
C:04D6C F020         brcs L1419
C:04D6E F00B         brvs L1418
C:04D70 9508 L1417:  ret



C:04D72 2773 L1418:  eor r23, r19
C:04D74 F7EA         brpl L1417
C:04D76 C051 L1419:  rjmp L1433
; Float addition (compiler runtime, __addsf3):
; r19:r16 + r23:r20 -> r19:r16.
C:04D78 DFC8 L1420:  rcall L1407
C:04D7A F3E8         brcs L1419
C:04D7C F3B3         brvs L1416
C:04D7E F361         breq L1413
C:04D80 DFDB         rcall L1411
C:04D82 F3C8         brcs L1419
C:04D84 F383         brvs L1415
C:04D86 F3A1         breq L1417
C:04D88 DF4E         rcall L1387
C:04D8A 1740         cp r20, r16
C:04D8C 0751         cpc r21, r17
C:04D8E 0762         cpc r22, r18
C:04D90 0773         cpc r23, r19
C:04D92 F431         brne L1421
C:04D94 1401         cp r0, r1
C:04D96 F111         breq L1424
C:04D98 2400         clr r0
C:04D9A 94E8         clt
C:04D9C 9488         clc
C:04D9E C02B         rjmp L1426
C:04DA0 F078 L1421:  brcs L1422
C:04DA2 2E33         mov r3, r19
C:04DA4 2F37         mov r19, r23
C:04DA6 2D73         mov r23, r3
C:04DA8 2E32         mov r3, r18
C:04DAA 2F26         mov r18, r22
C:04DAC 2D63         mov r22, r3
C:04DAE 2E31         mov r3, r17
C:04DB0 2F15         mov r17, r21
C:04DB2 2D53         mov r21, r3
C:04DB4 2E30         mov r3, r16
C:04DB6 2F04         mov r16, r20
C:04DB8 2D43         mov r20, r3
C:04DBA 2C30         mov r3, r0
C:04DBC 2C01         mov r0, r1
C:04DBE 2C13         mov r1, r3
C:04DC0 1737 L1422:  cp r19, r23
C:04DC2 F039         breq L1423
C:04DC4 9566         lsr r22
C:04DC6 9557         ror r21
C:04DC8 9547         ror r20
C:04DCA 95F7         ror r31
C:04DCC 40E0         sbci r30, 0
C:04DCE 9573         inc r23
C:04DD0 CFF7         rjmp L1422
C:04DD2 FBE7 L1423:  bst r30, 7
C:04DD4 0FEE         lsl r30
C:04DD6 E0E0         ldi r30, 0
C:04DD8 2410         eor r1, r0
C:04DDA F06A         brmi L1426
C:04DDC 0FEF L1424:  add r30, r31
C:04DDE 1F04         adc r16, r20
C:04DE0 1F15         adc r17, r21
C:04DE2 1F26         adc r18, r22
C:04DE4 F460         brcc L1427
C:04DE6 9527         ror r18
C:04DE8 9517         ror r17
C:04DEA 9507         ror r16
C:04DEC 95E7         ror r30
C:04DEE F408         brcc L1425
C:04DF0 9468         set
C:04DF2 9533 L1425:  inc r19
C:04DF4 CF34         rjmp L1392
C:04DF6 0BEF L1426:  sbc r30, r31
C:04DF8 0B04         sbc r16, r20
C:04DFA 0B15         sbc r17, r21
C:04DFC 0B26         sbc r18, r22
C:04DFE CF2F L1427:  rjmp L1392
; Float subtraction (flips the sign of operand B, then adds):
; r19:r16 - r23:r20 -> r19:r16.
C:04E00 E8E0 L1428:  ldi r30, 128
C:04E02 277E         eor r23, r30
C:04E04 CFB9         rjmp L1420
C:04E06 2D30 L1429:  mov r19, r0
C:04E08 7830         andi r19, 128
C:04E0A 2722 L1430:  clr r18
C:04E0C 2711 L1431:  clr r17
C:04E0E 2700         clr r16
C:04E10 9508         ret



C:04E12 E73F L1432:  ldi r19, 127
C:04E14 2930         or r19, r0
C:04E16 E820         ldi r18, 128
C:04E18 CFF9         rjmp L1431
C:04E1A EF3F L1433:  ser r19
C:04E1C EF2F         ser r18
C:04E1E CFF6         rjmp L1431
C:04E20 DF8B L1434:  rcall L1411
C:04E22 F3D8         brcs L1433
C:04E24 F3D1         breq L1433
C:04E26 7870 L1435:  andi r23, 128
C:04E28 2737         eor r19, r23
C:04E2A 9508         ret



C:04E2C DF85 L1436:  rcall L1411
C:04E2E F3A8         brcs L1433
C:04E30 F3A3         brvs L1433
C:04E32 CFF9         rjmp L1435
C:04E34 7830 L1437:  andi r19, 128
C:04E36 2737         eor r19, r23
C:04E38 CF93         rjmp L1414
; Float multiplication (compiler runtime, __mulsf3):
; r19:r16 * r23:r20 -> r19:r16.
C:04E3A DF67 L1438:  rcall L1407
C:04E3C F370         brcs L1433
C:04E3E F383         brvs L1434
C:04E40 F3A9         breq L1436
C:04E42 DF7A         rcall L1411
C:04E44 F350         brcs L1433
C:04E46 F3B3         brvs L1437
C:04E48 F3A9         breq L1437
C:04E4A DEED         rcall L1387
C:04E4C 2401         eor r0, r1
C:04E4E 94E8         clt
C:04E50 573F         subi r19, 127
C:04E52 40E0         sbci r30, 0
C:04E54 0F37         add r19, r23
C:04E56 1FEF         adc r30, r31
C:04E58 F012         brmi L1439
C:04E5A F6D9         brne L1432
C:04E5C C003         rjmp L1440
C:04E5E 3E3A L1439:  cpi r19, 234
C:04E60 F290         brcs L1429
C:04E62 9468         set
C:04E64 E0E0 L1440:  ldi r30, 0
C:04E66 920A         st -Y, r0
C:04E68 93AA         st -Y, r26
C:04E6A 933A         st -Y, r19
C:04E6C 27AA         clr r26
C:04E6E 2433         clr r3
C:04E70 2422         clr r2
C:04E72 2733         clr r19
C:04E74 9F04         mul r16, r20
C:04E76 01F0         movw r31:r30, r1:r0
C:04E78 9F05         mul r16, r21
C:04E7A 0DF0         add r31, r0
C:04E7C 2D71         mov r23, r1
C:04E7E 1F73         adc r23, r19
C:04E80 9F14         mul r17, r20
C:04E82 0DF0         add r31, r0
C:04E84 1D71         adc r23, r1
C:04E86 1C22         rol r2
C:04E88 9F06         mul r16, r22
C:04E8A 0D70         add r23, r0
C:04E8C 1C21         adc r2, r1
C:04E8E 1C33         rol r3
C:04E90 9F15         mul r17, r21
C:04E92 0D70         add r23, r0
C:04E94 1C21         adc r2, r1
C:04E96 1E33         adc r3, r19
C:04E98 9F24         mul r18, r20
C:04E9A 0D70         add r23, r0
C:04E9C 1C21         adc r2, r1
C:04E9E 1E33         adc r3, r19
C:04EA0 9F16         mul r17, r22
C:04EA2 0C20         add r2, r0
C:04EA4 1C31         adc r3, r1
C:04EA6 1FAA         rol r26
C:04EA8 9F25         mul r18, r21
C:04EAA 0C20         add r2, r0
C:04EAC 1C31         adc r3, r1
C:04EAE 1FA3         adc r26, r19
C:04EB0 9F26         mul r18, r22
C:04EB2 0C30         add r3, r0
C:04EB4 1DA1         adc r26, r1
C:04EB6 9139         ld r19, Y+
C:04EB8 F45E         brtc L1442
C:04EBA 9533         inc r19
C:04EBC 95A6 L1441:  lsr r26
C:04EBE 9437         ror r3
C:04EC0 9427         ror r2
C:04EC2 9577         ror r23
C:04EC4 95F7         ror r31
C:04EC6 95E7         ror r30
C:04EC8 9533         inc r19
C:04ECA 3031         cpi r19, 1
C:04ECC F3BC         brlt L1441
C:04ECE C016         rjmp L1446
C:04ED0 23AA L1442:  tst r26
C:04ED2 F022         brmi L1443
C:04ED4 2333         tst r19
C:04ED6 F451         brne L1445
C:04ED8 9533         inc r19
C:04EDA C010         rjmp L1446
C:04EDC 9533 L1443:  inc r19
C:04EDE F471         brne L1446
C:04EE0 91A9         ld r26, Y+
C:04EE2 9009         ld r0, Y+
C:04EE4 CF96         rjmp L1432
C:04EE6 FDA7 L1444:  sbrc r26, 7
C:04EE8 C009         rjmp L1446
C:04EEA 953A         dec r19
C:04EEC 0FEE L1445:  lsl r30
C:04EEE 1FFF         rol r31
C:04EF0 1F77         rol r23
C:04EF2 1C22         rol r2
C:04EF4 1C33         rol r3
C:04EF6 1FAA         rol r26
C:04EF8 3032         cpi r19, 2
C:04EFA F7A8         brcc L1444
C:04EFC 94E8 L1446:  clt
C:04EFE 2BFE         or r31, r30
C:04F00 F009         breq L1447
C:04F02 9468         set
C:04F04 2F2A L1447:  mov r18, r26
C:04F06 0181         movw r17:r16, r3:r2
C:04F08 2FE7         mov r30, r23
C:04F0A 91A9         ld r26, Y+
C:04F0C 9009         ld r0, Y+
C:04F0E CEB0         rjmp L1394
C:04F10 DF13 L1448:  rcall L1411
C:04F12 F010         brcs L1449
C:04F14 F00B         brvs L1449
C:04F16 CF87         rjmp L1435
C:04F18 CF80 L1449:  rjmp L1433
C:04F1A DF0E L1450:  rcall L1411
C:04F1C F3E9         breq L1449
C:04F1E F3E0         brcs L1449
C:04F20 2E03 L1451:  mov r0, r19
C:04F22 2607         eor r0, r23
C:04F24 CF70 L1452:  rjmp L1429
C:04F26 2E03 L1453:  mov r0, r19
C:04F28 2607         eor r0, r23
C:04F2A CF73 L1454:  rjmp L1432
; Float division (compiler runtime, __divsf3):
; r19:r16 / r23:r20 -> r19:r16.
C:04F2C DEEE L1455:  rcall L1407
C:04F2E F3A0         brcs L1449
C:04F30 F37B         brvs L1448
C:04F32 F399         breq L1450
C:04F34 DF01         rcall L1411
C:04F36 F380         brcs L1449
C:04F38 F39B         brvs L1451
C:04F3A F3A9         breq L1453
C:04F3C DE74         rcall L1387
C:04F3E 2401         eor r0, r1
C:04F40 FD27 L1456:  sbrc r18, 7
C:04F42 C006         rjmp L1457
C:04F44 0F00         lsl r16
C:04F46 1F11         rol r17
C:04F48 1F22         rol r18
C:04F4A 5031         subi r19, 1
C:04F4C 40E0         sbci r30, 0
C:04F4E CFF8         rjmp L1456
C:04F50 FD67 L1457:  sbrc r22, 7
C:04F52 C006         rjmp L1458
C:04F54 0F44         lsl r20
C:04F56 1F55         rol r21
C:04F58 1F66         rol r22
C:04F5A 5071         subi r23, 1
C:04F5C 40F0         sbci r31, 0
C:04F5E CFF8         rjmp L1457
C:04F60 94E8 L1458:  clt
C:04F62 1B37         sub r19, r23
C:04F64 0BEF         sbc r30, r31
C:04F66 5831         subi r19, 129
C:04F68 4FEF         sbci r30, 255
C:04F6A F02A         brmi L1459
C:04F6C 23EE         tst r30
C:04F6E F6E9         brne L1454
C:04F70 3F3F         cpi r19, 255
C:04F72 F2D9         breq L1454
C:04F74 C003         rjmp L1460
C:04F76 3E3A L1459:  cpi r19, 234
C:04F78 F2A8         brcs L1452
C:04F7A 9468         set
C:04F7C E0E0 L1460:  ldi r30, 0
C:04F7E E0F0         ldi r31, 0
C:04F80 2411         clr r1
C:04F82 9413         inc r1
C:04F84 1740         cp r20, r16
C:04F86 0751         cpc r21, r17
C:04F88 0762         cpc r22, r18
C:04F8A F038         brcs L1462
C:04F8C 5031         subi r19, 1
C:04F8E F408         brcc L1461
C:04F90 9468         set
C:04F92 0F00 L1461:  lsl r16
C:04F94 1F11         rol r17
C:04F96 1F22         rol r18
C:04F98 1FEE         rol r30
C:04F9A 1B04 L1462:  sub r16, r20
C:04F9C 0B15         sbc r17, r21
C:04F9E 0B26         sbc r18, r22
C:04FA0 0BEF         sbc r30, r31
C:04FA2 0F00         lsl r16
C:04FA4 1F11         rol r17
C:04FA6 1F22         rol r18
C:04FA8 1FEE         rol r30
C:04FAA 920A         st -Y, r0
C:04FAC E179         ldi r23, 25
C:04FAE 957A L1463:  dec r23
C:04FB0 F0AA         brmi L1466
C:04FB2 1704         cp r16, r20
C:04FB4 0715         cpc r17, r21
C:04FB6 0726         cpc r18, r22
C:04FB8 07EF         cpc r30, r31
C:04FBA F030         brcs L1464
C:04FBC 1B04         sub r16, r20
C:04FBE 0B15         sbc r17, r21
C:04FC0 0B26         sbc r18, r22
C:04FC2 0BEF         sbc r30, r31
C:04FC4 9408         sec
C:04FC6 C001         rjmp L1465
C:04FC8 9488 L1464:  clc
C:04FCA 1C11 L1465:  rol r1
C:04FCC 1C22         rol r2
C:04FCE 1C33         rol r3
C:04FD0 1C00         rol r0
C:04FD2 0F00         lsl r16
C:04FD4 1F11         rol r17
C:04FD6 1F22         rol r18
C:04FD8 1FEE         rol r30
C:04FDA CFE9         rjmp L1463
C:04FDC F9F0 L1466:  bld r31, 0
C:04FDE 94E8         clt
C:04FE0 2BE2         or r30, r18
C:04FE2 2BE1         or r30, r17
C:04FE4 2BE0         or r30, r16
C:04FE6 F009         breq L1467
C:04FE8 9468         set
C:04FEA 9406 L1467:  lsr r0
C:04FEC 9437         ror r3
C:04FEE 9427         ror r2
C:04FF0 9417         ror r1
C:04FF2 95E7         ror r30
C:04FF4 F408         brcc L1468
C:04FF6 9468         set
C:04FF8 9573 L1468:  inc r23
C:04FFA F3B9         breq L1467
C:04FFC 9009         ld r0, Y+
C:04FFE 2333         tst r19
C:05000 F011         breq L1469
C:05002 FFF0         sbrs r31, 0
C:05004 C009         rjmp L1471
C:05006 9436 L1469:  lsr r3
C:05008 9427         ror r2
C:0500A 9417         ror r1
C:0500C 95E7         ror r30
C:0500E F408         brcc L1470
C:05010 9468         set
C:05012 9533 L1470:  inc r19
C:05014 3031         cpi r19, 1
C:05016 F3BC         brlt L1469
C:05018 2D01 L1471:  mov r16, r1
C:0501A 2D12         mov r17, r2
C:0501C 2D23         mov r18, r3
C:0501E CE28         rjmp L1394
C:05020 CE8B L1472:  rjmp L1411
C:05022 9498 L1473:  clz
C:05024 9508         ret



C:05026 9418         sez
C:05028 9508         ret



; Float compare (compiler runtime): r19:r16 vs r23:r20, Z flag on equality
; [Unverified]
C:0502A DE6F L1474:  rcall L1407
C:0502C F3D0         brcs L1473
C:0502E F3C1         breq L1472
C:05030 DE83         rcall L1411
C:05032 F3B8         brcs L1473
C:05034 1704         cp r16, r20
C:05036 0715         cpc r17, r21
C:05038 0726         cpc r18, r22
C:0503A 0737         cpc r19, r23
C:0503C 9508         ret



; Float compare (compiler runtime, __ltsf3 style): C flag set when
; r19:r16 < r23:r20 [Unverified]
C:0503E DE7C L1475:  rcall L1411
C:05040 F0A0         brcs L1480
C:05042 DE63         rcall L1407
C:05044 F090         brcs L1480
C:05046 F029 L1476:  breq L1477
C:05048 2FE3         mov r30, r19
C:0504A 27E7         eor r30, r23
C:0504C F43A         brpl L1479
C:0504E 1773         cp r23, r19
C:05050 9508         ret



C:05052 DE72 L1477:  rcall L1411
C:05054 F051         breq L1480
C:05056 F04E         brts L1480
C:05058 9408 L1478:  sec
C:0505A 9508         ret



C:0505C 1704 L1479:  cp r16, r20
C:0505E 0715         cpc r17, r21
C:05060 0726         cpc r18, r22
C:05062 0737         cpc r19, r23
C:05064 F019         breq L1481
C:05066 F416         brtc L1481
C:05068 F7B8         brcc L1478
C:0506A 9488 L1480:  clc
C:0506C 9508 L1481:  ret



; Float compare variant (>= / <= checks used by callers) [Unverified]
C:0506E DE64 L1482:  rcall L1411
C:05070 F3E0         brcs L1480
C:05072 DE4B         rcall L1407
C:05074 F3D0         brcs L1480
C:05076 DFE7         rcall L1476
C:05078 F3C0         brcs L1480
C:0507A 9408         sec
C:0507C 9508         ret



; Float library internal: table-driven conversion/normalization routines
; (L1483..L1500, reads tables from program memory) [Unverified]
C:0507E 9175 L1483:  lpm r23, Z+
C:05080 9165         lpm r22, Z+
C:05082 9155 L1484:  lpm r21, Z+
C:05084 9145 L1485:  lpm r20, Z+
C:05086 9015         lpm r1, Z+
C:05088 FA11         bst r1, 1
C:0508A 9025         lpm r2, Z+
C:0508C 9035         lpm r3, Z+
C:0508E 9508         ret



C:05090 DFF9 L1486:  rcall L1485
C:05092 1B04         sub r16, r20
C:05094 E010         ldi r17, 0
C:05096 C003         rjmp L1487
C:05098 DFF4         rcall L1484
C:0509A 1B04         sub r16, r20
C:0509C 0B15         sbc r17, r21
C:0509E E020 L1487:  ldi r18, 0
C:050A0 E030         ldi r19, 0
C:050A2 C005         rjmp L1488
C:050A4 DFEC         rcall L1483
C:050A6 1B04         sub r16, r20
C:050A8 0B15         sbc r17, r21
C:050AA 0B26         sbc r18, r22
C:050AC 0B37         sbc r19, r23
C:050AE F0B8 L1488:  brcs L1493
C:050B0 FC10         sbrc r1, 0
C:050B2 C017         rjmp L1494
C:050B4 9145         lpm r20, Z+
C:050B6 9005         lpm r0, Z+
C:050B8 0FE0         add r30, r16
C:050BA 1FF1         adc r31, r17
C:050BC 1704         cp r16, r20
C:050BE 0510         cpc r17, r0
C:050C0 E040         ldi r20, 0
C:050C2 0724         cpc r18, r20
C:050C4 0734         cpc r19, r20
C:050C6 F458 L1489:  brcc L1493
C:050C8 F436         brtc L1491
C:050CA 9104 L1490:  lpm r16, Z
C:050CC 2400         clr r0
C:050CE 01F1         movw r31:r30, r3:r2
C:050D0 1BE0         sub r30, r16
C:050D2 09F0         sbc r31, r0
C:050D4 9409         ijmp
C:050D6 0FE0 L1491:  add r30, r16
C:050D8 1FF1         adc r31, r17
C:050DA 9025 L1492:  lpm r2, Z+
C:050DC 9035         lpm r3, Z+
C:050DE 01F1 L1493:  movw r31:r30, r3:r2
C:050E0 9409         ijmp
C:050E2 F411 L1494:  brne L1496
C:050E4 F7D6 L1495:  brtc L1492
C:050E6 CFF1         rjmp L1490
C:050E8 9631 L1496:  adiw r31:r30, 1
C:050EA F00E         brts L1497
C:050EC 9631         adiw r31:r30, 1
C:050EE E050 L1497:  ldi r21, 0
C:050F0 E060         ldi r22, 0
C:050F2 E070         ldi r23, 0
C:050F4 9145         lpm r20, Z+
C:050F6 3F4B         cpi r20, 251
C:050F8 F048         brcs L1500
C:050FA F389         breq L1493
C:050FC 3F4F         cpi r20, 255
C:050FE F029         breq L1499
C:05100 3F4E         cpi r20, 254
C:05102 F011         breq L1498
C:05104 9175         lpm r23, Z+
C:05106 9165         lpm r22, Z+
C:05108 9155 L1498:  lpm r21, Z+
C:0510A 9145 L1499:  lpm r20, Z+
C:0510C 1B04 L1500:  sub r16, r20
C:0510E 0B15         sbc r17, r21
C:05110 0B26         sbc r18, r22
C:05112 0B37         sbc r19, r23
C:05114 F339         breq L1495
C:05116 F318         brcs L1493
C:05118 CFE7         rjmp L1496
C:0511A 92FA L1501:  st -Y, r15
C:0511C 92EA         st -Y, r14
C:0511E 92DA L1502:  st -Y, r13
C:05120 92CA L1503:  st -Y, r12
C:05122 92BA L1504:  st -Y, r11
C:05124 92AA L1505:  st -Y, r10
C:05126 929A         st -Y, r9
C:05128 928A         st -Y, r8
C:0512A 927A         st -Y, r7
C:0512C 926A         st -Y, r6
C:0512E 925A L1506:  st -Y, r5
C:05130 924A L1507:  st -Y, r4
; _prologue [Unverified AI]
C:05132 93BA Fprlg:  st -Y, r27 ; store X pointer to SRAM
C:05134 93AA         st -Y, r26
C:05136 939A         st -Y, r25 ; whatever is in r25:r24
C:05138 938A         st -Y, r24
C:0513A 9508         ret



C:0513C 84FF L1509:  ldd r15, Y+15
C:0513E 84EE         ldd r14, Y+14
C:05140 84DD L1510:  ldd r13, Y+13
C:05142 84CC L1511:  ldd r12, Y+12
C:05144 84BB L1512:  ldd r11, Y+11
C:05146 84AA L1513:  ldd r10, Y+10
C:05148 8499         ldd r9, Y+9
C:0514A 8488         ldd r8, Y+8
C:0514C 807F         ldd r7, Y+7
C:0514E 806E         ldd r6, Y+6
C:05150 805D L1514:  ldd r5, Y+5
C:05152 804C L1515:  ldd r4, Y+4
C:05154 81BB L1516:  ldd r27, Y+3 ; _epilogue [Unverified AI]
C:05156 81AA         ldd r26, Y+2
C:05158 8199         ldd r25, Y+1
C:0515A 8188         ld r24, Y
C:0515C E0F0         ldi r31, 0
C:0515E 0FEC         add r30, r28
C:05160 1FFD         adc r31, r29
C:05162 01EF         movw r29:r28, r31:r30
C:05164 9508         ret



C:05166 E001 L1517:  ldi r16, 1
C:05168 9508         ret



C:0516A E020 L1518:  ldi r18, 0
C:0516C D006         rcall L1520
C:0516E F7E9         brne L1518
C:05170 9508         ret



C:05172 9125 L1519:  lpm r18, Z+
C:05174 D002         rcall L1520
C:05176 F7E9         brne L1519
C:05178 9508         ret



C:0517A 932D L1520:  st X+, r18
C:0517C 5001         subi r16, 1
C:0517E 4010         sbci r17, 0
C:05180 2F20         mov r18, r16
C:05182 2B21         or r18, r17
C:05184 9508         ret



; called shortly after reset and only there
C:05186 EB8A L1521:  ldi r24, 186; 0xBA
C:05188 E591         ldi r25, 81; 0x51
C:0518A 01FC L1522:  movw r31:r30, r25:r24 ; Z pointer gets 0x51BA
C:0518C 9105         lpm r16, Z+
C:0518E 9114         lpm r17, Z
C:05190 01FC         movw r31:r30, r25:r24
C:05192 9632         adiw r31:r30, 2
C:05194 91A5         lpm r26, Z+ ; set X pointer to 0x0380
C:05196 91B4         lpm r27, Z
C:05198 01FC         movw r31:r30, r25:r24
C:0519A 9634         adiw r31:r30, 4
C:0519C 9125         lpm r18, Z+
C:0519E 9134         lpm r19, Z
C:051A0 2F42         mov r20, r18
C:051A2 2B43         or r20, r19 ; 0x51 or 0xC6 (1010001 or 11000110) = 1110111
C:051A4 F019         breq L1523 ; dont branch
C:051A6 01F9         movw r31:r30, r19:r18
C:051A8 DFE4         rcall L1519
C:051AA C001         rjmp L1524
C:051AC DFDE L1523:  rcall L1518
C:051AE 9606 L1524:  adiw r25:r24, 6
C:051B0 E511         ldi r17, 81
C:051B2 3C86         cpi r24, 198
C:051B4 0791         cpc r25, r17
C:051B6 F348         brcs L1522
C:051B8 9508         ret ; returns from call to L1521


; from here on probably not code
C:051BA 001D         .dw 0x001D ; __do_copy_data [Unverified AI]
C:051BC 0380         fmuls r16, r16
C:051BE 51C6         subi r28, 22
C:051C0 03E1         fmuls r22, r17
C:051C2 039D         fmulsu r17, r21
C:051C4 0000         nop
C:051C6 0004         .dw 0x0004
C:051C8 0000         nop
C:051CA 0000         nop
C:051CC 0000         nop
C:051CE 0000         nop
C:051D0 0000         nop
C:051D2 0000         nop
C:051D4 0000         nop
C:051D6 0004         .dw 0x0004
C:051D8 0000         nop
C:051DA 0000         nop
C:051DC 0000         nop
C:051DE 0000         nop
C:051E0 0000         nop
C:051E2 8F00         std Z+24, r16
C:051E4 59FC         subi r31, 156
C:051E6 72D7         andi r29, 39
C:051E8 FEAB         .dw 0xFEAB
C:051EA 3EFB         cpi r31, 235
C:051EC ECB8         ldi r27, 200
C:051EE 3A51         cpi r21, 161
C:051F0 86DA         std Y+10, r13
C:051F2 CF69         rjmp L1489
C:051F4 FAED         .dw 0xFAED
C:051F6 FCC2         sbrc r12, 2
C:051F8 C0BA         rjmp L1525
C:051FA FEEB         .dw 0xFEEB
C:051FC E8BF         ldi r27, 143
C:051FE 6E9C         ori r25, 236
