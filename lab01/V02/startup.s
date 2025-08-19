/* Clock */
.equ CM_PER_GPIO1_CLKCTRL, 0x44e000AC

/* Watch Dog Timer */
.equ WDT_BASE, 0x44E35000

/* GPIO */
.equ GPIO1_OE, 0x4804C134
.equ GPIO1_SETDATAOUT, 0x4804C194
.equ GPIO1_CLEARDATAOUT, 0x4804C190

/* UART */
.equ UART0_BASE, 0x44E09000

/* CPSR */
.equ CPSR_I, 0x80
.equ CPSR_F, 0x40
.equ CPSR_IRQ, 0x12
.equ CPSR_USR, 0x10
.equ CPSR_FIQ, 0x11
.equ CPSR_SCV, 0x13
.equ CPSR_ABT, 0x17
.equ CPSR_UND, 0x1B
.equ CPSR_SYS, 0x1F

_start:
    /* init */
    mrs r0, cpsr
    bic r0, r0, #CPSR_SYS @ clear mode bits
    orr r0, r0, #CPSR_SCV @ set SVC mode
    orr r0, r0, #0xC0 @ disable FIQ and IRQ
    msr cpsr, r0


    bl .gpio_setup
    bl .disable_wdt
    
/* print hello world */
    adr r0, hello
    bl .print_string
    
    adr r0, hexa			// - como a notação em hexa do código contêm 8 bytes em cada linha, criei
    adr r1, _start			// a posição da primeira linha de código irá ser armazenado em r1
    adr r2, _end			// enquanto a posição da última linha de código ficará em r2
    
.loop:
    mov r4, #28			// - uma string com 8 caracteres, cada um suportanto 2 bytes, ou seja uma string com 
    					// capacidade de 16 bytes, portanto tem que transmutar o código em hexa de 8 para 16
    								
    bl .build_hexa
    add r1, #0x4			// - pula uma linha do código
    cmp r2, r1				// e verifica se está no final ou não
    bge loop

.main_loop:
    mov r2, #0x0
    
.second_loop:
// acender ou apagar o primeiro led
    and r3, r2, #0x1  			// compara o bit menos significativo de r2
    cmp r3, #0x0			
    blne .on_led01			// se o bit for 1, ele irá acende o led
    bl  .off_led01			// se não irá apagar o led
    
// acender ou apagar o segundo led
    and r3, r2, #(1<<1)
    cmp r3, #0x0			
    blne .on_led02			// se o bit for 2, ele irá acende o led
    bl .off_led02
    
// acender ou apagar o terceiro led
    and r3, r2, #(1<<2)
    cmp r3, #0x0			
    blne .on_led03			// se o bit for 3, ele irá acende o led
    bl  .off_led03
    
// acender ou apagar o quarto led
    and r3, r2, #(1<<3)
    cmp r3, #0x0			
    blne .on_led04			// se o bit for 4, ele irá acende o led
    bl  .off_led04
    
// imprime no terminal o número
    bl .print_number			// irá imprimir no terminal o número que está nos leds em decimal
    bl .delay
    
// somar mais 1 e comparar o código
    add r2, #1
    cmp r2, #0x10
    bne .second_loop
    b .main_loop
 
 
/********************************************************
		funcions in code 
********************************************************/    
.on_led01:
    ldr r0, =GPIO1_SETDATAOUT
    ldr r1, =(1<<21)
    str r1, [r0]
    add lr, #0x4
    bx lr

.on_led02:
    ldr r0, =GPIO1_SETDATAOUT
    ldr r1, =(1<<22)
    str r1, [r0]
    add lr, #0x4
    bx lr

.on_led03:
    ldr r0, =GPIO1_SETDATAOUT
    ldr r1, =(1<<23)
    str r1, [r0]
    add lr, #0x4
    bx lr

.on_led04:
    ldr r0, =GPIO1_SETDATAOUT
    ldr r1, =(1<<24)
    str r1, [r0]
    add lr, #0x4
    bx lr

.off_led01:
    ldr r0, =GPIO1_CLEARDATAOUT
    ldr r1, =(1<<21)
    str r1, [r0]
    bx lr

.off_led02:
    ldr r0, =GPIO1_CLEARDATAOUT
    ldr r1, =(1<<22)
    str r1, [r0]
    bx lr

.off_led03:
    ldr r0, =GPIO1_CLEARDATAOUT
    ldr r1, =(1<<23)
    str r1, [r0]
    bx lr

.off_led04:
    ldr r0, =GPIO1_CLEARDATAOUT
    ldr r1, =(1<<24)
    str r1, [r0]
    bx lr    

.delay:
    stmfd sp!,{r0-r1,lr}
    ldr r1, =0xfffffff
.wait:
    sub r1, r1, #0x1
    cmp r1, #0
    bne .wait
    ldmfd sp!,{r0-r1,pc}
    
/*******************************************************/

/********************************************************
  Registers (see TRM 20.4.4.1):
    WDT_BASE -> 0x44E35000
    WDT_WSPR -> 0x44E35048
    WDT_WWPS -> 0x44E35034
********************************************************/
.gpio_setup:
    /* set clock for GPIO1, TRM 8.1.12.1.31 */
    ldr r0, =CM_PER_GPIO1_CLKCTRL
    ldr r1, =0x40002
    str r1, [r0]

    /* set pin 21-24 for output, led USR0, TRM 25.3.4.3 */
    ldr r0, =GPIO1_OE
    ldr r1, [r0]
    bic r1, r1, #0x1E00000
    str r1, [r0]
    bx lr

/********************************************************
  WDT disable sequence (see TRM 20.4.3.8):
    1- Write XXXX AAAAh in WDT_WSPR.
    2- Poll for posted write to complete using WDT_WWPS.W_PEND_WSPR. (bit 4)
    3- Write XXXX 5555h in WDT_WSPR.
    4- Poll for posted write to complete using WDT_WWPS.W_PEND_WSPR. (bit 4)
    
  Registers (see TRM 20.4.4.1):
    WDT_BASE -> 0x44E35000
    WDT_WSPR -> 0x44E35048
    WDT_WWPS -> 0x44E35034
********************************************************/
.disable_wdt: 
    /* TRM 20.4.3.8 */
    stmfd sp!,{r0-r1,lr}
    ldr r0, =WDT_BASE
    
    ldr r1, =0xAAAA
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldr r1, =0x5555
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldmfd sp!,{r0-r1,pc}

.poll_wdt_write:
    ldr r1, [r0, #0x34]
    and r1, r1, #(1<<4)
    cmp r1, #0
    bne .poll_wdt_write
    bx lr
/********************************************************/

/********************************************************
UART0 PUTC (Default Configuration)
*********************************************************/
.uart_putc:
    stmfd sp!,{r1-r2,lr}
    ldr r1, =UART0_BASE
    
.wait_tx_fifo_empty:
    ldr r2, [r1, #0x14]
    and r2, r2, #(1<<5)
    cmp r2, #0
    beq .wait_tx_fifo_empty
    
    strb r0, [r1]
    ldmfd sp!,{r1-r2,pc}
/********************************************************/

/********************************************************
Imprime uma string até o '\0'
R0 -> endereço da string
********************************************************/
.print_string:
    stmfd sp!,{r0-r2,lr}
    mov r1,r0
    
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

/*********************************************************
Imprime os valores de 0 a 15 no terminal
r2-> valor a ser impresso no terminal
*********************************************************/
.print_number:
    stmfd sp!,{r0-r3,lr}
    mov r1, #0x0
    
.comeback:
    cmp r2, #0xA
    bge .div
    b .end_print_number
    
.div:
    sub r2, #0xA
    add r1, #0x1
    b .comeback
    
.end_print_number:
    adr r0, number
    add r1, #0x30
    add r2, #0x30
    strb r1, [r0],#1
    strb r2, [r0]
    adr r0, number
    bl .print_string
    ldmfd sp!,{r0-r3,pc}

    
/********************************************************/


/********************************************************
Building a hexa code in terminal
*********************************************************/
.case_letter:
    add r3, #0x57			// - transforma o número em hexa {a-f} para um char
    b .retorno

.case_number:
    add r3, #0x30			// - transforma o número em hexa {0-9} para uma char
    b .retorno  

.build_hexa:
    stmfd sp!,{r0-r4,lr}
    
.distributiva:				// - criei uma função no qual irá fazer a conversão do número em hexa para uma string
    ldr r3, [r1]			// carrega a instrução de r1 em r3
    mov r3, r3, LSR r4			// - aqui irá fazer uma rotação lógica a direita uam quantidade x de vezes, sendo esse x
    					// a diferença de bytes da posição que eu quero até o primeiro byte, isso vezes 4
    and r3, r3, #0xf			// - aqui irá se certificar que só o primeiro byte irá estar em r3
    cmp r3, #0xa
    bge .case_letter
    b .retorno			        
    
.retorno:
    strb r3, [r0],#1			// - atualiza a posiçaõ e pula para a próxima na string em r0
    sub r4, #4
    cmp r4, #0x0
    bge .distributiva
    adr r0, hexa			// - retorna para a posição inicial da string hexa
    bl .print_string
    ldmfd sp!,{r0-r4,pc}
    
/********************************************************/
    


hello: .asciz "Hello World\n\r" 	// é comparavel a const char hello[] = "Hello World\n\r"
number: .asciz "00\n\r"
hexa: .asciz "00000000\n\r"

_end:

 


















