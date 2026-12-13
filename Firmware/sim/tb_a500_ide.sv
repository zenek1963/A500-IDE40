`timescale 1ns/1ps
module tb_a500_ide;
    reg clk=0, reset_n=1, as_n=1, uds_n=1, lds_n=1, rw=1, intrq=0, iordy=1;
    reg [23:0] address=0;
    reg [15:0] write_data=0, drive_data=0;
    wire ac,ov,irq,lo,hi,st,s7,rd,wr,cs0,cs1;
    integer halfperiod=70;
    always #(halfperiod) clk=!clk;
    a500_ide dut(.CLK7(clk),.nRESET(reset_n),.nAS(as_n),.nUDS(uds_n),.nLDS(lds_n),.RW(rw),.D15(write_data[15]),
        .A23(address[23]),.A22(address[22]),.A21(address[21]),.A20(address[20]),.A19(address[19]),.A18(address[18]),
        .A17(address[17]),.A16(address[16]),.A15(address[15]),.A14(address[14]),.A13(address[13]),.A12(address[12]),
        .A4(address[4]),.A1(address[1]),.ATA_INTRQ(intrq),.ATA_IORDY(iordy),.nOVR_CTL(ov),.nDTACK_CTL(ac),
        .nINT2_CTL(irq),.nDDLO_OE(lo),.nDDHI_OE(hi),.nSTAT_OE(st),.STAT7(s7),
        .nDIOR_DRV(rd),.nDIOW_DRV(wr),.nCS0_DRV(cs0),.nCS1_DRV(cs1));

    // The PCB has no data register in the CPLD. Model both '245s and U4,
    // a drive having valid read data only while DIOR is asserted.
    wire [15:0] ata_bus;
    wire [15:0] cpu_bus;
    assign ata_bus = !rd && rw ? drive_data : 16'hzzzz;
    assign ata_bus[7:0]  = !rw && !lo ? write_data[15:8] : 8'hzz;
    assign ata_bus[15:8] = !rw && !hi ? write_data[7:0]  : 8'hzz;
    assign cpu_bus[15:8] = !st ? {s7,7'b0} : (!lo && rw ? ata_bus[7:0] : 8'hzz);
    assign cpu_bus[7:0] = !hi && rw ? ata_bus[15:8] : 8'hzz;
    reg [15:0] captured, readback;
    reg [2:0] disk_reg;
    integer reads=0, writes=0, checks=0, delay_phase=8;
    time select_time, last_strobe, start_strobe, write_end;
    reg active_timing=0, check_hold=0, control_seen;
    task check(input logic condition, input string msg);
      begin checks=checks+1; if (condition !== 1'b1) $fatal(1,"%0t: %s (%h)",$time,msg,address); end
    endtask
    always @(negedge cs0 or negedge cs1) if(reset_n) select_time=$time;
    always @(negedge rd or negedge wr) if(reset_n) begin
        #0;
        check((!cs0)^(!cs1),"one selected ATA block");
        check(rd^wr,"PIO strobes mutually exclusive");
        check($time-select_time>=70,"t1 address/select setup");
        if(last_strobe>0) check($time-last_strobe>=600,"t0 cycle time");
        last_strobe=$time;start_strobe=$time;active_timing=1;
        disk_reg=address[4:2]; control_seen=!cs1;
        if(!rd) reads=reads+1;
    end
    always @(posedge wr) if(active_timing && reset_n && rw==0) begin
        check($time-start_strobe>=290,"write pulse width"); captured=ata_bus;
        write_end=$time;writes=writes+1;active_timing=0;check_hold=1;
    end
    always @(posedge rd) if(active_timing && reset_n && rw==1) begin
        check($time-start_strobe>=290,"read pulse width");active_timing=0;
    end
    always @(posedge lo) if(check_hold && reset_n) begin
        check($time-write_end>=30,"t4 write data hold"); check_hold=0;
    end
    task launch(input [23:0] a,input bit reading,input [1:0] enables,input [15:0] data);
      begin
        address=a;rw=reading;write_data=data;
        #(delay_phase); as_n=0;
        if(!reading) #35; // 68000 writes may assert the data strobes after AS.
        {uds_n,lds_n}=~enables;
      end
    endtask
    task release_bus;
      begin
        as_n=1;uds_n=1;lds_n=1;
        #3;check(ac && rd && wr && st && lo && hi,"bus released");
        #37;address='0;rw=1; // >20 ns address hold, including for DIOR rising
      end
    endtask
    task wait_ack;
      integer timeout;
      begin
        timeout=0;
        while(ac && timeout<60) begin @(negedge clk);#3;timeout=timeout+1;end
        check(!ac,"DTACK timeout");
      end
    endtask
    task access_bus(input [23:0] a,input bit reading,input [1:0] enables,input [15:0] data);
      begin
        launch(a,reading,enables,data); wait_ack();
        if(reading) readback=cpu_bus;
        #20;release_bus();
      end
    endtask
    reg [15:0] sector[0:255];
    reg [7:0] id;
    integer i,old_reads,old_writes;
    initial begin
        if($value$plusargs("HALF=%d",halfperiod)) begin end
        if($value$plusargs("PHASE=%d",delay_phase)) begin end
        #2;reset_n=0;#250;reset_n=1;repeat(3) @(negedge clk);
        check(irq && ac && ov && cs0 && cs1,"reset release");
        launch(24'hdff180,1,2'b11,0);repeat(5) @(negedge clk);
        check(ov && ac && rd && wr && lo && hi && st,"custom-chip space untouched");release_bus();
        launch(24'hde0000,1,2'b10,0);repeat(4) @(negedge clk);
        check(ov && ac,"adjacent page untouched");release_bus();

        access_bus(24'hde1000,0,2'b10,0);
        for(i=0;i<8;i=i+1) begin
            access_bus(24'hde1000,1,2'b10,0);id[7-i]=readback[15];
            check(readback[14:8]==0,"ID low bits zero");
        end
        check(id==8'hd0,"A600 serial ID D0");access_bus(24'hde1000,1,2'b10,0);
        check(readback[15:8]==0,"ID saturated");
        access_bus(24'hde1000,0,2'b10,0);access_bus(24'hde1000,1,2'b10,0);
        check(readback[15:8]==8'h80,"ID write restarts sequence");
        $display("PASS address ownership, local byte lane, serial ID");

        drive_data=16'hca53;
        for(i=1;i<8;i=i+1) begin
            access_bus(24'hda2002+4*i,1,2'b10,0);
            check(disk_reg==i && !control_seen && readback===16'h53zz,"task-file select, address and data");
        end
        access_bus(24'hda301a,0,2'b10,16'h4200);
        check(captured===16'hzz42 && control_seen && disk_reg==6,"control write, byte lane");
        old_reads=reads; old_writes=writes;
        access_bus(24'hda201e,1,2'b01,0);access_bus(24'hda201e,0,2'b01,16'h00cd);
        check(reads==old_reads && writes==old_writes,"unsupported low-only access has no ATA side effect");
        $display("PASS task file, alternate control, unsupported lane");

        for(i=0;i<256;i=i+1) begin
            access_bus(24'hda2000,0,2'b11,{i[7:0],~i[7:0]});
            check(captured==={~i[7:0],i[7:0]},"full word on ATA pins");
            sector[i]=captured;
        end
        for(i=0;i<256;i=i+1) begin
            drive_data=sector[i];access_bus(24'hda0000,1,2'b11,0);
            check(readback==={i[7:0],~i[7:0]},"sector read, mirror and byte order");
        end
        $display("PASS 512-byte sector write/read at the external bus");

        iordy=1;old_reads=reads;
        launch(24'hda201e,1,2'b10,0); wait(!rd); #27;iordy=0;repeat(12) @(negedge clk);
        check(ac && !rd && reads==old_reads+1,"IORDY stretches a single read strobe");
        #13;iordy=1;wait_ack();repeat(4) @(negedge clk);
        check(!rd && reads==old_reads+1,"long host hold does not repeat transfer");release_bus();
        iordy=0;old_writes=writes;launch(24'hda201e,0,2'b10,16'ha500);
        repeat(11) @(negedge clk);check(ac && !wr && old_writes==writes,"IORDY stretches write");
        iordy=1;wait_ack();check(writes==old_writes+1 && captured===16'hzza5,"one stretched write");release_bus();
        $display("PASS IORDY read/write stretching and held host cycle");

        intrq=1;repeat(4) @(negedge clk);
        check(irq,"masked interrupt");
        access_bus(24'hda9000,1,2'b10,0);check(readback[15:8]==8'h80,"pending status");
        access_bus(24'hdaa000,0,2'b10,16'h8000);check(!irq,"unmask pending interrupt");
        access_bus(24'hdaa000,1,2'b10,0);check(readback[15:8]==8'h80,"mask readback");
        access_bus(24'hda9000,0,2'b10,16'h7c00);check(!irq,"active drive IRQ retained");
        intrq=0;repeat(4) @(negedge clk);
        access_bus(24'hda8000,1,2'b10,0);check(readback[15:8]==0,"live IRQ status");
        access_bus(24'hda9000,0,2'b10,16'h8000);check(!irq,"write one preserves pending");
        access_bus(24'hda9000,0,2'b10,16'h7c00);check(irq,"clear pending IRQ");
        access_bus(24'hda9000,1,2'b10,0);check(readback[15:8]==0,"pending cleared");
        $display("PASS IRQ status, mask, acknowledgement and open-drain release");

        // A short AS high pulse entirely between CLK7 rising edges re-arms the interface.
        launch(24'hda2000,1,2'b11,0);wait_ack();@(posedge clk);#5;release_bus();
        old_reads=reads;launch(24'hda301a,1,2'b10,0);#1;
        check(ac && rd,"no stale acknowledgement or read pulse");wait_ack();
        check(reads==old_reads+1 && control_seen,"back-to-back port switch");release_bus();

        launch(24'hda2000,0,2'b11,16'h1234);wait(!wr);#30;reset_n=0;#3;
        check(rd && wr && cs0 && cs1 && lo && hi && ac && irq && ov,"asynchronous reset during PIO");
        active_timing=0;check_hold=0;release_bus();#150;reset_n=1;
        access_bus(24'hdaa000,1,2'b10,0);check(readback[15:8]==0,"IRQ mask reset");
        $display("PASS short inter-cycle gap and reset recovery");
        $display("PASS: %0d checks, CLK7 half-period %0d ns, host phase %0d ns",checks,halfperiod,delay_phase);
        $finish;
    end
    initial begin #2000000;$fatal(1,"simulation watchdog");end
endmodule
