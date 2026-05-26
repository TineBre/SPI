// -----------------------------------------------------------------------------
// Modul: spiModule (Osnovni SPI krmilnik)
// Implementira FSM z stanji IDLE, READ, WRITE za SPI način 0
// -----------------------------------------------------------------------------
module spiModule (
    input logic clk,
    input logic rst,
    input logic [7:0] data_in,
    input logic spi_miso,
    input logic start,
    input logic [15:0] limit,
    output logic spi_clk,
    output logic spi_mosi,
    output logic done,
    output logic [7:0] data_out
);

    typedef enum logic [1:0] {
        IDLE,
        READ,
        WRITE
    } state_t;
    
    state_t current_state, next_state;

    logic done_next, spi_clk_next, spi_mosi_next;
    logic [15:0] clk_tick_cnt, clk_tick_cnt_next;
    logic [3:0] symbol_cnt, symbol_cnt_next;
    logic [7:0] B_in, B_in_next;
    logic [7:0] B_out, B_out_next;

    always_ff @(posedge clk) begin
        if (rst) begin
            current_state <= IDLE;
            clk_tick_cnt <= 0;
            symbol_cnt <= 0;
            B_in <= 0;
            B_out <= 0;
            spi_clk <= 0;
            spi_mosi <= 0;
            done <= 0;
        end else begin
            current_state <= next_state;
            clk_tick_cnt <= clk_tick_cnt_next;
            symbol_cnt <= symbol_cnt_next;
            B_in <= B_in_next;
            B_out <= B_out_next;
            spi_clk <= spi_clk_next;
            spi_mosi <= spi_mosi_next;
            done <= done_next;
        end
    end

    always_comb begin
        next_state = current_state;
        clk_tick_cnt_next = clk_tick_cnt;
        symbol_cnt_next = symbol_cnt;
        B_in_next = B_in;
        B_out_next = B_out;
        
        done_next = 1'b0;
        spi_clk_next = spi_clk;
        spi_mosi_next = spi_mosi;
        
        case (current_state)
            IDLE: begin
                spi_clk_next = 1'b0;
                if (start) begin
                    clk_tick_cnt_next = 0;
                    symbol_cnt_next = 0;
                    B_out_next = data_in;
                    B_in_next = 0;
                    next_state = READ;
                end
            end
            
            READ: begin
                spi_clk_next = 1'b0;
                spi_mosi_next = B_out[7];
                
                if (clk_tick_cnt == limit - 1) begin
                    if (symbol_cnt == 8) begin // Popravek iz errate
                        done_next = 1'b1;
                        next_state = IDLE;
                    end else begin
                        B_in_next = {B_in[6:0], spi_miso}; // Zajem MISO
                        clk_tick_cnt_next = 0;
                        symbol_cnt_next = symbol_cnt + 1;
                        next_state = WRITE;
                    end
                end else begin
                    clk_tick_cnt_next = clk_tick_cnt + 1;
                end
            end
            
            WRITE: begin
                spi_clk_next = 1'b1;
                spi_mosi_next = B_out[7];
                
                if (clk_tick_cnt == limit - 1) begin
                    B_out_next = {B_out[6:0], 1'b0}; // Pomik izhoda
                    clk_tick_cnt_next = 0;
                    next_state = READ;
                end else begin
                    clk_tick_cnt_next = clk_tick_cnt + 1;
                end
            end
            
            default: next_state = IDLE;
        endcase
    end
    
    assign data_out = B_in;
    
endmodule
