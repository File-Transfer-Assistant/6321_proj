module top_sram_A (
  input clk,
  input rst_n,

  input [2:0] layer_sel,
  input [1:0] data_sel,
  input       pass_id,
  input       start,
  output      busy,
  output      done,

  // Read response from SRAM A
  input         data_ready,
  output [31:0] read_data,
  output        data_valid,
  output        data_last,

  // Host preload or L2 writeback
  output               pool_ready,
  input signed [31:0]  pool_data,
  input                pool_valid
);

  localparam ADDR_WIDTH = 10;

  wire [ADDR_WIDTH-1:0] addr;
  wire [ADDR_WIDTH-1:0] base_addr;
  wire [ADDR_WIDTH-1:0] length;
  wire read_mode;
  wire write_mode;
  wire read_en;
  wire write_en;
  wire addr_step;
  wire txn_done;
  wire pool_ready_int;

  reg read_last_d;
  reg txn_active;

  // The final read returns a cycle after the address, when busy is already low.
  // Keep the command stable through data_last because done uses the live read_mode.
  assign addr_step      = read_en | write_en;
  assign busy           = txn_active;
  assign done           = read_mode ? data_last : (write_en && txn_done);
  assign pool_ready     = pool_ready_int;
  assign data_last      = read_last_d & data_valid;
  assign read_en        = txn_active && read_mode  && data_ready;
  assign write_en       = txn_active && write_mode && pool_valid;
  assign pool_ready_int = txn_active && write_mode;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      read_last_d <= 1'b0;
    else
      read_last_d <= txn_done && read_en;
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      txn_active <= 1'b0;
    else if (start)
      txn_active <= (length != {ADDR_WIDTH{1'b0}}) && (read_mode || write_mode);
    else if (txn_done)
      txn_active <= 1'b0;
  end

  Addr_Gen #(
    .ADDR_WIDTH (ADDR_WIDTH)
  ) u_addr_gen (
    .clk       (clk),
    .rst_n     (rst_n),
    .start     (start),
    .enable    (addr_step),
    .base_addr (base_addr),
    .length    (length),
    .addr      (addr),
    .done      (txn_done)
  );

  // The L2 address is 561 + 2*index + pass_id.
  // L3 reads the interleaved words in order.
  wire l2_data_write = (layer_sel == 3'd2) && (data_sel == 2'd2) && write_mode;
  wire [ADDR_WIDTH-1:0] counter_val = addr - base_addr;
  wire [ADDR_WIDTH-1:0] addr_final  = l2_data_write
    ? (base_addr + {counter_val[ADDR_WIDTH-2:0], pass_id})
    : addr;

  sram_A_wrapper #(
    .AW (ADDR_WIDTH)
  ) u_sram_A_wrapper (
    .clk        (clk),
    .rst_n      (rst_n),
    .write_en   (write_en),
    .read_en    (read_en),
    .addr       (addr_final),
    .write_data (pool_data),
    .read_data  (read_data),
    .read_valid (data_valid)
  );

  sram_A_controller #(
    .ADDR_WIDTH (ADDR_WIDTH)
  ) u_sram_A_controller (
    .layer_sel  (layer_sel),
    .data_sel   (data_sel),
    .pass_id    (pass_id),
    .base_addr  (base_addr),
    .length     (length),
    .read_mode  (read_mode),
    .write_mode (write_mode)
  );
endmodule
