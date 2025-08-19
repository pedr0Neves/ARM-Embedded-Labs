/* Global Symbols */
.global .main_loop
.global INTC_BASE
.global INTC_ILR
.global CRLF
.global dump_separator
.global hex_prefix
.global ascii
.global backspace
.global prompt
.global comand_end
.global hello

/* Global Variable */
.global _vector_table
.global _buffer
.global _buffer_count
.global _read_flag
.global _aux
.global _hour
.global _min
.global _sec
.global _start
.global _comands
.global _cp15

/* Global Functions */
.type .main_loop, %function


/* Registers */
.equ INTC_BASE, 0x48200000
.equ INTC_ILR,  0x48200100


/* General Definitions */
.equ BUFFER_SIZE, 32

/* CPSR */
.equ CPSR_I,   0x80
.equ CPSR_F,   0x40
.equ CPSR_IRQ, 0x12
.equ CPSR_USR, 0x10
.equ CPSR_FIQ, 0x11
.equ CPSR_SVC, 0x13
.equ CPSR_ABT, 0x17
.equ CPSR_UND, 0x1B
.equ CPSR_SYS, 0x1F


//.equ VECTOR_BASE, 0x4030CE20
.equ VECTOR_BASE, 0x4030CE00 // Vector Base on BBB
//.equ VECTOR_BASE, 0x4030FC00


/*******************************
Stack
/*******************************/
.set StackModeSize,  0x100

.equ StackUSR, (_stack_end - 0*StackModeSize)
.equ StackFIQ, (_stack_end - 1*StackModeSize)
.equ StackIRQ, (_stack_end - 2*StackModeSize)
.equ StackSVC, (_stack_end - 3*StackModeSize)
.equ StackABT, (_stack_end - 4*StackModeSize)
.equ StackUND, (_stack_end - 5*StackModeSize)
.equ StackSYS, (_stack_end - 6*StackModeSize)

.section .text,"ax"
         .code 32
         .align 4

/********************************************************/
/* Vector table */
/********************************************************/
_vector_table:
    ldr   pc, _reset     /* reset - _start           */
    ldr   pc, _undf      /* undefined - _undf        */
    ldr   pc, _swi       /* SWI - _swi               */
    ldr   pc, _pabt      /* program abort - _pabt    */
    ldr   pc, _dabt      /* data abort - _dabt       */
    nop                  /* reserved                 */
    ldr   pc, _irq       /* IRQ - read the VIC       */
    ldr   pc, _fiq       /* FIQ - _fiq               */

_reset: .word _start
_undf:  .word 0x4030CE24 /* undefined               */
_swi:   .word 0x4030CE28 /* SWI                     */
_pabt:  .word 0x4030CE2C /* program abort           */
_dabt:  .word 0x4030CE30 /* data abort              */
         nop
_irq:   .word 0x4030CE38  /* IRQ                     */
_fiq:   .word 0x4030CE3C  /* FIQ                     */

/********************************************************/
/* Startup Code */
/********************************************************/
_start:
    
    /* Configure CP15 */
    bl .cp15_configure
         
    /* init */
    mrs r0, cpsr
    bic r0, r0, #0x1F            // clear mode bits
    orr r0, r0, #CPSR_SVC        // set SVC mode
    orr r0, r0, #(CPSR_F | CPSR_I)        // disable FIQ and IRQ
    msr cpsr, r0


   /* Stack setup */
   mov r0, #(CPSR_I | CPSR_F) | CPSR_SVC
   msr cpsr_c, r0
   ldr sp,=StackSVC
  
   mov r0, #(CPSR_I | CPSR_F) | CPSR_IRQ
   msr cpsr_c, r0
   ldr sp,=StackIRQ

   mov r0, #(CPSR_I | CPSR_F) | CPSR_FIQ
   msr cpsr_c, r0
   ldr sp,=StackFIQ

   mov r0, #(CPSR_I | CPSR_F) | CPSR_UND
   msr cpsr_c, r0
   ldr sp,=StackUND

   mov r0, #(CPSR_I | CPSR_F) | CPSR_ABT
   msr cpsr_c, r0
   ldr sp,=StackABT

   mov r0, #(CPSR_I | CPSR_F) | CPSR_SYS
   msr cpsr_c, r0
   ldr sp,=StackSYS

//   mov r0, #(CPSR_I | CPSR_F) | CPSR_USR
   mov r0, # CPSR_USR
   msr cpsr_c, r0
   ldr sp,=StackUSR

         
    /* Exceptions Setup */
    ldr r0, =_irq
    ldr r1, =.irq_handler
    str r1, [r0]
    
    ldr r0, =_swi
    ldr r1, =.swi_handler
    str r1, [r0]
      
    /* Hardware setup */
    bl .gpio_setup
    bl .disable_wdt
    bl .uart_setup
    bl .rtc_setup
    
    /* Enable global irq */
    mrs r0, cpsr
    and r0, r0, #~(CPSR_I)
    msr cpsr, r0
    
    
/********************************************************/
/* Main Code */
/********************************************************/
.main:
    
    /* Print Hello World */
    ldr r0, =hello
    bl .print_string
    
    ldr r0, =_read_flag
    mov r1, #0x0
    str r1, [r0]

.main_loop:
    ldr r0, =prompt
    bl .print_string

loop:   
    ldr r0, =_read_flag
    ldrb r1, [r0]
    cmp r1, #0x0
    beq loop
    
    ldr r0, =_buffer
    ldr r1, =hello_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .hello_routine
    
    ldr r0, =_buffer
    ldr r1, =blink_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .blink_routine
    
    ldr r0, =_buffer
    ldr r1, =led_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .led_routine
    
    ldr r0, =_buffer
    ldr r1, =time_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .time_routine
    
    ldr r0, =_buffer
    ldr r1, =set_time_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .set_time_routine
    
    ldr r0, =_buffer
    ldr r1, =cache_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .cache_routine
    
    ldr r0, =_buffer
    ldr r1, =goto_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .goto_handle
    
    ldr r0, =_buffer
    ldr r1, =contar_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .count_routine
    
    ldr r0, =_buffer
    ldr r1, =memory_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .memory_routine
    
    ldr r0, =_buffer
    ldr r1, =reset_comand
    bl .str_cmp
    cmp r0, #0x0
    beq .reset_routine
    
    ldr r0, =comand_not_found
    bl .print_string
    ldr r0,=CRLF
    mov r1, #2
    bl .print_nstring

comand_end:
    ldr r1, =#0x0
    ldr r0, =_buffer_count
    strb r1, [r0]
    
    ldr r0, =_read_flag
    mov r1, #0x0
    strb r1, [r0]
    
    b .main_loop    

/********************************************************/

/********************************************************
IRQ Handler
********************************************************/
.irq_handler:
        stmfd sp!, {r0-r3, r11, lr}
        mrs r11, spsr
        
 	/* Interrupt Source */
	ldr r0,=INTC_BASE
	ldr r1, [r0, #0x40]
	
	/* if rtc interrupt */
	//and r1,r1, #0x7f
	//cmp r1, #75  /* TRM 6.3 Table 6-1*/

	//bleq .rtc_isr
	
	and r1,r1, #0x7f
	cmp r1, #72
	
	bleq .uart_isr


        /* new IRQ */
        ldr r0, =INTC_BASE 
        ldr r1, =0x1
        str r1, [r0, #0x48]

        /*Data Sync Barrier */
	dsb
        msr spsr, r11
        ldmfd sp!, {r0-r3, r11, pc}^



/********************************************************/

/********************************************************/
.fiq_handler:
   b .      
/********************************************************/
.undefined_handler:
   b .     
/********************************************************/
.swi_handler:
   
    stmfd           sp!,{r0-r12,lr} 
    ldr             r0,[lr,#-4]      
                                                             
    bic             r1,r0,#0xff000000   //SWI Number  
    
    ldr r0, =swi_msg
    bl .print_string
    
    mov r0, r1
    bl .hex_to_ascii
    
    ldr r0,=CRLF
    bl .print_string
    
    
    ldmfd           sp!, {r0-r12,pc}^     
   
   
/********************************************************/
.prefetch_abort_handler:
   b .      
/********************************************************/
.data_abort_handler:
   b .      
/********************************************************/



/* Read-Only Data Section */
.section .rodata
.align 4
_end:


hello:                   .asciz "Hello world!!!\n\r"
irq_mode_msg:            .asciz "IRQ Mode!\n\r"
fiq_mode_msg:            .asciz "FIQ Mode!\n\r"
prefetch_abort_msg:      .asciz "Prefetch Abort!\n\r"
data_abort_msg:          .asciz "Data Abort!\n\r"
undefined_exception_msg: .asciz "Undefined Exception!\n\r"
swi_msg:                 .asciz "Software Interrupt Number: \n\r"
ascii:                   .asciz "0123456789ABCDEF"
dash:                    .asciz "-------------------------\n\r"
backspace:		  .asciz "                                "
hex_prefix:              .asciz "0x"
CRLF:                    .asciz "\n\r"
dump_separator:          .asciz "  :  "
prompt:		  .asciz "$ "

/* erros */
comand_not_found:	  .asciz "comand not found"
invalid_led_mensage:	  .asciz "valor invalido, [1,15]"
set_timer_error_mensage: .asciz "modelo invalido\n\rmodelo aceito hh:mm:ss"
prefix_error_message:    .asciz "nao definido modelo hexa '0x'"

/* sub_comands */
led_on:		  .asciz "on"
led_off:		  .asciz "off"
/* comands */
hello_comand:		  .asciz "hello"
led_comand:		  .asciz "led"
blink_comand:		  .asciz "blink"
time_comand:		  .asciz "time"
set_time_comand:	  .asciz "set time"
cache_comand:		  .asciz "cache"
goto_comand:		  .asciz "goto"
reset_comand:		  .asciz "reset"
contar_comand:	  	  .asciz "contar"
memory_comand:	  	  .asciz "memory"


/* Data Section */
.section .data
.align 4

/* BSS Section */
.section .bss
.align 4

_buffer: .fill BUFFER_SIZE
_buffer_count: .fill 4
_read_flag: .fill 4
_aux: .fill 4
_hour: .fill 4
_min: .fill 4
_sec: .fill 4
_address: .fill 8
_cp15: .fill 8
























