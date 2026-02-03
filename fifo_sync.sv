module fifo_sync #(
    parameter DATA_WIDTH = 8,
    parameter FIFO_DEPTH = 16, // Nên chọn lũy thừa của 2 (8, 16, 32...)
    parameter ADDR_WIDTH = $clog2(FIFO_DEPTH)//4bit
)(
    input  wire                   clk,
    input  wire                   rst_n,
    
    // Giao tiếp ghi (Write Interface)
    input  wire                   wr_en,
    input  wire [DATA_WIDTH-1:0]  din,//7bit
    output wire                   full,
    
    // Giao tiếp đọc (Read Interface)
    input  wire                   rd_en,
    output reg  [DATA_WIDTH-1:0]  dout,//7bit
    output wire                   empty,
    
    // Trạng thái (Status)
    output reg  [ADDR_WIDTH:0]    fifo_count//5bit
);

    // Bộ nhớ nội bộ
    reg [DATA_WIDTH-1:0] mem [0:FIFO_DEPTH-1];
    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;

    // Logic quản lý Cờ (Flags)
    assign full  = (fifo_count == FIFO_DEPTH);
    assign empty = (fifo_count == 0);

    // 1. Quản lý con trỏ và dữ liệu
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 0;
            rd_ptr <= 0;
            dout   <= 0;
        end else begin
            // Ghi dữ liệu
            if (wr_en && !full) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 1'b1;
            end
            
            // Đọc dữ liệu (Standard FIFO: trễ 1 cycle sau rd_en)
            if (rd_en && !empty) begin
                dout   <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 1'b1;
            end
        end
    end

    // 2. Quản lý bộ đếm fifo_count (Cực kỳ quan trọng để debug và điều khiển)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fifo_count <= 0;
        end else begin
            case ({wr_en && !full, rd_en && !empty})
                2'b10: fifo_count <= fifo_count + 1'b1; // Chỉ ghi
                2'b01: fifo_count <= fifo_count - 1'b1; // Chỉ đọc
                default: fifo_count <= fifo_count;      // Không làm gì hoặc vừa ghi vừa đọc
            endcase
        end
    end

endmodule
