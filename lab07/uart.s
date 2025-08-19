/* Global Symbols */
.global .uart_setup
.global .uart_putc
.global .uart_getc
.global .uart_isr
.type .uart_setup, %function
.type .uart_getc, %function
.type .uart_putc, %function
.type .uart_isr, %function


/* Registradores */
.equ UART0_BASE, 0x44E09000

/* Text Section */
.section .text,"ax"
         .code 32
         .align 4

/********************************************************
RTC SETUP 
********************************************************/
.uart_setup:

    /* Save context */	
    stmfd sp!,{r0-r1,lr}
    /*  
.wait_tx_fifoe_empty:
    ldr r1, [r0, #0x14] 
    and r1, r1, #(1<<0)
    cmp r1, #0
    beq .wait_tx_fifoe_empty
    */

    /*  Enable UART0 */
    ldr r0, =UART0_BASE
    ldr r1, =#(1<<0)
    strb r1, [r0,#0x4]
   
    /* UART0 Interrupt configured as IRQ Priority 0 */
    //UART0 Interrupt number 72
    ldr r0, =INTC_ILR
    ldr r1, =#0    
    strb r1, [r0, #72]
    /* Interrupt mask */
    ldr r0, =INTC_BASE
    ldr r1, =#(1<<8)    
    str r1, [r0, #0xc8] //(72 --> Bit 8 do 3º registrador (MIR CLEAR2))

    ldr r0, =_buffer_count
    ldr r1, =#0x0
    str r1, [r0]
    
    /* Load context */	
    ldmfd sp!,{r0-r1,pc}

/********************************************************/
         
/********************************************************
UART0 PUTC (Default configuration)  
********************************************************/
.global _putc
.type _putc,%function
_putc:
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

/*********************************************************
UART0 isr
*********************************************************/
.uart_isr:
    stmfd sp!, {r0-r2, lr}
    
    bl .uart_getc
    bl .uart_putc
    
    bic r0, #0xffffff00
    cmp r0, #'\r'
    beq .uart_handle
    
    cmp r0, #0x08
    beq .backspace_handle
 
    ldr r2, =_buffer_count
    ldr r1, [r2]
    bic r1, #0xffffff00
    ldr r2, =_buffer
    strb r0,[r2,r1]
    add r1, r1, #1
    ldr r2, =_buffer_count
    str r1, [r2]
    
fim:
    ldmfd sp!, {r0-r2, pc}
/********************************************************/

/*********************************************************
backspace handle
*********************************************************/
.backspace_handle:
    ldr r2, =_buffer_count
    ldr r1, [r2]
    sub r1,r1,#0x1
    str r1, [r2]
    
    mov r0,#0x20
    bl .uart_putc
    
    mov r0,#0x8
    bl .uart_putc
    b fim
/********************************************************/
    
/*********************************************************
UART0 handle
*********************************************************/
.uart_handle:
    
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    
    ldr r0, =_read_flag
    ldr r1, =#0x1
    strb r1, [r0]
    
    b fim
/********************************************************/




