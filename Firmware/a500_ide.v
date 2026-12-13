`timescale 1ns/1ps
// RetroZen A500 IDE40, E02. Signal names are the PCB net names.
// U5 implements the open drains: a high control output releases the Amiga line.
module a500_ide (
    input wire CLK7, nRESET, nAS, nUDS, nLDS, RW, D15,
    input wire A23, A22, A21, A20, A19, A18, A17, A16, A15, A14, A13, A12, A4, A1,
    input wire ATA_INTRQ, ATA_IORDY,
    output wire nOVR_CTL, nDTACK_CTL, nINT2_CTL,
    output wire nDDLO_OE, nDDHI_OE, nSTAT_OE,
    output reg STAT7,
    output wire nDIOR_DRV, nDIOW_DRV, nCS0_DRV, nCS1_DRV
);
    wire [11:0] page = {A23,A22,A21,A20,A19,A18,A17,A16,A15,A14,A13,A12};
    wire ata_window = page[11:2] == 10'h368; // DA0, DA1, DA2, DA3
    wire internal_offset = !A1 && !A4;
    wire id_page = page == 12'hde1 && internal_offset;
    wire lines_page = page == 12'hda8 && internal_offset;
    wire irq_page = page == 12'hda9 && internal_offset;
    wire mask_page = page == 12'hdaa && internal_offset;
    wire cfg_page = page == 12'hdab && internal_offset;
    wire local_window = id_page || lines_page || irq_page || mask_page || cfg_page;
    wire selected = ata_window || local_window;

    // Gary sees the address before AS and the write data strobes. The 68000
    // provides the address hold after the cycle. No registered delay on OVR.
    assign nOVR_CTL = !(nRESET && selected);
    wire cycle_active = nRESET && !nAS && (!nUDS || !nLDS);
    wire pio_access = ata_window && !nUDS;
    wire local_access = local_window && !nUDS;

    // Only the second stages may feed the controller. The first stages must
    // remain distinct through fitting. Both asynchronous inputs default inactive.
    (* ASYNC_REG = "TRUE", KEEP = "TRUE" *) reg ready_meta, irq_meta;
    (* ASYNC_REG = "TRUE", KEEP = "TRUE" *) reg ready_sync, irq_sync;
    always @(posedge CLK7 or negedge nRESET) begin
        if (!nRESET) begin
            ready_meta <= 0; ready_sync <= 0;
            irq_meta <= 0; irq_sync <= 0;
        end else begin
            ready_meta <= ATA_IORDY; ready_sync <= ready_meta;
            irq_meta <= ATA_INTRQ; irq_sync <= irq_meta;
        end
    end

    localparam IDLE=3'd0, SELECT_PORT=3'd1, SETUP=3'd2, MIN_1=3'd3,
               MIN_2=3'd4, WAIT_READY=3'd5, WRITE_HOLD=3'd6, COMPLETE=3'd7;
    reg [2:0] state;
    reg reading, writing, write_drive, ack, local_drive;
    wire local_sample = cycle_active && state == SELECT_PORT && local_access;
    wire local_commit = cycle_active && state == WRITE_HOLD && local_access;
    reg irq_enabled, irq_pending;
    // The disk can keep INTRQ high across a register clear; that level keeps
    // the request pending. Writing zero to bit 7 clears a released request.
    always @(posedge CLK7 or negedge nRESET) begin
        if (!nRESET) begin
            irq_enabled <= 0; irq_pending <= 0;
        end else begin
            if (local_commit && !RW && mask_page) irq_enabled <= D15;
            if (irq_sync) irq_pending <= 1;
            else if (local_commit && !RW && irq_page && !D15) irq_pending <= 0;
        end
    end
    assign nINT2_CTL = !(nRESET && irq_enabled && irq_pending);

    // D0h serial ID, MSB first. Saturate after bit 3; remaining bits are zero.
    reg [2:0] id_index;
    always @(posedge CLK7 or negedge nRESET) begin
        if (!nRESET) begin id_index <= 0; STAT7 <= 0; end
        else begin
            if (local_commit && id_page) begin
                if (!RW) id_index <= 0;
                else if (id_index < 4) id_index <= id_index + 1'b1;
            end
            if (local_sample && RW) begin
                if (id_page) begin
                    STAT7 <= id_index == 0 || id_index == 1 || id_index == 3;
                end else if (lines_page) STAT7 <= irq_sync;
                else if (irq_page) STAT7 <= irq_pending;
                else if (mask_page) STAT7 <= irq_enabled;
                else STAT7 <= 0; // no PCMCIA configuration on this board
            end
        end
    end

    // Selects are separate from data strobes. Keep the last select for at
    // least one clock beyond cycle end for drive t9. Consecutive transfers
    // always spend an IDLE edge before making a new selection.
    reg cs0, cs1, quiet;
    always @(posedge CLK7 or negedge nRESET) begin
        if (!nRESET) begin cs0 <= 0; cs1 <= 0; quiet <= 0; end
        else if (cycle_active && pio_access && state == SELECT_PORT) begin
            cs0 <= !A12; cs1 <= A12; quiet <= 0;
        end else if (cycle_active && pio_access && state != IDLE) quiet <= 0;
        else begin
            if (quiet) begin cs0 <= 0; cs1 <= 0; end
            quiet <= 1;
        end
    end
    assign nCS0_DRV = !cs0;
    assign nCS1_DRV = !cs1;

    // Asynchronous *release* of the per-transfer handshake is needed even
    // when the gap between two strobes does not span a rising CLK7 edge.
    always @(posedge CLK7 or negedge cycle_active) begin
        if (!cycle_active) begin
            state <= IDLE; reading <= 0; writing <= 0; write_drive <= 0; ack <= 0; local_drive <= 0;
        end else case (state)
            IDLE: if (selected) state <= SELECT_PORT;
            SELECT_PORT:
                if (pio_access) begin write_drive <= !RW; state <= SETUP; end
                else begin local_drive <= local_access && RW; state <= WRITE_HOLD; end
            SETUP: begin
                reading <= RW; writing <= !RW; state <= MIN_1;
            end
            MIN_1: state <= MIN_2;
            MIN_2: state <= WAIT_READY;
            WAIT_READY: if (ready_sync) begin
                if (writing) begin writing <= 0; state <= WRITE_HOLD; end
                else begin ack <= 1; state <= COMPLETE; end
            end
            WRITE_HOLD: begin ack <= 1; state <= COMPLETE; end
            COMPLETE: ; // read strobe and data stay valid until the host releases the cycle
        endcase
    end
    assign nDIOR_DRV = !(cycle_active && reading);
    assign nDIOW_DRV = !(cycle_active && writing);
    assign nDTACK_CTL = !(cycle_active && ack);
    // U2 serves D15..8 (disk DD7..0); U3 serves D7..0 (disk DD15..8).
    // For writes the bus must remain driven after DIOW rises, through t4.
    wire disk_data = cycle_active && (reading || write_drive);
    assign nDDLO_OE = !disk_data;
    assign nDDHI_OE = !(disk_data && !nLDS);
    assign nSTAT_OE = !(cycle_active && local_drive);
endmodule
