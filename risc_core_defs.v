/*     Configuration Definitions    */
`define start_addr 8
/*     Configuration Definitions    */

/*      Instruction Definitions     */
`define opcode 31:26
`define rs 25:21
`define rt 20:16
`define rd 15:11
`define shamt 10:6
`define func 5:0 
`define immd 15:0
/*      Instruction Definitions     */
     
/*          3-Reg Definitions       */
`define NOP 6'b000000       // NO Operation
`define ALU_INST 6'b100000  // ALU OPCODE
`define ALU_NOP 6'b000000 	// NO Operation func_code
`define ALU_ADD 6'b000001   // Addition
`define ALU_SUB 6'b000010   // Subtraction
`define ALU_ADDU 6'b000011  // Unsigned Addition
`define ALU_SUBU 6'b000100  // Unsigned Subtraction
`define ALU_MUL 6'b000101   // Multiplication
`define ALU_DIV 6'b000110   // Division
`define ALU_AND 6'b000111   // Logical AND
`define ALU_OR 6'b001000    // Logical OR
`define ALU_INV 6'b001001   // Logical NOT
`define ALU_NAND 6'b001010  // Logical NAND
`define ALU_NOR 6'b001011   // Logical NOR
`define ALU_XOR 6'b001100   // Logical XOR
`define ALU_SEQ 6'b001101   // Set Equals
`define ALU_SLT 6'b001110   // Set Less Than
`define ALU_SLE 6'b001111   // Set Less than Equals
`define ALU_LSHT 6'b010000  // Left Shift
`define ALU_LROT 6'b010001  // Left Rotate
`define ALU_RSHT 6'b010010  // Right Shift
`define ALU_RROT 6'b010011  // Right Rotate
`define ALU_LSHA 6'b010100  // Left Shift Arithmetic
`define ALU_RSHA 6'b010101  // Right Shift Arithmetic
/*          3-Reg Definitions       */

/*          2-Reg Definitions       */
`define MOV 6'b000001       // Move data between GPRs
`define ADDI 6'b000010		// Add Immediate
`define SUBI 6'b000011		// Subtract Immediate
`define MULI 6'b000100		// Multiply Immediate
`define DIVI 6'b000101		// Divide Immediate
`define ANDI 6'b000110		// Logical AND Immediate
`define ORI 6'b000111		// Logical OR Immediate
`define NANDI 6'b001000		// Logical NAND Immediate
`define NORI 6'b001001		// Logical NOR Immediate
`define XORI 6'b001010		// Logical XOR Immediate
`define LW 6'b001011		// Load word from data memory
`define LHW 6'b001100		// Load half word from data memory
`define LB 6'b001101		// Load byte from data memory
`define SW 6'b001110		// Store word into data memory
`define SHW 6'b001111		// Store half bute into data memory
`define SB 6'b010000		// Store byte into data memory
`define BEQ 6'b010001		// Branch if equals
`define BNEQ 6'b010010		// Branch if not equals
/*          2-Reg Definitions       */

/*          0-REG Definitions       */
`define JMP 6'b100001
`define JAL 6'b100010
`define HLT 6'b111111
/*          0-REG Definitions       */
