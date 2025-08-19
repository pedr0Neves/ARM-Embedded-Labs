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
    
    ldr r0, =_buffer_comand_count
    ldr r1, =#0x0
    str r1, [r0]
    
    ldr r0,=_pointer_buffer_comand
    ldr r1,=#0x0
    str r1,[r0]
    
    /* Load context */	
    ldmfd sp!,{r0-r1,pc}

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

/*********************************************************
UART0 isr
*********************************************************/
.uart_isr:
    stmfd sp!, {r0-r2, lr}
    
    bl .uart_getc
    
    cmp r0, #0x41
    //beq .set_up_handle
    
    cmp r0, #0x42
    //beq .set_down_handle
    
    bl .uart_putc
    
    bic r0, #0xffffff00
    cmp r0, #'\r'
    beq .uart_handle
    
    cmp r0, #0x08
    beq .backspace_handle
    
    cmp r0, #0x09
    //beq .tab_handle

not_up_and_down:    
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
    cmp r1,#0x2
    ble fim
    sub r1,r1,#0x1
    str r1, [r2]
    
    mov r0,#0x20
    bl .uart_putc
    
    mov r0,#0x8
    bl .uart_putc
    b fim
/********************************************************/

/*********************************************************
seta para cima handle
*********************************************************/
.set_up_handle:
    stmfd sp!, {r0-r5}
    
   /* nessa parte temos a verificação se   *
    * estamos tratando uma seta para cima  *
    * visto que ela é vista como 1b5b41 na *
    * memoria                              */
    ldr r2,=_buffer
    ldr r3,=_buffer_count
    ldr r1,[r3]
    sub r1,r1,#0x1
    ldrb r0,[r2,r1]
    cmp r0,#0x5b
    bne not_up
    sub r1,r1,#0x01
    ldrb r0,[r2,r1]
    cmp r0,#0x1b
    bne not_up
    str r1,[r3]
    
   /* nesse caso verificamos se o              *
    * valores da quantidade de bytes no buffer *
    * de comandos e a quantidade de bytes ja   *
    * usadas pela a verificação são iguais     */
    ldr r0,=_pointer_buffer_comand
    ldr r1,[r0]
    cmp r1,#0x0
    beq fim
    
    /* vamos achar o começo da ultima comando
     * atraves do pointer_buffer_comand*/
    ldr r0,=_pointer_buffer_comand
    ldr r1,=_buffer_comand
    ldr r2,[r0]
    add r1,r1,r2
    mov r2, #0x0
    sub r1,r1,#0x0
loop_alguma_coisa:
    add r2,r2,#0x1
    sub r1,r1,#0x1
    ldrb r3,[r1]
    cmp r3,#0x0
    bne loop_alguma_coisa
    sub r2,r2,#0x1
    add r1,r1,#0x1
    ldr r0, =_pointer_buffer_comand
    str r1,[r0]
    
    mov r3,#0x0
    ldr r0, =_buffer_count
    str r3, [r0] 
loop_qualquer_coisa_2:
    ldrb r0,[r1]
    bl .add_buffer_normal
    add r1,r1,#0x1
    add r3,r3,#0x1
    cmp r2,r3
    bne loop_qualquer_coisa_2
    
    ldr r0,=_buffer
    mov r1,#0x20
    bl .memory_dump
    
    /*
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    */
    
    ldr r0, =backspace
    mov r1, #32
    bl .print_nstring
    
    ldr r0,='\r'
    bl .uart_putc
    
    ldr r0, =prompt
    mov r1, #2
    bl .print_nstring
    ldr r0, =_buffer
    ldr r2, =_buffer_count
    ldr r1, [r2]
    bl .print_nstring
    
    b fim
    
not_up:
    ldmfd sp!, {r0-r5}
    b not_up_and_down
    
.add_buffer_normal:
    stmfd sp!,{r0-r2,lr}
    ldr r2, =_buffer_count
    ldr r1, [r2]
    ldr r2, =_buffer
    strb r0,[r2,r1]
    add r1, r1, #1
    ldr r2, =_buffer_count
    str r1, [r2]
    ldmfd sp!,{r0-r2,pc}
    
/*********************************************************
UART0 handle
*********************************************************/
.uart_handle:
    
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    
    ldr r3,=_buffer
erase_space:
    ldr r2,=_buffer_count
    ldr r1,[r2]
    sub r1,r1,#0x1
    ldrb r0,[r3,r1]
    and r0,r0, #0xff
    cmp r0,#0x20
    bne end_erase_space
    str r1,[r2]
    b erase_space
end_erase_space:
       
    mov r0,#0x0
    ldr r2, =_buffer_count
    ldr r1, [r2]
    ldr r2, =_buffer
    strb r0,[r2,r1]
    add r1, r1, #1
    ldr r2, =_buffer_count
    str r1, [r2]
    
    /*
    ldr r0,=_buffer
    mov r1,#0x20
    bl .memory_dump
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    */
    
    bl .add_buffer_comand
    
    ldr r0, =_read_flag
    ldr r1, =#0x1
    strb r1, [r0]
    
    b fim
/********************************************************/

.add_buffer_comand:
    stmfd sp!, {r0-r4,lr}
    
    // colocar o conteudo do buffer no final do buffer
    // de comandos
    ldr r1,=_buffer_comand_count
    ldr r0,[r1]
    ldr r1,=_buffer_comand
    add r1,r1,r0
    ldr r0,=_buffer_count
    ldr r2,[r0]
    ldr r0,=_buffer
    mov r3,#0x0
buffer_comand_loop:
    ldrb r4,[r0,r3]
    strb r4,[r1,r3]
    add r3,r3,#0x1
    cmp r3,r2
    bne buffer_comand_loop
    
    // atualizar o tamanho da buffer de comando
    ldr r2,=_buffer_comand_count
    ldr r0,[r2]
    add r0,r0,r3
    str r0,[r2]
    
    // atualizar o ponteiro para a maior posição
    // do buffer de comando
    ldr r1,=_pointer_buffer_comand
    str r0,[r1]
    
    ldmfd sp!, {r0-r4,pc}

/* BSS Section */
.section .bss
.align 4

_buffer_comand: .fill 256
_buffer_comand_count: .fill 8
_pointer_buffer_comand: .fill 8
_used_comand: .fill 32
_flag_tab: .fill 8



