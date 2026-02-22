#!/usr/bin/perl
use strict;
use warnings;

sub hex2binary {
	my $bin;

	if($_[0] eq "0"){
		$bin = "0000";
	}
	elsif($_[0] eq "1"){
		$bin = "0001";
	}
	elsif($_[0] eq "2"){
		$bin = "0010";
	}
	elsif($_[0] eq "3"){
		$bin = "0011";
	}
	elsif($_[0] eq "4"){
		$bin = "0100";
	}
	elsif($_[0] eq "5"){
		$bin = "0101";
	}
	elsif($_[0] eq "6"){
		$bin = "0110";
	}
	elsif($_[0] eq "7"){
		$bin = "0111";
	}
	elsif($_[0] eq "8"){
		$bin = "1000";
	}
	elsif($_[0] eq "9"){
		$bin = "1001";
	}
	elsif($_[0] eq "a"){
		$bin = "1010";
	}
	elsif($_[0] eq "b"){
		$bin = "1011";
	}
	elsif($_[0] eq "c"){
		$bin = "1100";
	}
	elsif($_[0] eq "d"){
		$bin = "1101";
	}
	elsif($_[0] eq "e"){
		$bin = "1110";
	}
	elsif($_[0] eq "f"){
		$bin = "1111";
	}
	else{
		print "CANNOT CONVERT TO HEX VALUE TO BINARY.....";
		print "$_[0]";
		die ".....";
	}
	return $bin;
}

sub hexstring2bin {
	my @hex = @_;
	my $con_bin;
	my $full_bin = "";
	for (my $i =0; $i<scalar(@hex); $i = $i+1){
		$con_bin = hex2binary($hex[$i]);
		$full_bin = $full_bin.$con_bin;
	}
	return $full_bin;
}

sub decimal2binary {
   my $str = unpack("B32", pack("N", shift));
   $str =~ s/^0{27}+(?=\d)//;
   return $str;
}

# Subroutine to process register values in instruction and return its respective binary equilvalent
sub inst_2reg {
	my @values = @_;
	my @reg;
	my $full_reg = "";
	for (my $i =0; $i<scalar(@values); $i = $i+1){
		$values[$i] =~ /(\d+)/;
		$reg[$i] = decimal2binary($1);
		$full_reg = $full_reg.$reg[$i];
	}
	return $full_reg;
}

sub convert_3_reg {
	my @arr = @_;
	my $opcode;
	my $rs = $arr[1];
	my $rt = $arr[2];
	my $rd = $arr[3];
	my $shamt;
	my $func;
	my $full_inst;

	$opcode = unpack("B32", pack("N", $arr[0]));
	$opcode =~ s/^0{26}+(?=\d)//;
	my $reg_codes = inst_2reg($rs, $rt, $rd);
	$shamt = unpack("B32", pack("N", $arr[4]));
	$shamt =~ s/^0{27}+(?=\d)//;
	$func = unpack("B32", pack("N", $arr[5]));
	$func =~ s/^0{26}+(?=\d)//;
	$full_inst = $opcode.$reg_codes.$shamt.$func;

	return $full_inst;
}

sub convert_2_reg {
	my @arr = @_;
	my $opcode;
	my $rs = $arr[1];
	my $rt = $arr[2];
	my $immd;
	my @hex_split;
	my $full_inst;

	$opcode = unpack("B32", pack("N", $arr[0]));
	$opcode =~ s/^0{26}+(?=\d)//;
	my $reg_codes = inst_2reg($rs, $rt);
	@hex_split = split("",$arr[3]);
	$immd = hexstring2bin(@hex_split);
	$full_inst = $opcode.$reg_codes.$immd;

	return $full_inst;
}

# Subroutine to convert the instruction word into 4 bytes of instruction to load into memory
sub convert_0_reg {
	my @arr = @_;
	my $opcode; 
	my $full_inst;
	my $addr;

	$opcode = unpack("B32", pack("N", $arr[0]));
	$opcode =~ s/^0{26}+(?=\d)//;
	$addr = unpack("B32", pack("N", $arr[1]));
   $addr =~ s/^0{6}+(?=\d)//;
	$full_inst = $opcode.$addr;

	return $full_inst
}

sub mem_ready {
	my $code = $_[0];
	my $code3 = substr($code, 0, 8);
	my $code2 = substr($code, 8, 8);
	my $code1 = substr($code, 16, 8);
	my $code0 = substr($code, 24, 8);

	my $sep_code = $code3." ".$code2." ".$code1." ".$code0;
	return $sep_code;
}

sub opcode_update {
	my @inst = @_;
	my $coded_inst;

	if($inst[0] eq "ADD"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "1");
	}
	elsif($inst[0] eq "SUB"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "2");
	}
	elsif($inst[0] eq "ADDU"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "3");
	}
	elsif($inst[0] eq "SUBU"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "4");
	}
	elsif($inst[0] eq "MUL"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "5");
	}
	elsif($inst[0] eq "DIV"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "6");
	}
	elsif($inst[0] eq "AND"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "7");
	}
	elsif($inst[0] eq "OR"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "8");
	}
	elsif($inst[0] eq "INV"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", "0", "9");
	}
	elsif($inst[0] eq "NAND"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "10");
	}
	elsif($inst[0] eq "NOR"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "11");
	}
	elsif($inst[0] eq "XOR"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "12");
	}
	elsif($inst[0] eq "SEQ"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "13");
	}
	elsif($inst[0] eq "SLT"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "14");
	}
	elsif($inst[0] eq "SLE"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[3], $inst[1], "0", "15");
	}
	elsif($inst[0] eq "LSHT"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", $inst[3], "16");
	}
	elsif($inst[0] eq "LROT"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", $inst[3], "17");
	}
	elsif($inst[0] eq "RSHT"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", $inst[3], "18");
	}
	elsif($inst[0] eq "RROT"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", $inst[3], "19");
	}
	elsif($inst[0] eq "LSHA"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", $inst[3], "20");
	}
	elsif($inst[0] eq "RSHA"){
		$coded_inst = convert_3_reg("32", $inst[2], $inst[1], "0", $inst[3], "21");
	}
	elsif($inst[0] eq "MOV"){
		$coded_inst = convert_3_reg("1", $inst[2], $inst[1], "0", "0", "0");
	}
	elsif($inst[0] eq "ADDI"){
		$coded_inst = convert_2_reg("2", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "SUBI"){
		$coded_inst = convert_2_reg("3", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "MULI"){
		$coded_inst = convert_2_reg("4", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "DIVI"){
		$coded_inst = convert_2_reg("5", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "ANDI"){
		$coded_inst = convert_2_reg("6", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "ORI"){
		$coded_inst = convert_2_reg("7", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "NANDI"){
		$coded_inst = convert_2_reg("8", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "NORI"){
		$coded_inst = convert_2_reg("9", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "XORI"){
		$coded_inst = convert_2_reg("10", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "LW"){
		$coded_inst = convert_2_reg("11", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "LHW"){
		$coded_inst = convert_2_reg("12", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "LB"){
		$coded_inst = convert_2_reg("13", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "SW"){
		$coded_inst = convert_2_reg("14", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "SHW"){
		$coded_inst = convert_2_reg("15", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "SB"){
		$coded_inst = convert_2_reg("16", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "BEQ"){
		$coded_inst = convert_2_reg("17", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "BNEQ"){
		$coded_inst = convert_2_reg("18", $inst[2], $inst[1], $inst[3]);
	}
	elsif($inst[0] eq "JMP"){
		$coded_inst = convert_0_reg("33", $inst[1]);
	}
	elsif($inst[0] eq "JAL"){
		$coded_inst = convert_0_reg("34", $inst[1]);
	}
	elsif($inst[0] eq "HLT"){
		$coded_inst = convert_0_reg("63", "0");
	}

	return $coded_inst;
}

#		Main Code 		#
open(f1, "<RISC_CORE.srcs/sim_1/new/program.txt") or die "Couldn't open file program.txt, $!";
#open(f2, ">../RISC_IF/RISC_IF.srcs/sim_1/new/assembly_prog.mem") or die "Couldn't create file assembly_prog.mem, $!";
open(f3, ">RISC_CORE.srcs/sim_1/new/assembly_prog.mem") or die "Couldn't create file assembly_code.mem, $!";

while(<f1>){
	print "INST : $_";
	chomp($_);
	my @line;
	@line = split(" ",$_);
	my $bin_code = opcode_update(@line);
	my $write_bin = mem_ready($bin_code);
	print "$write_bin \n";
	print "\n";
	# print f2 $write_bin;
	# print f2 "\n";
	print f3 $write_bin;
	print f3 "\n";
}

close(f1) or die "Couldn't close the file properly";
#close(f2) or die "Couldn't close the file properly";
close(f3) or die "Couldn't close the file properly";
