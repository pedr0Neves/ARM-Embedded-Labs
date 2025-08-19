/* Global Symbols */
.global .memory_routine
.global .count_routine
.global .reset_routine
.global .goto_handle
.global .cache_routine
.global .set_time_routine
.global .time_routine
.global .led_routine
.global .blink_routine
.global .hello_routine

.type .memory_routine, %function
.type .count_routine, %function
.type .reset_routine, %function
.type .goto_handle, %function
.type .cache_routine, %function
.type .set_time_routine, %function
.type .time_routine, %function
.type .led_routine, %function
.type .blink_routine, %function
.type .hello_routine, %function

/* Text Section */
.section .text,"ax"
         .code 32
         .align 4

/*********************************************************
Routines
*********************************************************/
/*********************************************************
Hello code
*********************************************************/
.hello_routine:
    ldr r1,=_buffer_count
    ldr r0,[r1]
    cmp r0,#0x7
    bgt error_hello
       
    ldr r0, =hello
    bl .print_string
    b comand_end

error_hello:
    ldr r0,=error_arg
    bl .print_string
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    b comand_end
    
/*********************************************************
blink code
*********************************************************/  
.blink_routine:
    ldr r0,=_buffer
    add r0,r0,#0x6
    ldr r2,=_buffer_count
    ldr r1,[r2]
    sub r1,r1,#0x7
    bl .ascii_to_hex
    
    ldr r1,=_aux
    ldrb r0,[r1]
    
    mov r0,#0x0
    ldr r1,=_aux
    ldrb r0,[r1]

loop_blink:
    bl .led_ON
    bl .delay_1s
    bl .led_OFF
    bl .delay_1s
    sub r0, r0, #1
    cmp r0, #0x0
    ble comand_end
    b loop_blink
/********************************************************/

/*********************************************************
led code
*********************************************************/    
.led_routine:
    ldr r0,=_buffer
    add r0,r0,#0x4
    ldr r1,=led_on
    bl .str_cmp
    cmp r0,#0x0
    beq led_on_handle
    
    add r0,r0,#0x4
    ldr r1,=led_off
    bl .str_cmp
    cmp r0,#0x0
    beq led_off_handle
    
    add r0,r0,#0x4
    ldr r2,=_buffer_count
    ldr r1,[r2]
    sub r1,r1,#0x5
    bl .ascii_to_dec
    
    ldr r1,=_aux
    ldrb r0,[r1]
    cmp r0, #15
    bgt led_invalid_valor
    cmp r0, #0
    ble led_invalid_valor
    
    and r1, r0, #(1<<0)
    cmp r1, #0x0
    blne .led_ON
    and r1, r0, #(1<<1)
    cmp r1, #0x0
    blne .led_ON_2
    and r1, r0, #(1<<2)
    cmp r1, #0x0
    blne .led_ON_3
    and r1, r0, #(1<<3)
    cmp r1, #0x0
    blne .led_ON_4
    
    mov r0, #5
0:  bl .delay_1s
    subs r0, r0, #1
    bne 0b
    
    bl .led_OFF_all
    b comand_end
    
led_invalid_valor:
    ldr r0, =invalid_led_mensage
    bl .print_string
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    b comand_end
/********************************************************/

/*********************************************************
led on code
*********************************************************/
led_on_handle:

    bl .led_ON
    b comand_end
/********************************************************/

/*********************************************************
led off code
*********************************************************/    
led_off_handle:
    
    bl .led_OFF
    b comand_end
/********************************************************/

/*********************************************************
time off code
*********************************************************/    
.time_routine:
    
    bl .rtc_isr
    b comand_end
/********************************************************/

/*********************************************************
set time code
*********************************************************/    
.set_time_routine:
    mov r0,#0x0
    ldr r2, =_buffer
    ldrb r1, [r2,#0x9]
    sub r1,r1,#0x30
    mov r1,r1,LSL #4
    ldrb r0, [r2,#0xa]
    sub r0,r0,#0x30
    add r0,r0,r1
    ldr r1, =_hour
    strh r0,[r1]
    
    ldrb r1, [r2,#0xb]
    cmp r1, #0x3a
    bne set_time_error
    
    ldrb r1, [r2,#0xc]
    sub r1,r1,#0x30
    mov r1,r1,LSL #4
    ldrb r0, [r2,#0xd]
    sub r0,r0,#0x30
    add r0,r0,r1
    ldr r1, =_min
    strh r0, [r1]
    
    ldrb r1, [r2,#0xe]
    cmp r1, #0x3a
    bne set_time_error
    
    ldrb r1, [r2,#0xf]
    sub r1,r1,#0x30
    mov r1,r1,LSL #4
    ldrb r0, [r2,#0x10]
    sub r0,r0,#0x30
    add r0,r0,r1
    ldr r1, =_sec
    strh r0, [r1]
    
    bl .set_time
    b comand_end
    
set_time_error:
    ldr r0, =set_timer_error_mensage
    bl .print_string
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring
    b comand_end
/********************************************************/

/*********************************************************
cache code
*********************************************************/     
.cache_routine:
    /*
    ldr r0,=_cp15
    mov r1,#0x4
    bl .memory_dump
    */
    
    mrs r0, cpsr
    bic r0, r0, #0x1F            // clear mode bits
    orr r0, r0, #0x1f       // set SVC mode
    orr r0, r0, #(0x40 | 0x12)
    msr cpsr, r0
    mrc2 p15,#0,r1,c7,c5,#0
    
    ldr r0,=_cp15
    str r1,[r0]
    mov r1,#0x4
    bl .memory_dump
    
    /*
    mrs r0, cpsr
    bic r0, r0, #0x1F            // clear mode bits
    orr r0, r0, #0x13       // set SVC mode
    orr r0, r0, #(0x40 | 0x12)        // disable FIQ and IRQ
    msr cpsr, r0
    */
    
    b comand_end
/********************************************************/

/*********************************************************
goto code
*********************************************************/ 
.goto_handle:
    ldr r0,=_buffer
    add r0,r0,#0x5
    ldr r1,=hex_prefix
    mov r2,#0x2
    bl .memcmp
    cmp r0,#0x0
    bne prefix_error
   
    ldr r0,=_buffer
    add r0,r0,#0x7
    mov r1, #0x8
    bl .ascii_to_hex
   
    ldr r1, =#0x0
    ldr r0, =_buffer_count
    strb r1, [r0]
    
    ldr r0, =_read_flag
    mov r1, #0x0
    strb r1, [r0]
    
    ldr r1,=_aux
    ldr r2,[r1]
    bx r2
    b comand_end
   
prefix_error:
    ldr r0,=prefix_error_message
    bl .print_string
    ldr r0,=CRLF
    mov r1,#0x2
    bl .print_nstring
    b comand_end
/********************************************************/

/*********************************************************
reset code
*********************************************************/     
.reset_routine: 
    bl .reset_soft
    b comand_end
/********************************************************/

/*********************************************************
contar code
*********************************************************/     
.count_routine: 
    mov r2, #0x0
second_loop:
    and r1, r2, #(1<<0)
    cmp r1, #0x0
    blne .led_ON
    and r1, r2, #(1<<1)
    cmp r1, #0x0
    blne .led_ON_2
    and r1, r2, #(1<<2)
    cmp r1, #0x0
    blne .led_ON_3
    and r1, r2, #(1<<3)
    cmp r1, #0x0
    blne .led_ON_4
    
    mov r0, r2
    bl .int_to_ascii
    ldr r0,=CRLF
    mov r1,#0x2
    bl .print_nstring
    bl .delay
    
    bl .led_OFF_all
    add r2,r2,#1
    cmp r2, #0x10
    bne second_loop
    b comand_end
/********************************************************/

/*********************************************************
lst code
*********************************************************/
.memory_routine:
    ldr r0,=_start
    ldr r1,=_end
    sub r1,r1,r0
    bl .memory_dump
    b comand_end
/********************************************************/


/* Read-Only Data Section */
.section .rodata
.align 4
_end:

/* erros */
comand_not_found:	  .asciz "comand not found"
invalid_led_mensage:	  .asciz "valor invalido, [1,15]"
set_timer_error_mensage: .asciz "modelo invalido\n\rmodelo aceito hh:mm:ss"
prefix_error_message:    .asciz "nao definido modelo hexa '0x'"
error_arg:	  .asciz "muito argumentos"

/* sub_comands */
led_on:		  .asciz "on"
led_off:		  .asciz "off"





    
