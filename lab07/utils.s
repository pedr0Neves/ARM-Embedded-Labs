/* Global Symbols */
.global div
.global .memory_clear
.global .memory_dump
.global .memcmp
.global .str_cmp
.global .delay
.global .delay_1s
.global .dec_digit_to_ascii
.global .print_string
.global .print_nstring
.global .hex_to_ascii
.global .hex_to_ascii_number
.global .int_to_ascii
.global .hex_digit_to_ascii
.global .ascii_to_dec
.global .ascii_to_hex
.global .ascii_digit_to_hex

.type div, %function
.type .memory_clear, %function
.type .memory_dump, %function
.type .memcmp, %function
.type .str_cmp, %function
.type .dec_digit_to_ascii, %function
.type .print_nstring, %function
.type .hex_digit_to_ascii, %function
.type .ascii_to_dec, %function
.type .ascii_to_hex, %function
.type .ascii_digit_to_hex, %function
.type .hex_to_ascii_number, %function


/* Text Section */
.section .text,"ax"
         .code 32
         .align 4
         
/********************************************************
Division
//Input  --> Num: R0, Den: R1 
//Output --> Quot: R0, Rem: R2
********************************************************/
div:
    mov r2, r0
    mov r3, r1
    mov r0, #0
div_loop:
    cmp r2,r3
    blt fim_div 
    sub r2, r2, r3
    add r0, r0, #1
    b div_loop
fim_div:
    bx lr  
/********************************************************/

/********************************************************
Limpa memória
R0-> Endereço
R1-> Tamanho
/********************************************************/
.memory_clear:
    stmfd sp!,{r0-r2,lr}
    add     r1, r1, r0
    mov     r2, #0
0:
    cmp     r0, r1
    strlt   r2, [r0], #4
    blt     0b
    ldmfd sp!,{r0-r2,pc}
/********************************************************/

/********************************************************
Memory Dump
------------
Imprime o conteúdo da memória.
R0 -> Endereço inicial
R1 -> Quantidade de endereços 
********************************************************/
.memory_dump:
    stmfd sp!,{r0-r3,lr}
    mov r2, r0
    mov r3, r1

dump_loop:  
    // Imprime o endereço
    ldr r0, =hex_prefix
    mov r1, #2
    bl .print_nstring
    mov r0, r2
    bl .hex_to_ascii 

    // Imprime o separador '  :  '
    ldr r0, =dump_separator
    mov r1, #5
    bl .print_nstring

    // Imprime o conteúdo
    ldr r0, =hex_prefix
    mov r1, #2
    bl .print_nstring
    ldr r0, [r2], #4
    bl .hex_to_ascii
    
    //Salta linha
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring

    //Verifica se já terminou
    subs r3, r3, #4
    bne dump_loop

    ldmfd sp!,{r0-r3,pc}


/********************************************************
DELAY
********************************************************/
.delay:
    ldr r1, =0xfffffff
.wait:
    sub r1, r1, #0x1
    cmp r1, #0
    bne .wait
    bx lr
/********************************************************/
.delay_1s:
    stmfd sp!,{r0-r2,lr}
    ldr  r0,=RTC_BASE
    ldrb r1, [r0, #0] //seconds
.wait_second:
    ldrb r2, [r0, #0] //seconds
    cmp r2, r1
    beq .wait_second
    ldmfd sp!,{r0-r2,pc}



/********************************************************/
.dec_digit_to_ascii:
	add r0,r0,#0x30
	bx lr


.hex_digit_to_ascii:
       stmfd sp!,{r1-r2,lr} 
       ldr r1, =ascii
       ldrb r2, [r1, r0]
       mov r0, r2
       ldmfd sp!, {r1-r2, pc}
         
.ascii_digit_to_hex:
    stmfd sp!,{r1-r2,lr}
    sub r0,r0, #0x30
    cmp r0, #0x9
    ble fim_ascii_digit_to_hex
    sub r0,r0,#0x27
    
fim_ascii_digit_to_hex:
    ldmfd sp!, {r1-r2, pc}
/********************************************************/
/********************************************************
Converte int (de de 0 a 99) to ascii
********************************************************/
.int_to_ascii:
    stmfd sp!,{r0-r2,lr}
    mov r1, #10
    bl div
    cmp r0,#0x0
    beq r
    add r0, r0, #0x30
    bl .uart_putc
r:  add r0, r2, #0x30
    bl .uart_putc
    ldmfd sp!, {r0-r2, pc}
/********************************************************/
/********************************************************
Converte HEX para ASCCI
********************************************************/
.hex_to_ascii:
    stmfd sp!,{r0-r3,lr}
    mov r1, r0

    mov r0, #0
    mov r3, #28
    ldr r2, =ascii

ascii_loop:
    mov r0, r1, LSR r3
    and r0, r0, #0x0f
    ldrb r0, [r2, r0]
    
    bl .uart_putc
    subs r3, r3, #4
    bne ascii_loop
    mov r0, r1
    and r0, r0, #0x0f 
    ldrb r0, [r2, r0]
    bl .uart_putc
    
    ldmfd sp!,{r0-r3,pc}

/********************************************************
Converte HEX para ASCCI
********************************************************/
.hex_to_ascii_number:
    stmfd sp!,{r0-r3,lr}
    mov r1, r0

    mov r0, #0
    mov r3, #28
    ldr r2, =ascii

ascii_loop_2:   
    mov r0, r1, LSR r3
    and r0, r0, #0x0f
    ldrb r0, [r2, r0]
    sub r3, r3, #4
    cmp r0,#'F'
    bne ascii_loop_2

ascii_loop_1:
    mov r0, r1, LSR r3
    and r0, r0, #0x0f
    ldrb r0, [r2, r0]
    cmp r0,#'D'
    beq negative_print
    bl .uart_putc
    subs r3, r3, #4
    bne ascii_loop_1
    mov r0, r1
    and r0, r0, #0x0f 
    ldrb r0, [r2, r0]
    bl .uart_putc
    b end_ascii_loop
    
negative_print:
    mov r0,#0x2d
    bl .uart_putc
    subs r3, r3, #4
    bne ascii_loop_1
    
end_ascii_loop:
    ldmfd sp!,{r0-r3,pc}
/********************************************************/

/********************************************************
 *Converte ASCII para Decimal
 * R0 - String para ser transforma em hexa
 * R1 - quantidade de bytes a serem convertidos
 
 * 12345678 = 1*10⁷ + 2*10*6 + ... 7*10¹ + 8*10⁰
 * no buffer:
 * 0x00000000 - 0x34333231
 * 0x00000004 - 0x38373635
 * r2 = 0x00000000 -> [r2] = 0x31 , [r2,#0x1] = 0x32 ... [r2,#0x7] = 0x38
*********************************************************/
.ascii_to_dec:
    stmfd sp!, {r0-r5,lr}
    mov r2, r0
    mov r3, #0x0
    mov r4, #0x1
    mov r5, #0x10

    sub r1, r1, #1
loop_ascii_to_dec:
    ldrb r0,[r2,r1]
    cmp r0,#0x2d
    beq negative_case
    cmp r0,#0x30
    blt .not_number
    cmp r0,#0x39
    bgt .not_number
    bl .ascii_digit_to_hex
    mul r0,r4,r0
    mul r4,r5,r4
    add r3,r3,r0
    subs r1, r1, #1
    blt fim_loop_ascii_to_dec
    b loop_ascii_to_dec

fim_loop_ascii_to_dec:
    mov r0,#0xf
    mul r0,r4,r0
    mul r4,r5,r4
    add r3,r3,r0
    ldr r0,=_aux
    str r3, [r0]
    ldmfd sp!, {r0-r5,pc}

negative_case:
    mov r0,#0xd
    mul r0,r4,r0
    mul r4,r5,r4
    add r3,r3,r0
    mov r0,#0xf
    mul r0,r4,r0
    mul r4,r5,r4
    add r3,r3,r0
    ldr r0,=_aux
    str r3,[r0]
    ldmfd sp!, {r0-r5,pc}
/********************************************************/

/********************************************************
 *Converte ASCII para Hexadecimal
 * R0 - String para ser transforma em hexa
 * R1 - quantidade de bytes a serem convertidos
 
 * 12345678 = 1*16⁷ + 2*16*6 + ... 7*16¹ + 8*16⁰
 * no buffer:
 * 0x00000000 - 0x34333231
 * 0x00000004 - 0x38373635
 * r2 = 0x00000000 -> [r2] = 0x31 , [r2,#0x1] = 0x32 ... [r2,#0x7] = 0x38
*********************************************************/
.ascii_to_hex:
    stmfd sp!, {r0-r5,lr}
    mov r2, r0
    mov r3, #0x0
    mov r4, #0x1
    mov r5, #0x10

    sub r1, r1, #1
loop_ascii_to_hex:
    ldrb r0,[r2,r1]
    bl .ascii_digit_to_hex
    mul r0,r4,r0
    mul r4,r5,r4
    add r3,r3,r0
    subs r1, r1, #1
    blt fim_loop_ascii_to_hex
    b loop_ascii_to_hex

fim_loop_ascii_to_hex:
    ldr r0, =_aux
    str r3, [r0]
    ldmfd sp!, {r0-r5,pc}
/********************************************************/

/********************************************************/
// Calcula o checksum de uma região
//RO - Ponteiro para mem1
//R1 - quantidade de bytes
//Retorno
// R0: Soma dos bytes (32 bits)
/********************************************************/
check_sum:
    stmfd sp!,{r1-r3,lr}
    
    mov r2, r0
    mov r0, #0

 0: cmp r1,#0
    beq 1f
    ldrb r3, [r2], #1
    add r0,r0,r3
    sub r1,r1,#1
    b 0b
1:    
    ldmfd sp!,{r1-r3,pc}
/********************************************************/

/********************************************************/
// Compara o checksum de duas regiões de memória
//RO - Ponteiro para mem1
//R1 - ponteiro para mem2
//R2 - quantidade de bytes
//Retorno
//R0 = 0 -> checksums iguais
//R0 != 0 -> checksums diferentes
/********************************************************/
.memcmp_chksum:
	stmfd sp!,{r1-r4,lr}

	mov r4, r1
	
	mov r1, r2
	bl check_sum
	
	mov r3, r0 //checksum da mem1
	
	mov r0, r4
	bl check_sum //checksum da mem2
	
	sub r0, r3,r0
    
   	ldmfd sp!,{r1-r4,pc}
/********************************************************/

/********************************************************/
// Compara o conteúdo de duas regiões de memória
//RO - Ponteiro para mem1
//R1 - ponteiro para mem2
//R2 - quantidade de bytes
//Retorno
//R0 = 0 -> conteudos iguais
//R0 != 0 -> conteudos diferentes
/********************************************************/
.memcmp:
    stmfd sp!,{r1-r6,lr}

    mov r3, r0
    mov r4, r1 
    mov r0, r2
 0: cmp r2,#0
    beq 1f
    ldrb r5, [r3], #1
    ldrb r6, [r4], #1
   
    cmp r5, r6
    bne 1f
	sub r0,r0,#1
    sub r2,r2,#1
    b 0b
1:    
   ldmfd sp!,{r1-r6,pc}
/********************************************************/

/********************************************************/
// Compara duas strings
//RO - Ponteiro para str1
//R1 - ponteiro para str2
//Retorno
//R0 = 0 -> str1 iguais
//R0 != 0 -> str2 diferentes
/********************************************************/
.str_cmp:
    stmfd sp!,{r1-r3,lr}
    
    mov r2,r0
    mov r3,r1
    
loop_str_cmp:    
    ldrb r0,[r2],#0x1
    ldrb r1,[r3],#0x1
    
    cmp r0,#0x0
    beq end_str_1
    cmp r1,#0x0
    beq end_str_2
    cmp r0,r1
    bne str_diferent
    b loop_str_cmp

end_str_1:
    mov r0,#0x61
    and r0,r0,#0xff
l1: cmp r1,r0
    beq str_diferent
    add r0,r0,#0x1
    cmp r0,#0x7b
    ble l1
    mov r0,#0x30
    and r0,r0,#0xff
n1: cmp r1,r0
    beq str_diferent
    add r0,r0,#0x1
    cmp r0,#0x39
    ble n1

    beq str_equal
    
end_str_2:
    mov r1,#0x61
    and r1,r1,#0xff
l2: cmp r0,r1
    beq str_diferent
    add r1,r1,#0x1
    cmp r1,#0x7b
    ble l2
    mov r1,#0x30
    and r1,r1,#0xff
n2: cmp r0,r1
    beq str_diferent
    add r1,r1,#0x1
    cmp r1,#0x39
    ble n2

str_equal:
    mov r0,#0x0
    ldmfd sp!,{r1-r3,pc}

str_diferent:
    ldr r0,=_buffer
    ldmfd sp!,{r1-r3,pc}
/********************************************************/

/********************************************************
Imprime uma string até o '\0'
// R0 -> Endereço da string
/********************************************************/
.print_string:
    stmfd sp!,{r0-r2,lr}
    mov r1, r0
.print:
    ldrb r0,[r1],#1
    and r0, r0, #0xff
    cmp r0, #0
    beq .end_print
    bl .uart_putc
    b .print
    
.end_print:
    ldmfd sp!,{r0-r2,pc}
/********************************************************/



/********************************************************
Imprime n caracteres de uma string
// R0 -> Endereço da string R1-> Número de caracteres
/********************************************************/
.print_nstring:
    stmfd sp!,{r0-r2,lr}
    mov r2, r0
.print_n:
    ldrb r0,[r2],#1
    bl .uart_putc
    subs r1, r1, #1
    beq .end_print
    b .print_n
    
.end_print_n:
    ldmfd sp!,{r0-r2,pc}
    
/********************************************************/




