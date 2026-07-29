
`define MASTER_MONITOR

class axi_m_monitor#(int WIDTH=32,SIZE=3) extends uvm_monitor;//#(axi_transaction#(WIDTH,SIZE));

    `uvm_component_param_utils(axi_m_monitor#(WIDTH,SIZE))
    virtual axi_intf#(WIDTH,SIZE) intf;
    uvm_analysis_port#(axi_transaction#(WIDTH,SIZE)) mon2sb_port1;
    uvm_analysis_port#(axi_transaction#(WIDTH,SIZE)) mon2sb_port2;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        mon2sb_port1 = new("mon2sb_port1",this);
		mon2sb_port2 = new("mon2sb_port2",this);
    endfunction
    
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if(!uvm_config_db#(virtual axi_intf#(WIDTH,SIZE))::get(this, "", "intf", intf))
        `uvm_fatal("NO_VIF","virtual interface not found");
    endfunction
    
    
    virtual task run_phase(uvm_phase phase);
	fork 
        collect_trans();   
	join
    endtask
    
task collect_trans();
		fork
			collect_read_data();
			collect_write_data();
		join
endtask

task collect_read_data();
	axi_transaction#(WIDTH,SIZE) tx;
	forever begin
		@(posedge intf.clk iff (intf.M_RREADY[0] && intf.M_RVALID[0]) ||
		 (intf.M_RREADY[1] && intf.M_RVALID[1]) ||
		 (intf.M_RREADY[2] && intf.M_RVALID[2]));
		tx = axi_transaction#(WIDTH,SIZE)::type_id::create("read_tx");
		tx.M_RID = intf.M_RID;
		tx.M_RDATA = intf.M_RDATA;
		tx.M_RRESP = intf.M_RRESP;
		tx.M_RLAST = intf.M_RLAST;
		mon2sb_port2.write(tx);
	end
endtask

task collect_write_data();
	axi_transaction#(WIDTH,SIZE) tx;
	forever begin
		@(posedge intf.clk iff (intf.S_WREADY[0] && intf.S_WVALID[0]) ||
		 (intf.S_WREADY[1] && intf.S_WVALID[1]) ||
		 (intf.S_WREADY[2] && intf.S_WVALID[2]));
		tx = axi_transaction#(WIDTH,SIZE)::type_id::create("write_tx");
		tx.S_WID = intf.S_WID;
		tx.S_WDATA = intf.S_WDATA;
		tx.S_WSTRB = intf.S_WSTRB;
		tx.S_WLAST = intf.S_WLAST;
		tx.S_AWADDR = intf.S_AWADDR;
		mon2sb_port1.write(tx);
	end
endtask
     
endclass


