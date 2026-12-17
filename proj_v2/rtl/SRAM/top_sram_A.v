module top_sram_A(
    input clk,
    input rst_n,

    input [2:0] layer_sel,
    input [1:0] data_sel,
    input       pass_id,
    input       start,
    output      busy,
    output      done,

    // Read path from SRAM_A to conv / pool pipeline.
    input        data_ready,
    output [31:0] read_data,
    output        data_valid,
    output        data_last,

    // Write path from pool pipeline back to SRAM_A.
    output               pool_ready,
    input signed [31:0]  pool_data,
    input                pool_valid
);

localparam ADDR_WIDTH = 10;

wire [ADDR_WIDTH-1:0] addr;
wire [ADDR_WIDTH-1:0] base_addr;
wire [ADDR_WIDTH-1:0] length;
wire        read_mode;
wire        write_mode;
wire        read_en;
wire        write_en;
wire        addr_step;
wire        txn_done;
wire        pool_ready_int;

reg         read_last_d;
reg         txn_active;

assign addr_step  = read_en | write_en;
assign busy      = txn_active;
assign done      = read_mode ? data_last : (write_en && txn_done);
assign pool_ready = pool_ready_int;
assign data_last  = read_last_d & data_valid;
assign read_en    = txn_active && read_mode  && data_ready;
assign write_en   = txn_active && write_mode && pool_valid;
assign pool_ready_int = txn_active && write_mode;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        read_last_d <= 1'b0;
    else
        read_last_d <= txn_done && read_en;
end

// Assumes the FSM holds layer_sel / data_sel / pass_id stable until txn_done.
always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        txn_active <= 1'b0;
    else if (start)
        txn_active <= (length != {ADDR_WIDTH{1'b0}}) && (read_mode || write_mode);
    else if (txn_done)
        txn_active <= 1'b0;
end

Addr_Gen #(
    .ADDR_WIDTH(ADDR_WIDTH)
) u_addr_gen (
    .clk(clk),
    .rst_n(rst_n),
    .start(start),
    .enable(addr_step),
    .base_addr(base_addr),
    .length(length),
    .addr(addr),
    .done(txn_done)
);

// L2 DATA write interleave: pass0 writes even offsets, pass1 writes odd offsets.
// Addr_Gen outputs base + counter (counter 0..195). Transform to stride-2:
//   addr_final = base + counter*2 + pass_id
// = base + (counter << 1) | pass_id
// This packs pass0 and pass1 data into interleaved positions so L3 can
// read them sequentially as pixel-interleaved 8-channel words.
wire l2_data_write = (layer_sel == 3'd2) && (data_sel == 2'd2) && write_mode;
wire [ADDR_WIDTH-1:0] counter_val = addr - base_addr;
wire [ADDR_WIDTH-1:0] addr_final  = l2_data_write
    ? (base_addr + {counter_val[ADDR_WIDTH-2:0], pass_id})
    : addr;

sram_A_wrapper #(
    .AW(ADDR_WIDTH)
) u_sram_A_wrapper (
    .clk(clk),
    .rst_n(rst_n),
    .write_en(write_en),
    .read_en(read_en),
    .addr(addr_final),
    .write_data(pool_data),
    .read_data(read_data),
    .read_valid(data_valid)
);

sram_A_controller #(
    .ADDR_WIDTH(ADDR_WIDTH)
) u_sram_A_controller(
    .layer_sel(layer_sel),
    .data_sel(data_sel),
    .pass_id(pass_id),
    .base_addr(base_addr),
    .length(length),
    .read_mode(read_mode),
    .write_mode(write_mode)
);

endmodule
