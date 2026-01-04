`include "risc_core_defs.v"

module risc_core(
    input clk,
    input rst,
    input core_enable,
    input pc_init,
    input [63:0]ALU_out,
    input ALU_carry_out,
    output [31:0]ALU_in_A, ALU_in_B,
    output [5:0]ALU_func,
    output [4:0]ALU_shamt,
    output halted
    );

reg [31:0]register_bank[31:0];
reg [7:0]instruction_mem[63:0];
reg [7:0]data_mem[31:0];
reg [31:0]PC, NPC;
reg [31:0]IF_NPC;
reg [31:0]IF_inst, ID_inst, EX_inst, MEM_inst;
reg [31:0]ID_A,ID_B,ID_mem_in;
reg [5:0]ID_func;
reg [4:0]ID_shamt;
reg [31:0]EX_ALU_out, EX_mem_in, up_out;
reg EX_carry_out;
reg [31:0]MEM_out;
reg [31:0]IF_BPC, ID_BPC;
reg [31:0]offset_addr, branch_addr;
reg take_branch;
reg IF_halted, ID_halted, EX_halted, MEM_halted, WB_halted;
reg forward_Ain_ex, forward_Ain_mem, forward_Ain_wb;
reg forward_Bin_ex, forward_Bin_mem, forward_Bin_wb;
reg forward_mem_in_ex, forward_mem_in_mem, forward_mem_in_wb;
reg forward_mem_waddr_mem, forward_mem_wdata_mem, forward_mem_wdata_ex, forward_mem_wdata_id;

assign ALU_in_A = forward_Ain_ex?EX_ALU_out:forward_Ain_mem?MEM_out:ID_A;
assign ALU_in_B = forward_Bin_ex?EX_ALU_out:forward_Bin_mem?MEM_out:ID_B;
assign ALU_func = ID_func;
assign ALU_shamt = ID_shamt;
assign halted = WB_halted;
integer i;

/*      INSTRUCTION FETCH STAGE     */
always@(posedge clk)
begin
    if(rst)
    begin
        PC <= 32'h00000000;
        NPC <= 32'h00000000;

        instruction_mem[0] <= 8'h00; // NOP OPERATION ---> ADDI $R1 $R1 0
        instruction_mem[1] <= 8'h00;
        instruction_mem[2] <= 8'h00;
        instruction_mem[3] <= 8'h00;
    end
    else if(pc_init)
    begin
        NPC <= `start_addr + 32'd4;
        PC <= `start_addr;
    end
    else if(core_enable && !IF_halted)
    begin
        if((EX_inst[`opcode] == `BEQ || EX_inst[`opcode] == `BNEQ) && take_branch == 1'b1)
        begin
            PC <= branch_addr;
            NPC <= branch_addr + 32'd4;
        end
        else if(IF_inst[`opcode] == `JMP)
        begin
            PC <= {{6{1'b0}},IF_inst[25:0]};
            NPC <= {{6{1'b0}},IF_inst[25:0]} + 32'd4;
        end
        else if(IF_inst[`opcode] == `JAL)
        begin
            PC <= {{6{1'b0}},IF_inst[25:0]};
            NPC <= PC;
        end
        else begin
            NPC <= NPC + 32'd4;
            PC <= NPC;
        end
    end
    else
    begin
        PC <= PC;
        NPC <= NPC;
    end
end

always@(posedge clk)
begin
    if(rst)
    begin
        IF_NPC <= 32'h00000000;
        IF_inst <= 32'h00000000;
    end 
    else if(!IF_halted)
    begin
        if(IF_inst[`opcode] == `JMP || IF_inst[`opcode] == `JAL)
        begin
            IF_inst <= 32'h00000000;
        end
        else if((EX_inst[`opcode] == `BEQ || EX_inst[`opcode] == `BNEQ) && take_branch == 1'b1)
            IF_inst <= 32'h00000000;
        else begin
            IF_inst[7:0] <= instruction_mem[PC+3];
            IF_inst[15:8] <= instruction_mem[PC+2];
            IF_inst[23:16] <= instruction_mem[PC+1];
            IF_inst[31:24] <= instruction_mem[PC];
            
            IF_NPC[7:0] <= instruction_mem[NPC+3];
            IF_NPC[15:8] <= instruction_mem[NPC+2];
            IF_NPC[23:16] <= instruction_mem[NPC+1];
            IF_NPC[31:24] <= instruction_mem[NPC];
        end
    end
    else begin
        IF_inst <= IF_inst;
    end  
end

always@(posedge clk)
begin
    if(rst)
        IF_BPC <= 32'h00000000;
    else if(IF_NPC[`opcode] == `BEQ || IF_NPC[`opcode] == `BNEQ)
        IF_BPC <= PC;
    else
        IF_BPC <= IF_BPC;
end

always@(*)
begin
    if(rst)
        IF_halted = 1'b0;
    else if(pc_init)
        IF_halted = 1'b0;
    else if(IF_inst[31:26] == `HLT)
        IF_halted = 1'b1;
    else
        IF_halted = IF_halted;
end
/*      INSTRUCTION FETCH STAGE     */
//////////////////////////////////////
/*      INSTRUCTION DECODE STAGE     */
always@(posedge clk)
begin
    ID_halted <= IF_halted;
    if(rst)
    begin
        ID_inst <= 32'h00000000;
        ID_A <= 32'h00000000;
        ID_B <= 32'h00000000;
        ID_func <= 6'b000000;
        ID_shamt <= 5'b00000;
        ID_mem_in <= 32'h00000000;
    end
    else if(!ID_halted)
    begin 
        if((EX_inst[`opcode] == `BEQ || EX_inst[`opcode] == `BNEQ) && take_branch == 1'b1)
            ID_inst <= 32'h00000000;
        else
            ID_inst <= IF_inst;
            ID_BPC <= IF_BPC;

        case (IF_inst[`opcode])
            `ALU_INST : begin
                            case(IF_inst[`func])
                                `ALU_ADD :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];

                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_ADD;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_SUB :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];

                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_SUB;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_ADDU : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];

                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_ADDU;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_SUBU : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_SUBU;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_MUL :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_MUL;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_DIV :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_DIV;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_AND :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_AND;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_OR :   begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_OR;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_INV :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_INV;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_NAND : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_NAND;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_NOR :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_NOR;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_XOR :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_XOR;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_SEQ :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_SEQ;
                                                ID_shamt <= 5'b00000;
                                            end
                                `ALU_SLT :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_SLT;
                                                ID_shamt <= 5'b00000;
                                            end      
                                `ALU_SLE :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                
                                                if(forward_Bin_wb)
                                                    ID_B <= MEM_out;
                                                else
                                                    ID_B <= register_bank[IF_inst[`rt]];
                                                ID_func <= `ALU_SLE;
                                                ID_shamt <= 5'b00000;
                                            end   
                                `ALU_LSHT : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_LSHT;
                                                ID_shamt <= IF_inst[`shamt];
                                            end
                                `ALU_LROT : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_LROT;
                                                ID_shamt <= IF_inst[`shamt];
                                            end
                                `ALU_RSHT : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_RSHT;
                                                ID_shamt <= IF_inst[`shamt];
                                            end
                                `ALU_RROT : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_RROT;
                                                ID_shamt <= IF_inst[`shamt];
                                            end
                                `ALU_LSHA : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_LSHA;
                                                ID_shamt <= IF_inst[`shamt];
                                            end
                                `ALU_RSHA : begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= register_bank[IF_inst[`rs]];
                                                ID_B <= ID_B;
                                                ID_func <= `ALU_RSHA;
                                                ID_shamt <= IF_inst[`shamt];
                                            end
                                `ALU_NOP :  begin
                                                if(forward_Ain_wb)
                                                    ID_A <= MEM_out;
                                                else
                                                    ID_A <= ID_A;
                                                ID_A <= ID_B;
                                                ID_func <= ID_func;
                                                ID_shamt <= ID_shamt;
                                            end
                                default :   begin
                                                ID_A <= ID_A;
                                                ID_B <= ID_B;
                                                ID_func <= ID_func;
                                                ID_shamt <= ID_shamt;
                                                $display("INVALID FUNCTION CODE : %5b", IF_inst[`func]);
                                                $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                                $finish();
                                            end
                            endcase
                        end
            `ADDI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            ID_func <= `ALU_ADDU;
                            ID_shamt <= 5'b00000;
                        end
            `SUBI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            ID_func <= `ALU_SUBU;
                            ID_shamt <= 5'b00000;
                        end
            `MULI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            ID_func <= `ALU_MUL;
                            ID_shamt <= 5'b00000;
                        end
            `DIVI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            ID_func <= `ALU_DIV;
                            ID_shamt <= 5'b00000;
                        end
            `ANDI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{1'b0}},IF_inst[`immd]};
                            ID_func <= `ALU_AND;
                            ID_shamt <= 5'b00000;
                        end
            `ORI :      begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{1'b0}},IF_inst[`immd]};
                            ID_func <= `ALU_OR;
                            ID_shamt <= 5'b00000;
                        end
            `NANDI :    begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{1'b0}},IF_inst[`immd]};
                            ID_func <= `ALU_NAND;
                            ID_shamt <= 5'b00000;
                        end
            `NORI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{1'b0}},IF_inst[`immd]};
                            ID_func <= `ALU_NOR;
                            ID_shamt <= 5'b00000;
                        end
            `XORI :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{1'b0}},IF_inst[`immd]};
                            ID_func <= `ALU_XOR;
                            ID_shamt <= 5'b00000;
                        end
            `LW, `LHW, `LB : 
                        begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            ID_func <= `ALU_ADDU;
                            ID_shamt <= 5'b00000;  
                        end
            `SW, `SB, `SHW : 
                        begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            ID_func <= `ALU_ADDU;
                            ID_shamt <= 5'b00000;  
                        end  
            `MOV :      begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];
                            ID_B <= {32{1'b0}};
                            ID_func <= `ALU_ADDU;
                            ID_shamt <= 5'b00000; 
                        end
            `BEQ :      begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];

                            if(forward_Bin_wb)
                                ID_B <= MEM_out;
                            else
                                ID_B <= register_bank[IF_inst[`rt]];
                            ID_func <= `ALU_SEQ;
                            ID_shamt <= 5'b00000;
                        end
            `BNEQ :     begin
                            if(forward_Ain_wb)
                                ID_A <= MEM_out;
                            else
                                ID_A <= register_bank[IF_inst[`rs]];

                            if(forward_Bin_wb)
                                ID_B <= MEM_out;
                            else
                                ID_B <= register_bank[IF_inst[`rt]];
                            ID_func <= `ALU_SEQ;
                            ID_shamt <= 5'b00000;
                        end
            `HLT, `NOP, `JMP, `JAL :      
                        begin
                            ID_A <= ID_A;
                            ID_B <= ID_B;
                            ID_func <= ID_func;
                            ID_shamt <= ID_shamt;
                        end
            default :   begin
                            ID_A <= ID_A;
                            ID_B <= ID_B;
                            ID_func <= ID_func;
                            ID_shamt <= ID_shamt;
                            $display("INVALID OPCODE : %6b", IF_inst[`opcode]);
                            $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                            $finish();
                        end
        endcase

        case (IF_inst[`opcode])
            `SW, `SB, `SHW :    
                        begin
                            if(forward_mem_in_wb)
                                ID_mem_in <= MEM_out;
                            else if(forward_mem_wdata_id)
                                ID_mem_in <= MEM_out;
                            else
                                ID_mem_in <= register_bank[IF_inst[`rt]];
                        end
            default :   begin
                            ID_mem_in <= ID_mem_in;
                        end
        endcase

        case (IF_inst[`opcode])
            `BEQ, `BNEQ :   begin
                                offset_addr <= {{16{IF_inst[15]}},IF_inst[`immd]};
                            end 
            default :   begin
                            offset_addr <= offset_addr;
                        end 
        endcase
    end
    else begin
        ID_inst <= ID_inst;
        ID_A <= ID_A;
        ID_B <= ID_B;
        ID_func <= ID_func;
        ID_shamt <= ID_shamt;
        ID_mem_in <= ID_mem_in;
    end
end
/*      INSTRUCTION DECODE STAGE     */
///////////////////////////////////////
/*      EXECUTE STAGE           */
always@(posedge clk)
begin
    EX_halted <= ID_halted;
    if(rst)
    begin
        EX_inst <= 32'h00000000;
        EX_ALU_out <= 32'h00000000;
        EX_carry_out <= 1'b0;
        EX_mem_in <= 32'h00000000;
        up_out <= 32'h00000000;
    end
    else if(!EX_halted)
    begin
        if((EX_inst[`opcode] == `BEQ || EX_inst[`opcode] == `BNEQ) && take_branch == 1'b1)
            EX_inst <= 32'h00000000;
        else
            EX_inst <= ID_inst;
        EX_carry_out <= ALU_carry_out;
        EX_ALU_out <= ALU_out[31:0];
        up_out <= ALU_out[63:32];

        if(forward_mem_in_ex)
            begin
                case (EX_inst[`opcode])
                    `ALU_INST, `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                begin
                                    EX_mem_in <= EX_ALU_out;
                                end
                    default : EX_mem_in <= ID_mem_in;
                endcase
            end
        else if(forward_mem_in_mem)
            begin
                case (MEM_inst[`opcode])
                    `ALU_INST, `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                begin
                                    EX_mem_in <= MEM_out;
                                end
                    default : EX_mem_in <= ID_mem_in;
                endcase
            end
        else if(forward_mem_wdata_ex)
            begin
                case (MEM_inst[`opcode])
                    `LW, `LHW, `LB : 
                                begin
                                    EX_mem_in <= MEM_out;
                                end
                    default : EX_mem_in <= ID_mem_in;
                endcase
            end
        else begin
            EX_mem_in <= ID_mem_in;
        end
    end
    else begin
        EX_inst <= EX_inst;
        EX_ALU_out <= EX_ALU_out;
        EX_carry_out <= EX_carry_out;
        EX_mem_in <= EX_mem_in;
    end
end

always@(posedge clk)
begin
    if(rst)
        branch_addr <= 32'h00000000;
    else begin
        case (ID_inst[`opcode])
            `BEQ, `BNEQ :   begin
                                branch_addr <= ID_BPC + offset_addr;
                            end
        
            default : branch_addr <= branch_addr;
        endcase
    end
end

always@(posedge clk)
begin
    if(rst)
        take_branch <= 1'b0;
    else begin
        case (ID_inst[`opcode])
            `BEQ :  begin
                        if(ALU_out[31:0] == 32'hffffffff)
                            take_branch <= 1'b1;
                        else
                            take_branch <= 1'b0;
                    end
            `BNEQ :  begin
                        if(ALU_out[31:0] == 32'h00000000)
                            take_branch <= 1'b1;
                        else
                            take_branch <= 1'b0;
                    end   
            default : take_branch <= 1'b0;
        endcase
    end
    
end
/*      EXECUTE STAGE           */
////////////////////////////////////
/*      MEMORY_WRITE STAGE     */
always@(posedge clk)
begin
    MEM_halted <= EX_halted;
    if(rst)
    begin
        MEM_inst <= 32'h00000000;
        MEM_out <= 32'h00000000;
    end
    else if(!MEM_halted)
    begin
        MEM_inst <= EX_inst;

        case (EX_inst[`opcode])
            `LW :           begin
                                if(EX_ALU_out%4 == 0)
                                    MEM_out <= {data_mem[EX_ALU_out+3],data_mem[EX_ALU_out+2],data_mem[EX_ALU_out+1],data_mem[EX_ALU_out]};
                                else begin
                                    MEM_out <= MEM_out;
                                    $display("CANNOT READ FROM DATA MEMORY..... CHECK ADDRESS.....");
                                    $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                    $finish();
                                end
                            end
            `LHW :          begin
                                if(EX_ALU_out%2 == 0)
                                    MEM_out <= {{16{1'b0}},data_mem[EX_ALU_out+1],data_mem[EX_ALU_out]};
                                else begin
                                    MEM_out <= MEM_out;
                                    $display("CANNOT READ FROM DATA MEMORY..... CHECK ADDRESS.....");
                                    $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                    $finish();
                                end
                            end
            `LB :           begin
                                MEM_out <= {{24{1'b0}},data_mem[EX_ALU_out]};
                            end
            `SW :           begin
                                if(forward_mem_wdata_mem && forward_mem_waddr_mem)
                                begin
                                    if(EX_ALU_out%4 == 0)
                                    begin
                                        data_mem[MEM_out] <= MEM_out[7:0];
                                        data_mem[MEM_out+1] <= MEM_out[15:8];
                                        data_mem[MEM_out+2] <= MEM_out[23:16];
                                        data_mem[MEM_out+3] <= MEM_out[31:24];
                                        MEM_out <= MEM_out;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end            
                                end
                                else if(forward_mem_wdata_mem)
                                begin
                                    if(EX_ALU_out%4 == 0)
                                    begin
                                        data_mem[EX_ALU_out] <= MEM_out[7:0];
                                        data_mem[EX_ALU_out+1] <= MEM_out[15:8];
                                        data_mem[EX_ALU_out+2] <= MEM_out[23:16];
                                        data_mem[EX_ALU_out+3] <= MEM_out[31:24];
                                        MEM_out <= MEM_out;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end            
                                end
                                else if(forward_mem_waddr_mem)
                                begin
                                    if(EX_ALU_out%4 == 0)
                                    begin
                                        data_mem[MEM_out] <= EX_mem_in[7:0];
                                        data_mem[MEM_out+1] <= EX_mem_in[15:8];
                                        data_mem[MEM_out+2] <= EX_mem_in[23:16];
                                        data_mem[MEM_out+3] <= EX_mem_in[31:24];
                                        MEM_out <= MEM_out;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end
                                end
                                else begin 
                                    if(EX_ALU_out%4 == 0)
                                    begin
                                        data_mem[EX_ALU_out] <= EX_mem_in[7:0];
                                        data_mem[EX_ALU_out+1] <= EX_mem_in[15:8];
                                        data_mem[EX_ALU_out+2] <= EX_mem_in[23:16];
                                        data_mem[EX_ALU_out+3] <= EX_mem_in[31:24];
                                        MEM_out <= EX_mem_in;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end
                                end
                            end
            `SHW :          begin
                                if(forward_mem_wdata_mem && forward_mem_waddr_mem)
                                begin
                                    if(EX_ALU_out%2 == 0)
                                    begin
                                        data_mem[MEM_out] <= MEM_out[7:0];
                                        data_mem[MEM_out+1] <= MEM_out[15:8];
                                        MEM_out <= MEM_out;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end            
                                end
                                else if(forward_mem_wdata_mem)
                                begin
                                    if(EX_ALU_out%2 == 0)
                                    begin
                                        data_mem[EX_ALU_out] <= MEM_out[7:0];
                                        data_mem[EX_ALU_out+1] <= MEM_out[15:8];
                                        MEM_out <= MEM_out;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end            
                                end
                                else if(forward_mem_waddr_mem)
                                begin
                                    if(EX_ALU_out%2 == 0)
                                    begin
                                        data_mem[MEM_out] <= EX_mem_in[7:0];
                                        data_mem[MEM_out+1] <= EX_mem_in[15:8];
                                        MEM_out <= MEM_out;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end
                                end
                                else begin 
                                    if(EX_ALU_out%2 == 0)
                                    begin
                                        data_mem[EX_ALU_out] <= EX_mem_in[7:0];
                                        data_mem[EX_ALU_out+1] <= EX_mem_in[15:8];
                                        MEM_out <= EX_mem_in;
                                    end
                                    else begin
                                        data_mem[EX_ALU_out] <= data_mem[EX_ALU_out];
                                        $display("CANNOT WRITE INTO DATA MEMORY..... CHECK ADDRESS.....");
                                        $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                        $finish();
                                    end
                                end
                            end
            `SB :           begin
                                if(forward_mem_wdata_mem && forward_mem_waddr_mem)
                                begin
                                    data_mem[MEM_out] <= MEM_out[7:0];
                                    MEM_out <= MEM_out;            
                                end
                                else if(forward_mem_wdata_mem)
                                begin
                                    data_mem[EX_ALU_out] <= MEM_out[7:0];
                                    MEM_out <= MEM_out;         
                                end
                                else if(forward_mem_waddr_mem)
                                begin
                                    data_mem[MEM_out] <= EX_mem_in[7:0];
                                    MEM_out <= MEM_out;
                                end
                                else begin 
                                    data_mem[EX_ALU_out] <= EX_mem_in[7:0];
                                    MEM_out <= EX_mem_in;
                                end
                            end
            default :       begin
                                MEM_out <= EX_ALU_out;
                            end
        endcase
    end
    else begin
        MEM_inst <= MEM_inst;
        MEM_out <= MEM_out;
    end
end
/*      MEMORY_WRITE STAGE     */
///////////////////////////////////
/*      REG_WRITE_BACK STAGE     */
always@(posedge clk)
begin
    WB_halted <= MEM_halted;
    if(rst)
    begin
        for(i=0;i<32;i=i+1)
            register_bank[i] <= 32'h00000000;
    end
    else if(!WB_halted)
    begin
        case (MEM_inst[`opcode])
            `ALU_INST :     begin
                                case (MEM_inst[`func])
                                    `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :      
                                                    begin
                                                        if(MEM_inst[`rd] == 0)
                                                        begin
                                                            register_bank[MEM_inst[`rd]] <= register_bank[MEM_inst[`rd]];
                                                            $display("CANNOT WRITE THE GIVEN REGISTER..... CHECK REGISTER ADDRESS.....");
                                                            $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                                            $finish();
                                                        end
                                                        else begin
                                                            register_bank[MEM_inst[`rd]] <= MEM_out;
                                                        end
                                                    end
                                    `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT : 
                                                    begin
                                                        if(MEM_inst[`rt] == 0)
                                                        begin
                                                            register_bank[MEM_inst[`rt]] <= register_bank[MEM_inst[`rt]];
                                                            $display("CANNOT WRITE THE GIVEN REGISTER..... CHECK REGISTER ADDRESS.....");
                                                            $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                                            $finish();
                                                        end
                                                        else begin
                                                            register_bank[MEM_inst[`rt]] <= MEM_out; 
                                                        end
                                                    end
                                
                                    default : $display("INVALID ALU FUNCTION.....");
                                endcase
                            end
            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                            begin
                                if(MEM_inst[`rt] == 0)
                                begin
                                    register_bank[MEM_inst[`rt]] <= register_bank[MEM_inst[`rt]];
                                    $display("CANNOT WRITE THE GIVEN REGISTER..... CHECK REGISTER ADDRESS.....");
                                    $display("FATAL..... QUITTING SIMULATION..... %0t", $time);
                                    $finish();
                                end
                                else begin
                                    register_bank[MEM_inst[`rt]] <= MEM_out; 
                                end
                            end
            default : $display("INVALID OPCODE");
        endcase
    end
    else begin
        register_bank[MEM_inst[`rd]] <= register_bank[MEM_inst[`rd]];
    end
end
/*      REG_WRITE_BACK STAGE     */

/*          DATA HAZARD CONTROL UNIT        */
/*          Next store with dependent RT        */
always@(*)
begin
    case (ID_inst[`opcode])
        `SW, `SHW, `SB :     
                        begin
                            case (EX_inst[`opcode])
                                `ALU_INST : 
                                            begin
                                                case (EX_inst[`func])
                                                    `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                begin
                                                                    if(EX_inst[`rd] == ID_inst[`rt])
                                                                        forward_mem_in_ex = 1'b1;
                                                                    else
                                                                        forward_mem_in_ex = 1'b0;
                                                                end
                                                    `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                begin
                                                                    if(EX_inst[`rt] == ID_inst[`rt])
                                                                        forward_mem_in_ex = 1'b1;
                                                                    else
                                                                        forward_mem_in_ex = 1'b0;
                                                                end
                                                
                                                    default : forward_mem_in_ex = 1'b0;
                                                endcase
                                            end
                                `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                            begin
                                                if(EX_inst[`rt] == ID_inst[`rt])
                                                    forward_mem_in_ex = 1'b1;
                                                else
                                                    forward_mem_in_ex = 1'b0;
                                            end
                                default : forward_mem_in_ex = 1'b0;
                            endcase
                        end
    
        default : forward_mem_in_ex = 1'b0;
    endcase
end
/*          Next store with dependent RT        */

/*          2nd Next store with dependent RT        */
always@(*)
begin
    case (ID_inst[`opcode])
        `SW, `SHW, `SB :     
                        begin
                            case (MEM_inst[`opcode])
                                `ALU_INST : 
                                            begin
                                                case (MEM_inst[`func])
                                                    `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                begin
                                                                    if(MEM_inst[`rd] == ID_inst[`rt])
                                                                        forward_mem_in_mem = 1'b1;
                                                                    else
                                                                        forward_mem_in_mem = 1'b0;
                                                                end
                                                    `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                begin
                                                                    if(MEM_inst[`rt] == ID_inst[`rt])
                                                                        forward_mem_in_mem = 1'b1;
                                                                    else
                                                                        forward_mem_in_mem = 1'b0;
                                                                end
                                                
                                                    default : forward_mem_in_mem = 1'b0;
                                                endcase
                                            end
                                `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                            begin
                                                if(MEM_inst[`rt] == ID_inst[`rt])
                                                    forward_mem_in_mem = 1'b1;
                                                else
                                                    forward_mem_in_mem = 1'b0;
                                            end
                                default : forward_mem_in_mem = 1'b0;
                            endcase
                        end
        default : forward_mem_in_mem = 1'b0;
    endcase
end
/*          2nd Next store with dependent RT        */

/*          3rd Next store with dependent RT        */
always@(*)
begin
    case (IF_inst[`opcode])
        `SW, `SB, `SHW :    
                    begin
                        case (MEM_inst[`opcode])
                            `ALU_INST : 
                                        begin
                                            case (MEM_inst[`func])
                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                            begin
                                                                if(MEM_inst[`rd] == IF_inst[`rt])
                                                                    forward_mem_in_wb = 1'b1;
                                                                else
                                                                    forward_mem_in_wb = 1'b0;
                                                            end
                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                            begin
                                                                if(MEM_inst[`rt] == IF_inst[`rt])
                                                                    forward_mem_in_wb = 1'b1;
                                                                else
                                                                    forward_mem_in_wb = 1'b0;
                                                            end
                                                default : forward_mem_in_wb = 1'b0;
                                            endcase
                                        end
                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                        begin
                                            if(MEM_inst[`rt] == IF_inst[`rt])
                                                forward_mem_in_wb = 1'b1;
                                            else
                                                forward_mem_in_wb = 1'b0;
                                        end
                            default : forward_mem_in_wb = 1'b0;
                        endcase
                    end
        default :   forward_mem_in_wb = 1'b0;
    endcase
end
/*          3rd Next store with dependent RT        */

/*          Load followed by store          */
always@(*)
begin
    case (EX_inst[`opcode])
        `SW, `SHW, `SB : 
                    begin
                        case (MEM_inst[`opcode])
                            `LW, `LHW, `LB :    begin
                                                    if(EX_inst[`rt] == MEM_inst[`rt])
                                                        forward_mem_wdata_mem = 1'b1;
                                                    else
                                                        forward_mem_wdata_mem = 1'b0;

                                                    if(EX_inst[`rs] == MEM_inst[`rt])
                                                        forward_mem_waddr_mem = 1'b1;
                                                    else
                                                        forward_mem_waddr_mem = 1'b0;
                                                end
                            default :           begin
                                                    forward_mem_wdata_mem = 1'b0;
                                                    forward_mem_waddr_mem = 1'b0;
                                                end
                        endcase
                    end
    
        default :   begin
                        forward_mem_wdata_mem = 1'b0;
                        forward_mem_waddr_mem = 1'b0;
                    end
    endcase
end

always@(*)
begin
    case (ID_inst[`opcode])
        `SW, `SHW, `SB : 
                    begin
                        case (MEM_inst[`opcode])
                            `LW, `LHW, `LB :    begin
                                                    if(ID_inst[`rt] == MEM_inst[`rt])
                                                        forward_mem_wdata_ex = 1'b1;
                                                    else
                                                        forward_mem_wdata_ex = 1'b0;
                                                end
                            default :           begin
                                                    forward_mem_wdata_ex = 1'b0;
                                                end
                        endcase
                    end
    
        default :   begin
                        forward_mem_wdata_ex = 1'b0;
                    end
    endcase
end

always@(*)
begin
    case (IF_inst[`opcode])
        `SW, `SHW, `SB : 
                    begin
                        case (MEM_inst[`opcode])
                            `LW, `LHW, `LB :    begin
                                                    if(IF_inst[`rt] == MEM_inst[`rt])
                                                        forward_mem_wdata_id = 1'b1;
                                                    else
                                                        forward_mem_wdata_id = 1'b0;
                                                end
                            default :           begin
                                                    forward_mem_wdata_id = 1'b0;
                                                end
                        endcase
                    end
    
        default :   begin
                        forward_mem_wdata_id = 1'b0;
                    end
    endcase
end
/*          Load followed by store       */

/*          RS dependent next instruction       */
always@(*)
begin
    case (ID_inst[`opcode])
        `SW, `SHW, `SB, `ALU_INST, `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB, `BEQ, `BNEQ :     
                        begin
                            case (EX_inst[`opcode])
                                `ALU_INST : 
                                            begin
                                                case (EX_inst[`func])
                                                    `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                begin
                                                                    if(EX_inst[`rd] == ID_inst[`rs])
                                                                        forward_Ain_ex = 1'b1;
                                                                    else
                                                                        forward_Ain_ex = 1'b0;
                                                                end
                                                    `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                begin
                                                                    if(EX_inst[`rt] == ID_inst[`rs])
                                                                        forward_Ain_ex = 1'b1;
                                                                    else
                                                                        forward_Ain_ex = 1'b0;
                                                                end
                                                
                                                    default : forward_Ain_ex = 1'b0;
                                                endcase
                                            end
                                `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                            begin
                                                if(EX_inst[`rt] == ID_inst[`rs])
                                                    forward_Ain_ex = 1'b1;
                                                else
                                                    forward_Ain_ex = 1'b0;
                                            end
                                default : forward_Ain_ex = 1'b0;
                            endcase
                        end
        
        default : forward_Ain_ex = 1'b0;
    endcase
end
/*          RS dependent next instruction       */

/*          RS dependent 2nd next instruction           */
always@(*)
begin
    case (ID_inst[`opcode])
        
        `ALU_INST, `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `SW, `SHW, `SB, `LW, `LHW, `LB, `BEQ, `BNEQ : 
                        begin
                            case (MEM_inst[`opcode])
                                `ALU_INST : 
                                            begin
                                                case (MEM_inst[`func])
                                                    `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                begin
                                                                    if(MEM_inst[`rd] == ID_inst[`rs])
                                                                        forward_Ain_mem = 1'b1;
                                                                    else
                                                                        forward_Ain_mem = 1'b0;
                                                                end
                                                    `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                begin
                                                                    if(MEM_inst[`rt] == ID_inst[`rs])
                                                                        forward_Ain_mem = 1'b1;
                                                                    else
                                                                        forward_Ain_mem = 1'b0;
                                                                end
                                                
                                                    default : forward_Ain_mem = 1'b0;
                                                endcase
                                            end
                                `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                                            begin
                                                if(MEM_inst[`rt] == ID_inst[`rs])
                                                    forward_Ain_mem = 1'b1;
                                                else
                                                    forward_Ain_mem = 1'b0;
                                            end
                                default : forward_Ain_mem = 1'b0;
                            endcase
                        end
        default : forward_Ain_mem = 1'b0;
    endcase
end
/*          RS dependent 2nd next instruction           */

/*          RS dependent 3rd next instruction           */
always@(*)
begin
    case (IF_inst[`opcode])
        `ALU_INST, `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `SW, `SHW, `SB, `LW, `LHW, `LB, `BEQ, `BNEQ : 
                        begin
                            case (MEM_inst[`opcode])
                                `ALU_INST : 
                                            begin
                                                case (MEM_inst[`func])
                                                    `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                begin
                                                                    if(MEM_inst[`rd] == IF_inst[`rs])
                                                                        forward_Ain_wb = 1'b1;
                                                                    else
                                                                        forward_Ain_wb = 1'b0;
                                                                end
                                                    `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                begin
                                                                    if(MEM_inst[`rt] == IF_inst[`rs])
                                                                        forward_Ain_wb = 1'b1;
                                                                    else
                                                                        forward_Ain_wb = 1'b0;
                                                                end
                                                
                                                    default : forward_Ain_wb = 1'b0;
                                                endcase
                                            end
                                `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                                            begin
                                                if(MEM_inst[`rt] == IF_inst[`rs])
                                                    forward_Ain_wb = 1'b1;
                                                else
                                                    forward_Ain_wb = 1'b0;
                                            end
                                default : forward_Ain_wb = 1'b0;
                            endcase
                        end
        default : forward_Ain_wb = 1'b0;
    endcase
end
/*          RS dependent 3rd next instruction           */

/*          RT dependent next instruction       */
always@(*)
begin
    case (ID_inst[`opcode])
        `ALU_INST : 
                    begin
                        case(ID_inst[`func])
                            `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :    
                                    begin
                                        case (EX_inst[`opcode])
                                            `ALU_INST : 
                                                        begin
                                                            case (EX_inst[`func])
                                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                            begin
                                                                                if(EX_inst[`rd] == ID_inst[`rt])
                                                                                    forward_Bin_ex = 1'b1;
                                                                                else
                                                                                    forward_Bin_ex = 1'b0;
                                                                            end
                                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                            begin
                                                                                if(EX_inst[`rt] == ID_inst[`rt])
                                                                                    forward_Bin_ex = 1'b1;
                                                                                else
                                                                                    forward_Bin_ex = 1'b0;
                                                                            end
                                                            
                                                                default : forward_Bin_ex = 1'b0;
                                                            endcase
                                                        end
                                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                                        begin
                                                            if(EX_inst[`rt] == ID_inst[`rt])
                                                                forward_Bin_ex = 1'b1;
                                                            else
                                                                forward_Bin_ex = 1'b0;
                                                        end
                                            default : forward_Bin_ex = 1'b0;
                                        endcase
                                    end

                            default : forward_Bin_ex = 1'b0;
                        endcase
                    end
        `BEQ, `BNEQ :      
                    begin
                        case (EX_inst[`opcode])
                            `ALU_INST : 
                                        begin
                                            case (EX_inst[`func])
                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                            begin
                                                                if(EX_inst[`rd] == ID_inst[`rt])
                                                                    forward_Bin_ex = 1'b1;
                                                                else
                                                                    forward_Bin_ex = 1'b0;
                                                            end
                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                            begin
                                                                if(EX_inst[`rt] == ID_inst[`rt])
                                                                    forward_Bin_ex = 1'b1;
                                                                else
                                                                    forward_Bin_ex = 1'b0;
                                                            end
                                            
                                                default : forward_Bin_ex = 1'b0;
                                            endcase
                                        end
                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV : 
                                        begin
                                            if(EX_inst[`rt] == ID_inst[`rt])
                                                forward_Bin_ex = 1'b1;
                                            else
                                                forward_Bin_ex = 1'b0;
                                        end
                            default : forward_Bin_ex = 1'b0;
                        endcase
                    end
        default : forward_Bin_ex = 1'b0;
    endcase
end
/*          RT dependent next instruction       */

/*          RT dependent 2nd next instruction           */
always@(*)
begin
    case (ID_inst[`opcode]) 
        `ALU_INST : 
                    begin
                        case(ID_inst[`func])
                            `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR : 
                                    begin
                                        case (MEM_inst[`opcode])
                                            `ALU_INST : 
                                                        begin
                                                            case (MEM_inst[`func])
                                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                            begin
                                                                                if(MEM_inst[`rd] == ID_inst[`rt])
                                                                                    forward_Bin_mem = 1'b1;
                                                                                else
                                                                                    forward_Bin_mem = 1'b0;
                                                                            end
                                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                            begin
                                                                                if(MEM_inst[`rt] == ID_inst[`rt])
                                                                                    forward_Bin_mem = 1'b1;
                                                                                else
                                                                                    forward_Bin_mem = 1'b0;
                                                                            end
                                                            
                                                                default : forward_Bin_mem = 1'b0;
                                                            endcase
                                                        end
                                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                                                        begin
                                                            if(MEM_inst[`rt] == ID_inst[`rt])
                                                                forward_Bin_mem = 1'b1;
                                                            else
                                                                forward_Bin_mem = 1'b0;
                                                        end
                                            default : forward_Bin_mem = 1'b0;
                                        endcase
                                    end

                            default : forward_Bin_ex = 1'b0;
                        endcase
                    end
        `BEQ, `BNEQ :  
                    begin
                        case (MEM_inst[`opcode])
                            `ALU_INST : 
                                        begin
                                            case (MEM_inst[`func])
                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                            begin
                                                                if(MEM_inst[`rd] == ID_inst[`rt])
                                                                    forward_Bin_mem = 1'b1;
                                                                else
                                                                    forward_Bin_mem = 1'b0;
                                                            end
                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                            begin
                                                                if(MEM_inst[`rt] == ID_inst[`rt])
                                                                    forward_Bin_mem = 1'b1;
                                                                else
                                                                    forward_Bin_mem = 1'b0;
                                                            end
                                            
                                                default : forward_Bin_mem = 1'b0;
                                            endcase
                                        end
                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                                        begin
                                            if(MEM_inst[`rt] == ID_inst[`rt])
                                                forward_Bin_mem = 1'b1;
                                            else
                                                forward_Bin_mem = 1'b0;
                                        end
                            default : forward_Bin_mem = 1'b0;
                        endcase
                    end
        default : forward_Bin_mem = 1'b0;
    endcase
end
/*          RT dependent 2nd next instruction           */

/*          RT dependent 3rd next instruction           */
always@(*)
begin
    case (IF_inst[`opcode])
        `ALU_INST : 
                    begin
                        case(IF_inst[`func])
                            `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR : 
                                    begin
                                        case (MEM_inst[`opcode])
                                            `ALU_INST : 
                                                        begin
                                                            case (MEM_inst[`func])
                                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                                            begin
                                                                                if(MEM_inst[`rd] == IF_inst[`rt])
                                                                                    forward_Bin_wb = 1'b1;
                                                                                else
                                                                                    forward_Bin_wb = 1'b0;
                                                                            end
                                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                                            begin
                                                                                if(MEM_inst[`rt] == IF_inst[`rt])
                                                                                    forward_Bin_wb = 1'b1;
                                                                                else
                                                                                    forward_Bin_wb = 1'b0;
                                                                            end
                                                            
                                                                default : forward_Bin_wb = 1'b0;
                                                            endcase
                                                        end
                                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                                                        begin
                                                            if(MEM_inst[`rt] == IF_inst[`rt])
                                                                forward_Bin_wb = 1'b1;
                                                            else
                                                                forward_Bin_wb = 1'b0;
                                                        end
                                            default : forward_Bin_wb = 1'b0;
                                        endcase
                                    end

                            default : forward_Bin_ex = 1'b0;
                        endcase
                    end
        `BEQ, `BNEQ :      
                    begin
                        case (MEM_inst[`opcode])
                            `ALU_INST : 
                                        begin
                                            case (MEM_inst[`func])
                                                `ALU_ADD, `ALU_SUB, `ALU_MUL, `ALU_DIV, `ALU_ADDU, `ALU_SUBU, `ALU_SEQ, `ALU_SLT, `ALU_SLE, `ALU_AND, `ALU_OR, `ALU_NAND, `ALU_NOR, `ALU_XOR :  
                                                            begin
                                                                if(MEM_inst[`rd] == IF_inst[`rt])
                                                                    forward_Bin_wb = 1'b1;
                                                                else
                                                                    forward_Bin_wb = 1'b0;
                                                            end
                                                `ALU_INV, `ALU_LSHT, `ALU_RSHA, `ALU_RSHT, `ALU_LSHA, `ALU_LROT, `ALU_RROT :
                                                            begin
                                                                if(MEM_inst[`rt] == IF_inst[`rt])
                                                                    forward_Bin_wb = 1'b1;
                                                                else
                                                                    forward_Bin_wb = 1'b0;
                                                            end
                                            
                                                default : forward_Bin_wb = 1'b0;
                                            endcase
                                        end
                            `ADDI, `SUBI, `MULI, `DIVI, `ANDI, `ORI, `NANDI, `NORI, `XORI, `MOV, `LW, `LHW, `LB : 
                                        begin
                                            if(MEM_inst[`rt] == IF_inst[`rt])
                                                forward_Bin_wb = 1'b1;
                                            else
                                                forward_Bin_wb = 1'b0;
                                        end
                            default : forward_Bin_wb = 1'b0;
                        endcase
                    end           
        default : forward_Bin_wb = 1'b0;
    endcase
end
/*          RT dependent 3rd next instruction           */
/*          DATA HAZARD CONTROL UNIT        */
endmodule
 
            
