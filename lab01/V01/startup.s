/* Clock */
.equ CM_PER_GPIO1_CLKCTRL, 0x44e000AC

/* Watch Dog Timer */
.equ WDT_BASE, 0x44E35000

/* GPIO */
.equ GPIO1_OE, 0x4804C134
.equ GPIO1_SETDATAOUT, 0x4804C194
.equ GPIO1_CLEARDATAOUT, 0x4804C190

/* Registers */
.equ INTC_BASE, 0x48200000
.equ INTC_ILR,  0x48200100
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
    bic r0, r0, #0x1F            // clear mode bits
    orr r0, r0, #CPSR_SVC        // set SVC mode
    orr r0, r0, #(CPSR_F | CPSR_I)        // disable FIQ and IRQ
    msr cpsr, r0


    bl .gpio_setup
    bl .disable_wdt
    
/* print hello world */
    adr r0, hello
    bl .print_string
    
    bl .build_hexa

.main_loop:
         
    /* logical 1 turns on the led, TRM 25.3.4.2.2.2 */
    bl .led_OFF
    bl .delay_1s

    bl .led_ON
    bl .delay_1s
    
   0:
    bl .uart_getc
    bl .uart_putc
    
    //salvar o byte no buffer
    ldrb r3,=buffer_count
    ldrb r2, [r3]
    ldr r1,=_buffer
    strb r0, [r1, r2]
    add r2, r2, #1
    strb r2, [r3]
    
    b 0b
    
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
UART0 PUTC (Default configuration)  
********************************************************/
.uart_putc:
    stmfd sp!,{r1-r2,lr}
    ldr     r1, =UART0_BASE

.wait_tx_fifo_empty:
    ldr r2, [r1, #0x14] 
    and r2, r2, #(1<<5)
    cmp r2, #0
    beq .wait_tx_fifo_empty

    strb    r0, [r1]
    ldmfd sp!,{r1-r2,pc}

/********************************************************
UART0 GETC (Default configuration)  
********************************************************/
.uart_getc:
    stmfd sp!,{r1-r2,lr}
    ldr     r1, =UART0_BASE

.wait_rx_fifo:
    ldr r2, [r1, #0x14] 
    and r2, r2, #(1<<0)
    cmp r2, #0
    beq .wait_rx_fifo

    ldrb    r0, [r1]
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
.build_hexa:
    stmfd sp!,{r0-r4,lr}
    ldr r1,=_start
    ldr r2,=_end

.loop_hexa:
    ldr r0,=hexa
    mov r4, #28
	
.distributiva:				
    ldr r3, [r1] 
    mov r3, r3, LSR r4 
    and r3, r3, #0xf 
    cmp r3, #0xa
    bge .case_letter
    add r3, #0x30			
       
.retorno:
    strb r3, [r0],#1
    sub r4, #4
    cmp r4, #0x0
    bge .distributiva
    adr r0, hexa
    bl .print_string
    add r1, #0x4
    cmp r2, r1
    bge .loop_hexa
    b .end_loop_hexa
    
.case_letter:
    add r3, #0x57
    b .retorno
    
.end_loop_hexa:
    ldmfd sp!,{r0-r4,pc}
/********************************************************/
    

hello:                   .asciz "Hello world!!!\n\r"
digite_numero:		  .asciz "Digite os números:\n\r"
irq_mode_msg:            .asciz "IRQ Mode!\n\r"
fiq_mode_msg:            .asciz "FIQ Mode!\n\r"
prefetch_abort_msg:      .asciz "Prefetch Abort!\n\r"
data_abort_msg:          .asciz "Data Abort!\n\r"
undefined_exception_msg: .asciz "Undefined Exception!\n\r"
swi_msg:                 .asciz "Software Interrupt Number: \n\r"
ascii:                   .asciz "0123456789ABCDEF"
dash:                    .asciz "-------------------------\n\r"
hex_prefix:              .asciz "0x"
CRLF:                    .asciz "\n\r"
dump_separator:          .asciz "  :  "


/* Data Section */
.section .data
.align 4

/* BSS Section */
.section .bss
.align 4

.equ BUFFER_SIZE, 16
_buffer: .fill BUFFER_SIZE
_buffer_count: .fill 4

_end:

 


















