; ===============================================================================
; 320x200 mouse tiklama oyunu (TASM/DOS)
; Kurallar:
; - 1 dakika sure
; - Her yeni sol tikta +10 puan
; - 100 puanda oyun kazanilir (10 tik)
; - Kare her tikta farkli yone devam eder
; ===============================================================================

.model small
.stack 100h

.data
; ------------------------------------------------------------------------------
; Oyun sabitleri
; ------------------------------------------------------------------------------
GAME_TICKS      equ 1092        ; 1 dakika * 18.2 tick/saniye
TICKS_PER_SEC   equ 18          ; BIOS saat kesintisi hizi
HUD_TOP         equ 10          ; ust bilgi alani piksel yuksekligi

; ------------------------------------------------------------------------------
; Oyun degiskenleri - kare konumu ve boyutu
; ------------------------------------------------------------------------------
x_pos           dw 120           ; kare X konumu (piksel)
y_pos           dw 80            ; kare Y konumu (piksel)
square_size     dw 50            ; kare boyutu (piksel)
delay_val       dw 250           ; donme gecikmesi (dongu sayisi)

; ------------------------------------------------------------------------------
; Skor ve hareket durumu
; ------------------------------------------------------------------------------
score           dw 0             ; oyuncu puani
move_dir        db 0             ; hareket yonu: 0=sag, 1=sol, 2=yukari, 3=asagi
steps_left      dw 0             ; secilen yonde kalan adim sayisi
prev_left_down  db 0             ; yeni tik algisi icin onceki buton durumu

; ------------------------------------------------------------------------------
; Mouse durumu
; ------------------------------------------------------------------------------
mouse_x         dw 0             ; mouse X konumu
mouse_y         dw 0             ; mouse Y konumu

; ------------------------------------------------------------------------------
; Zaman olcumleri
; ------------------------------------------------------------------------------
start_tick_lo   dw 0             ; baslangic zamani (dusuk word)
start_tick_hi   dw 0             ; baslangic zamani (yuksek word)
elapsed_lo      dw 0             ; gecen sure (dusuk word)
elapsed_hi      dw 0             ; gecen sure (yuksek word)

; ------------------------------------------------------------------------------
; Mesaj dizileri (DOS stringleri)
; ------------------------------------------------------------------------------
msg_win         db 13,10,'TEBRIKLER! Oyunu bitirdin.$'
msg_lose        db 13,10,'OYUN BITTI!$'
msg_score       db 13,10,'Puan: $'
msg_level       db 13,10,'Tik sayisi: $'
msg_remain      db 13,10,'Kalan sure (sn): $'
msg_exit        db 13,10,'Cikis yapildi.$'
msg_nl          db 13,10,'$'
hud_time_label  db 'SURE: ',0    ; BIOS modunda sure etiketi
hud_score_label db '  PUAN: ',0  ; BIOS modunda puan etiketi

.code
; =============================================================================
; ANA PROGRAM
; =============================================================================
start:
    ; Veri segmentini ayarla
    mov ax, @data
    mov ds, ax

    ; ----------------------------------------------------------------------------
    ; Baslangic zamanini al (BIOS saat kesintisi 1Ah)
    ; CX:DX = gecen tick sayisi
    ; ----------------------------------------------------------------------------
    mov ah, 00h
    int 1Ah
    mov start_tick_hi, cx      ; yuksek word'u sakla
    mov start_tick_lo, dx      ; dusuk word'u sakla

    ; ----------------------------------------------------------------------------
    ; Grafik moda gec (VGA 320x200 256 renk)
    ; ----------------------------------------------------------------------------
    mov ax, 13h
    int 10h

    ; ----------------------------------------------------------------------------
    ; Mouse surucusunu baslat ve fareyi goster
    ; ----------------------------------------------------------------------------
    xor ax, ax                 ; AX = 0 -> mouse reset
    int 33h                    ; mouse interrupt
    mov ax, 1                  ; AX = 1 -> fareyi goster
    int 33h

    ; Ilk kare pozisyonunu rastgele ayarla
    call randomize_position

; =============================================================================
; OYUN ANA DONGUSU
; =============================================================================
main_loop:
    ; Gecen sureyi guncelle
    call update_elapsed
    ; Sure dolup dolmadigini kontrol et
    call time_is_up
    jc  game_lose              ; sure dolduysa kaybet

    ; Ekrani temizle
    call clear_screen
    ; HUD bilgilerini ciz
    call draw_hud
    ; Kareyi ciz
    call draw_square

    ; ----------------------------------------------------------------------------
    ; Mouse durumunu oku (fonksiyon 3 = durum sorgula)
    ; BX: buton durumu, CX: X, DX: Y
    ; ----------------------------------------------------------------------------
    mov ax, 3
    int 33h
    shr cx, 1                  ; 640->320 olceklendirme (CX/2)
    mov mouse_x, cx
    mov mouse_y, dx

    ; Sol tik (bit 0) basili mi?
    test bx, 1
    jz  mouse_released        ; tik yoksa atla
    cmp prev_left_down, 0      ; once tik yok muydu?
    jne movement_and_delay    ; onceki frame'de de basiliydi
    mov prev_left_down, 1      ; tik basildi bayragi
    call process_click         ; tiklamayi isle
    cmp score, 100             ; kazanma kosulu?
    jae game_win
    jmp movement_and_delay

mouse_released:
    mov prev_left_down, 0      ; buton birakildi

movement_and_delay:
    ; Kareyi rastgele hareket ettir
    call move_square_random
    ; Gecikme uygula (oyun yavaslatma)
    call apply_delay

    ; ESC tusu kontrolu (KB interrupt 16h)
    ; Klavye tamponu dolu mu? (fonksiyon 1)
    mov ah, 01h
    int 16h
    jz  main_loop           ; bos -> donguye devam
    ; Tus oku (fonksiyon 0)
    mov ah, 00h
    int 16h
    cmp al, 27               ; ESC tusu = 27
    je  user_exit
    jmp main_loop

; =============================================================================
; KAZANMA DURUMU - Skor 100'e ulasti
; =============================================================================
game_win:
    call update_elapsed
    call switch_to_text

    ; "TEBRIKLER" mesajini yazdir
    lea dx, msg_win
    mov ah, 09h
    int 21h

    ; Puani yazdir
    lea dx, msg_score
    mov ah, 09h
    int 21h
    mov ax, score
    call print_word

    ; Kalan sureyi yazdir
    lea dx, msg_remain
    mov ah, 09h
    int 21h
    call print_remaining_seconds

    lea dx, msg_nl
    mov ah, 09h
    int 21h
    jmp exit_program

; =============================================================================
; KAYBETME DURUMU - Sure doldu
; =============================================================================
game_lose:
    call switch_to_text

    ; "OYUN BITTI" mesajini yazdir
    lea dx, msg_lose
    mov ah, 09h
    int 21h

    ; Tik sayisini yazdir (skor/10)
    lea dx, msg_level
    mov ah, 09h
    int 21h
    mov ax, score
    xor dx, dx
    mov bx, 10
    div bx
    call print_word

    ; Puani yazdir
    lea dx, msg_score
    mov ah, 09h
    int 21h
    mov ax, score
    call print_word

    lea dx, msg_nl
    mov ah, 09h
    int 21h
    jmp exit_program

; =============================================================================
; KULLANICI CIKISI - ESC ile cikis
; =============================================================================
user_exit:
    call switch_to_text
    lea dx, msg_exit
    mov ah, 09h
    int 21h

exit_program:
    ; DOS'a don (cikis kodu 0)
    mov ax, 4C00h
    int 21h

; =============================================================================
; YARDIMCI PROSEDURLER
; =============================================================================

; ----------------------------------------------------------------------------
; switch_to_text: Grafik modundan metin moduna gecis
; ----------------------------------------------------------------------------
switch_to_text proc
    push ax
    mov ax, 2
    int 33h          ; mouse gizle
    mov ax, 3
    int 10h          ; metin moduna gec
    pop ax
    ret
switch_to_text endp

; ----------------------------------------------------------------------------
; update_elapsed: Baslangictan itibaren gecen sureyi hesapla
; ----------------------------------------------------------------------------
update_elapsed proc
    push ax
    push bx
    push cx
    push dx

    ; Anlik zamani al
    mov ah, 00h
    int 1Ah

    ; Gecen sure = simdiki zaman - baslangic zamani
    mov ax, dx
    sub ax, start_tick_lo
    mov elapsed_lo, ax

    mov ax, cx
    sbb ax, start_tick_hi    ; borc cekme ile
    mov elapsed_hi, ax

    pop dx
    pop cx
    pop bx
    pop ax
    ret
update_elapsed endp

; ----------------------------------------------------------------------------
; time_is_up: Oyun suresinin dolup dolmadigini kontrol et
; C = 1 ise sure doldu
; ----------------------------------------------------------------------------
time_is_up proc
    push ax
    push dx

    mov dx, elapsed_hi
    cmp dx, 0
    ja  timeout               ; >65535 tick gecti
    mov ax, elapsed_lo
    cmp ax, GAME_TICKS        ; 1092 tick = 60 saniye
    jae timeout
    clc                        ; sure henuz dolmadi
    jmp done_time
timeout:
    stc                        ; sure doldu
done_time:
    pop dx
    pop ax
    ret
time_is_up endp

; ----------------------------------------------------------------------------
; clear_screen: Ekrani siyah ile temizle (VGA video bellegi)
; ----------------------------------------------------------------------------
clear_screen proc
    push ax
    push cx
    push di
    push es

    ; VGA video bellek segmenti
    mov ax, 0A000h
    mov es, ax
    xor di, di                ; offset 0
    xor ax, ax                ; siyah renk
    mov cx, 32000             ; 64000 byte / 2
    rep stosw                 ; CX kere AX'i video bellege yaz

    pop es
    pop di
    pop cx
    pop ax
    ret
clear_screen endp

; ----------------------------------------------------------------------------
; draw_hud: Ust bilgi alaninda sure ve puani goster
; ----------------------------------------------------------------------------
draw_hud proc
    push ax
    push dx

    ; Imleci sol ust köseye tasi
    mov dh, 0
    mov dl, 0
    call bios_set_cursor

    ; Sure etiketi
    lea dx, hud_time_label
    call bios_print_z
    call print_remaining_seconds_bios

    ; Puan etiketi
    lea dx, hud_score_label
    call bios_print_z
    mov ax, score
    call print_word_bios

    pop dx
    pop ax
    ret
draw_hud endp

; ----------------------------------------------------------------------------
; draw_square: Kareyi ekrana ciz
; ----------------------------------------------------------------------------
draw_square proc
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    ; Video segmenti
    mov ax, 0A000h
    mov es, ax

    ; Satir offseti = y * 320 + x
    mov ax, y_pos
    mov bx, 320
    mul bx
    add ax, x_pos
    mov di, ax

    ; Kare boyutu
    mov si, square_size
row_loop:
    push di
    mov cx, square_size      ; satir genisligi
    mov al, 12                ; acik mavi renk
    rep stosb                 ; CX kere bayt yaz
    pop di
    add di, 320               ; bir sonraki satir
    dec si
    jnz row_loop

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
draw_square endp
    pop ax
    ret
draw_square endp

; =============================================================================
; TIKLAMA ISLEME
; =============================================================================

; ----------------------------------------------------------------------------
; process_click: Fare tiklamasini isle
; - Yeni yon sec
; - Kare uzerine tiklandi mi?
; - Skor artir, kareyi kucult, hizlandir
; ----------------------------------------------------------------------------
process_click proc
    push ax
    push bx
    push dx

    ; Yeni hareket yonu zorla
    call force_new_direction
    ; Tiklama kare uzerinde mi?
    call is_click_on_square
    cmp al, 1
    jne pc_done

    ; Skoru 10 artir (max 100)
    mov ax, score
    add ax, 10
    cmp ax, 100
    jbe score_ok
    mov ax, 100
score_ok:
    mov score, ax
    ; Kareyi %20 kucult
    call shrink_square_20_percent
    ; Hizi %20 artir
    call speed_up_20_percent
    ; Yeni pozisyon sec
    call randomize_position

pc_done:
    pop dx
    pop bx
    pop ax
    ret
process_click endp

; ----------------------------------------------------------------------------
; shrink_square_20_percent: Kare boyutunu %20 azalt
; ----------------------------------------------------------------------------
shrink_square_20_percent proc
    push ax
    push bx
    push dx

    ; boyut = boyut * 80 / 100
    mov ax, square_size
    mov bx, 80
    mul bx
    mov bx, 100
    xor dx, dx
    div bx
    cmp ax, 6                   ; min boyut siniri
    jae ss_ok
    mov ax, 6
ss_ok:
    mov square_size, ax

    pop dx
    pop bx
    pop ax
    ret
shrink_square_20_percent endp

; ----------------------------------------------------------------------------
; is_click_on_square: Mouse tiklamasinin kare uzerinde olup olmadigini kontrol et
; AL = 1 ise tiklama kare uzerinde
; ----------------------------------------------------------------------------
is_click_on_square proc
    push bx
    xor al, al                   ; varsayilan: 0

    ; X kontrolu
    mov ax, mouse_x
    cmp ax, x_pos
    jb  ics_done                ; sol disinda
    mov bx, x_pos
    add bx, square_size
    dec bx
    cmp ax, bx
    ja  ics_done                ; sag disinda

    ; Y kontrolu
    mov ax, mouse_y
    cmp ax, y_pos
    jb  ics_done                ; ust disinda
    mov bx, y_pos
    add bx, square_size
    dec bx
    cmp ax, bx
    ja  ics_done                ; alt disinda

    mov al, 1                    ; kare icinde
ics_done:
    pop bx
    ret
is_click_on_square endp

; ----------------------------------------------------------------------------
; speed_up_20_percent: Oyun hizini %20 artir (gecikmeyi azalt)
; ----------------------------------------------------------------------------
speed_up_20_percent proc
    push ax
    push bx
    push dx

    ; delay = delay * 80 / 100
    mov ax, delay_val
    mov bx, 80
    mul bx
    mov bx, 100
    xor dx, dx
    div bx
    cmp ax, 8                    ; min gecikme siniri
    jae su_ok
    mov ax, 8
su_ok:
    mov delay_val, ax

    pop dx
    pop bx
    pop ax
    ret
speed_up_20_percent endp

; =============================================================================
; HAREKET FONKSIYONLARI
; =============================================================================

; ----------------------------------------------------------------------------
; force_new_direction: Mevcut yonden farkli yeni yon sec
; ----------------------------------------------------------------------------
force_new_direction proc
    push ax
    mov al, move_dir
    call choose_new_motion
    cmp move_dir, al
    jne fnd_done
    mov al, move_dir
    inc al
    and al, 03h                ; 0-3 arasinda tut
    mov move_dir, al
fnd_done:
    pop ax
    ret
force_new_direction endp

; ----------------------------------------------------------------------------
; move_square_random: Kareyi mevcut yonde hareket ettir
; ----------------------------------------------------------------------------
move_square_random proc
    push ax
    push bx
    push cx
    push dx

    ; Yeni yon secilmemisse sec
    cmp steps_left, 0
    jne have_steps
    call choose_new_motion

have_steps:
    mov ax, x_pos
    mov cx, y_pos

    ; Yon kontrolu (BL register kullan)
    mov bl, move_dir
    cmp bl, 0
    je go_right
    cmp bl, 1
    je go_left
    cmp bl, 2
    je go_up
    jmp go_down

go_right:
    add ax, 2                  ; saga hareket
    jmp apply_xy

go_left:
    sub ax, 2                  ; sola hareket
    jmp apply_xy

go_up:
    sub cx, 2                  ; yukari hareket
    jmp apply_xy

go_down:
    add cx, 2                  ; asagi hareket
    jmp apply_xy

apply_xy:
    xor bl, bl                 ; tampon bayragi sifirla

    ; X sinir kontrolu (0 - 319)
    mov dx, 319
    sub dx, square_size
    cmp ax, 0
    jge check_x_max
    xor ax, ax
    or  bl, 1                  ; sol sinir carpti
    jmp x_done
check_x_max:
    cmp ax, dx
    jle x_done
    mov ax, dx
    or  bl, 1                  ; sag sinir carpti
x_done:

    ; Y sinir kontrolu (HUD_TOP - 199)
    mov dx, 199
    sub dx, square_size
    cmp cx, HUD_TOP
    jge check_y_max
    mov cx, HUD_TOP
    or  bl, 2                  ; ust sinir carpti
    jmp y_done
check_y_max:
    cmp cx, dx
    jle y_done
    mov cx, dx
    or  bl, 2                  ; alt sinir carpti
y_done:

    ; Yeni pozisyonu kaydet
    mov x_pos, ax
    mov y_pos, cx

    ; Carpma olduysa yon degistir
    cmp bl, 0
    je dec_step
    call bounce_direction

dec_step:
    cmp steps_left, 0
    je move_done
    dec steps_left
    je move_done
    dec steps_left

move_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
move_square_random endp

; ----------------------------------------------------------------------------
; choose_new_motion: Rastgele yon ve adim sayisi sec
; ----------------------------------------------------------------------------
choose_new_motion proc
    push ax
    push bx
    push cx
    push dx

    ; Sistem saatinden rastgele sayi al
    mov ah, 00h
    int 1Ah

    ; Karma algoritma ile yon sec
    mov al, dl
    xor al, cl
    add al, byte ptr x_pos
    add al, byte ptr y_pos
    add al, byte ptr score
    and al, 03h
    mov move_dir, al

    ; Adim sayisi = 15 + (saat % 70)
    mov ax, dx
    xor dx, dx
    mov bx, 70
    div bx
    mov ax, dx
    add ax, 15
    mov steps_left, ax

    pop dx
    pop cx
    pop bx
    pop ax
    ret
choose_new_motion endp

; ----------------------------------------------------------------------------
; bounce_direction: Kenara carptiginda yonu degistir
; ----------------------------------------------------------------------------
bounce_direction proc
    push ax
    mov al, move_dir

    ; X ekseni tersine cevir
    test bl, 1
    jz   only_y
    cmp al, 0
    jne bd_x1
    mov al, 1
    jmp bd_x_done
bd_x1:
    cmp al, 1
    jne bd_x_done
    mov al, 0
bd_x_done:

only_y:
    ; Y ekseni tersine cevir
    test bl, 2
    jz   bd_done
    cmp al, 2
    jne bd_y1
    mov al, 3
    jmp bd_done
bd_y1:
    cmp al, 3
    jne bd_done
    mov al, 2

bd_done:
    mov move_dir, al
    pop ax
    ret
bounce_direction endp

; ----------------------------------------------------------------------------
; shrink_and_speedup: Kareyi ve hizi biraz degistir (alternatif)
; ----------------------------------------------------------------------------
shrink_and_speedup proc
    push ax
    push bx
    push dx

    ; Kare boyutu %10 azal
    mov ax, square_size
    mov bx, 9
    mul bx
    mov bx, 10
    xor dx, dx
    div bx
    cmp ax, 6
    jae keep_size
    mov ax, 6
keep_size:
    mov square_size, ax

    ; Gecikme %10 azal
    mov ax, delay_val
    mov bx, 9
    mul bx
    mov bx, 10
    xor dx, dx
    div bx
    cmp ax, 40
    jae keep_delay
    mov ax, 40
keep_delay:
    mov delay_val, ax

    pop dx
    pop bx
    pop ax
    ret
shrink_and_speedup endp

; =============================================================================
; POZISYON VE ZAMAN FONKSIYONLARI
; =============================================================================

; ----------------------------------------------------------------------------
; randomize_position: Kareyi ekranda rastgele konumlandir
; ----------------------------------------------------------------------------
randomize_position proc
    push ax
    push bx
    push cx
    push dx

    ; Saatten rastgele X pozisyonu
    mov ah, 00h
    int 1Ah

    mov bx, 320
    sub bx, square_size
    cmp bx, 1
    jae x_ok
    mov x_pos, 0
    jmp y_calc
x_ok:
    mov ax, dx
    xor dx, dx
    div bx
    mov x_pos, dx

y_calc:
    ; Y pozisyonu (HUD sonrasi alan)
    mov bx, 200
    sub bx, square_size
    sub bx, HUD_TOP
    cmp bx, 1
    jae y_ok
    mov y_pos, HUD_TOP
    jmp rand_done
y_ok:
    mov ax, cx
    xor dx, dx
    div bx
    add dx, HUD_TOP
    mov y_pos, dx

rand_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
randomize_position endp

; ----------------------------------------------------------------------------
; apply_delay: Donme hizi icin bekleme
; ----------------------------------------------------------------------------
apply_delay proc
    push ax
    push bx
    push cx

    mov bx, delay_val
outer_delay:
    mov cx, 800
inner_delay:
    loop inner_delay
    dec bx
    jnz outer_delay

    pop cx
    pop bx
    pop ax
    ret
apply_delay endp

; =============================================================================
; BIOS CIKTI FONKSIYONLARI
; =============================================================================

; ----------------------------------------------------------------------------
; bios_set_cursor: Imleci belirli konuma tasi
; ----------------------------------------------------------------------------
bios_set_cursor proc
    push ax
    push bx
    mov ah, 02h                ; set cursor position
    mov bh, 0                  ; sayfa 0
    int 10h
    pop bx
    pop ax
    ret
bios_set_cursor endp

; ----------------------------------------------------------------------------
; bios_putc: Tek karakter yazdir (BIOS int 10h)
; ----------------------------------------------------------------------------
bios_putc proc
    push bx
    mov ah, 0Eh                ; teletype cikti
    mov bh, 0                  ; sayfa 0
    mov bl, 15                 ; beyaz renk
    int 10h
    pop bx
    ret
bios_putc endp

; ----------------------------------------------------------------------------
; bios_print_z: Sifir sonlandirmali string yazdir
; ----------------------------------------------------------------------------
bios_print_z proc
    push ax
    push dx
    push si
    mov si, dx
bpz_loop:
    mov al, [si]
    cmp al, 0
    je  bpz_done
    call bios_putc
    inc si
    jmp bpz_loop
bpz_done:
    pop si
    pop dx
    pop ax
    ret
bios_print_z endp

; ----------------------------------------------------------------------------
; print_word_bios: Word sayisini BIOS ile yazdir
; ----------------------------------------------------------------------------
print_word_bios proc
    push ax
    push bx
    push cx
    push dx

    cmp ax, 0
    jne pwb_conv
    mov al, '0'
    call bios_putc
    jmp pwb_done

pwb_conv:
    xor cx, cx
    mov bx, 10
pwb_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne pwb_loop

pwb_print:
    pop dx
    add dl, '0'
    mov al, dl
    call bios_putc
    loop pwb_print

pwb_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_word_bios endp

; ----------------------------------------------------------------------------
; print_remaining_seconds_bios: Kalan saniyeyi BIOS ile yazdir
; ----------------------------------------------------------------------------
print_remaining_seconds_bios proc
    push dx
    push bx

    mov ax, GAME_TICKS
    sub ax, elapsed_lo
    jnc prsb_ok
    xor ax, ax
prsb_ok:
    xor dx, dx
    mov bx, TICKS_PER_SEC
    div bx
    call print_word_bios

    pop bx
    pop dx
    ret
print_remaining_seconds_bios endp

; ----------------------------------------------------------------------------
; print_remaining_seconds: Kalan saniyeyi DOS ile yazdir
; ----------------------------------------------------------------------------
print_remaining_seconds proc
    push dx
    push bx

    mov ax, GAME_TICKS
    sub ax, elapsed_lo
    jnc rem_ok
    xor ax, ax
rem_ok:
    xor dx, dx
    mov bx, TICKS_PER_SEC
    div bx
    call print_word

    pop bx
    pop dx
    ret
print_remaining_seconds endp

; ----------------------------------------------------------------------------
; print_word: Word sayisini DOS ile yazdir
; ----------------------------------------------------------------------------
print_word proc
    push ax
    push bx
    push cx
    push dx

    cmp ax, 0
    jne pw_conv
    mov dl, '0'
    mov ah, 02h
    int 21h
    jmp pw_done

pw_conv:
    xor cx, cx
    mov bx, 10
pw_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne pw_loop

pw_print:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop pw_print

pw_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_word endp

end start