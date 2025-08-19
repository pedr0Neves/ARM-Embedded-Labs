/* Global Symbols */
.global .disable_wdt
.global .enable_wdt
.global .set_wtd_10s
.type .disable_wdt, %function
.type .enable_wdt, %function
.type .set_wtd_10s, %function


/* Registradores */
.equ WDT_BASE, 0x44E35000


/* Text Section */
.section .text,"ax"
         .code 32
         .align 4
         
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
    
.enable_wdt:
    /* TRM 20.4.3.8 */
    stmfd sp!,{r0-r1,lr}
    ldr r0, =WDT_BASE
    
    ldr r1, =0xBBBB
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldr r1, =0x4444
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldmfd sp!,{r0-r1,pc}
    
.set_wtd_10s:
    stmfd sp!,{r0-r1,lr}
    ldr r0, =WDT_BASE
    
    ldr r1, =#0xfffc567f
    str r1, [r0,#0x28]
    
    ldmfd sp!,{r0-r1,pc}
    
.reset_soft:
    stmfd sp!,{r0-r1,lr}
    
    ldr r0, =WDT_BASE
    
    ldr r1, =#(1<<0)
    str r1, [r0,#0x1c]
    
    ldr r1, =#(1<<1)
    str r1, [r0,#0x1c]
    
    ldr r1, [r0,#0x24]
    and r1, r1, #0xffffffe3
    str r1, [r0,#0x24]
    
    ldr r1, =#(1<<5)
    str r1, [r0,#0x24]
    
    ldr r1, =#0xffffffff
    str r1, [r0,#0x28]
    
    ldr r1, =#0xffffffbe
    str r1, [r0,#0x44]
    
    ldr r1, =0xBBBB
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldr r1, =0x4444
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






















