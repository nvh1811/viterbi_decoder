
//input ports
add mapped point clk clk -type PI PI
add mapped point rstn rstn -type PI PI
add mapped point viterbi_enable viterbi_enable -type PI PI
add mapped point input_data[15] input_data[15] -type PI PI
add mapped point input_data[14] input_data[14] -type PI PI
add mapped point input_data[13] input_data[13] -type PI PI
add mapped point input_data[12] input_data[12] -type PI PI
add mapped point input_data[11] input_data[11] -type PI PI
add mapped point input_data[10] input_data[10] -type PI PI
add mapped point input_data[9] input_data[9] -type PI PI
add mapped point input_data[8] input_data[8] -type PI PI
add mapped point input_data[7] input_data[7] -type PI PI
add mapped point input_data[6] input_data[6] -type PI PI
add mapped point input_data[5] input_data[5] -type PI PI
add mapped point input_data[4] input_data[4] -type PI PI
add mapped point input_data[3] input_data[3] -type PI PI
add mapped point input_data[2] input_data[2] -type PI PI
add mapped point input_data[1] input_data[1] -type PI PI
add mapped point input_data[0] input_data[0] -type PI PI

//output ports
add mapped point output_data[7] output_data[7] -type PO PO
add mapped point output_data[6] output_data[6] -type PO PO
add mapped point output_data[5] output_data[5] -type PO PO
add mapped point output_data[4] output_data[4] -type PO PO
add mapped point output_data[3] output_data[3] -type PO PO
add mapped point output_data[2] output_data[2] -type PO PO
add mapped point output_data[1] output_data[1] -type PO PO
add mapped point output_data[0] output_data[0] -type PO PO
add mapped point output_done output_done -type PO PO

//inout ports




//Sequential Pins
add mapped point u_met_upd/pm01[3]/q u_met_upd_pm01_reg[3]/Q -type DFF DFF
add mapped point u_met_upd/pm11[3]/q u_met_upd_pm11_reg[3]/Q -type DFF DFF
add mapped point u_met_upd/pm01[0]/q u_met_upd_pm01_reg[0]/Q -type DFF DFF
add mapped point u_met_upd/pm01[2]/q u_met_upd_pm01_reg[2]/Q -type DFF DFF
add mapped point u_met_upd/pm01[1]/q u_met_upd_pm01_reg[1]/Q -type DFF DFF
add mapped point u_met_upd/pm01[4]/q u_met_upd_pm01_reg[4]/Q -type DFF DFF
add mapped point u_met_upd/pm11[2]/q u_met_upd_pm11_reg[2]/Q -type DFF DFF
add mapped point u_met_upd/pm11[0]/q u_met_upd_pm11_reg[0]/Q -type DFF DFF
add mapped point u_met_upd/pm11[4]/q u_met_upd_pm11_reg[4]/Q -type DFF DFF
add mapped point u_met_upd/pm11[1]/q u_met_upd_pm11_reg[1]/Q -type DFF DFF
add mapped point u_met_upd/pm00[4]/q u_met_upd_pm00_reg[4]/Q -type DFF DFF
add mapped point u_met_upd/pm00[0]/q u_met_upd_pm00_reg[0]/Q -type DFF DFF
add mapped point u_met_upd/pm00[1]/q u_met_upd_pm00_reg[1]/Q -type DFF DFF
add mapped point u_met_upd/pm00[2]/q u_met_upd_pm00_reg[2]/Q -type DFF DFF
add mapped point u_met_upd/pm00[3]/q u_met_upd_pm00_reg[3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[4][1]/q u_sur_mem_sur_arr_reg[4][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[3][1]/q u_sur_mem_sur_arr_reg[3][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[2][1]/q u_sur_mem_sur_arr_reg[2][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[1][1]/q u_sur_mem_sur_arr_reg[1][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[0][1]/q u_sur_mem_sur_arr_reg[0][1]/Q -type DFF DFF
add mapped point u_met_upd/pm10[0]/q u_met_upd_pm10_reg[0]/Q -type DFF DFF
add mapped point u_met_upd/pm10[1]/q u_met_upd_pm10_reg[1]/Q -type DFF DFF
add mapped point u_met_upd/pm10[3]/q u_met_upd_pm10_reg[3]/Q -type DFF DFF
add mapped point u_met_upd/pm10[2]/q u_met_upd_pm10_reg[2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[5][1]/q u_sur_mem_sur_arr_reg[5][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[7][1]/q u_sur_mem_sur_arr_reg[7][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[6][1]/q u_sur_mem_sur_arr_reg[6][1]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[2][3]/q u_sur_mem_sur_arr_reg[2][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[0][3]/q u_sur_mem_sur_arr_reg[0][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[1][3]/q u_sur_mem_sur_arr_reg[1][3]/Q -type DFF DFF
add mapped point u_met_upd/pm10[4]/q u_met_upd_pm10_reg[4]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[4][3]/q u_sur_mem_sur_arr_reg[4][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[7][3]/q u_sur_mem_sur_arr_reg[7][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[5][3]/q u_sur_mem_sur_arr_reg[5][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[6][3]/q u_sur_mem_sur_arr_reg[6][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[3][3]/q u_sur_mem_sur_arr_reg[3][3]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[4][0]/q u_sur_mem_sur_arr_reg[4][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[2][0]/q u_sur_mem_sur_arr_reg[2][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[3][0]/q u_sur_mem_sur_arr_reg[3][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[7][0]/q u_sur_mem_sur_arr_reg[7][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[1][0]/q u_sur_mem_sur_arr_reg[1][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[5][0]/q u_sur_mem_sur_arr_reg[5][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[6][0]/q u_sur_mem_sur_arr_reg[6][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[0][0]/q u_sur_mem_sur_arr_reg[0][0]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[0][2]/q u_sur_mem_sur_arr_reg[0][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[2][2]/q u_sur_mem_sur_arr_reg[2][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[6][2]/q u_sur_mem_sur_arr_reg[6][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[4][2]/q u_sur_mem_sur_arr_reg[4][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[5][2]/q u_sur_mem_sur_arr_reg[5][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[7][2]/q u_sur_mem_sur_arr_reg[7][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[3][2]/q u_sur_mem_sur_arr_reg[3][2]/Q -type DFF DFF
add mapped point u_sur_mem/sur_arr[1][2]/q u_sur_mem_sur_arr_reg[1][2]/Q -type DFF DFF
add mapped point u_trb/tb_st[1]/q u_trb_tb_st_reg[1]/Q -type DFF DFF
add mapped point u_trb/tb_st[0]/q u_trb_tb_st_reg[0]/Q -type DFF DFF
add mapped point u_ctrl/in_buf_sur_mem_fwd_cnt[1]/q u_ctrl_in_buf_sur_mem_fwd_cnt_reg[1]/Q -type DFF DFF
add mapped point u_ctrl/sur_mem_trb_tb_cnt[1]/q u_ctrl_sur_mem_trb_tb_cnt_reg[1]/Q -type DFF DFF
add mapped point u_trb/work_reg[1]/q u_trb_work_reg_reg[1]/Q -type DFF DFF
add mapped point u_trb/work_reg[5]/q u_trb_work_reg_reg[5]/Q -type DFF DFF
add mapped point u_trb/work_reg[0]/q u_trb_work_reg_reg[0]/Q -type DFF DFF
add mapped point u_trb/work_reg[3]/q u_trb_work_reg_reg[3]/Q -type DFF DFF
add mapped point u_trb/work_reg[4]/q u_trb_work_reg_reg[4]/Q -type DFF DFF
add mapped point u_ctrl/in_buf_sur_mem_fwd_cnt[2]/q u_ctrl_in_buf_sur_mem_fwd_cnt_reg[2]/Q -type DFF DFF
add mapped point u_trb/work_reg[7]/q u_trb_work_reg_reg[7]/Q -type DFF DFF
add mapped point u_trb/work_reg[6]/q u_trb_work_reg_reg[6]/Q -type DFF DFF
add mapped point u_ctrl/sur_mem_trb_tb_cnt[0]/q u_ctrl_sur_mem_trb_tb_cnt_reg[0]/Q -type DFF DFF
add mapped point u_ctrl/in_buf_sur_mem_fwd_cnt[0]/q u_ctrl_in_buf_sur_mem_fwd_cnt_reg[0]/Q -type DFF DFF
add mapped point u_ctrl/sur_mem_trb_tb_cnt[2]/q u_ctrl_sur_mem_trb_tb_cnt_reg[2]/Q -type DFF DFF
add mapped point u_trb/work_reg[2]/q u_trb_work_reg_reg[2]/Q -type DFF DFF
add mapped point u_ctrl/cur_st[1]/q u_ctrl_cur_st_reg[1]/Q -type DFF DFF
add mapped point u_ctrl/cur_st[0]/q u_ctrl_cur_st_reg[0]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[5]/q u_in_buf_frm_reg_reg[5]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[4]/q u_in_buf_frm_reg_reg[4]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[1]/q u_in_buf_frm_reg_reg[1]/Q -type DFF DFF
add mapped point u_trb/output_data[1]/q u_trb_output_data_reg[1]/Q -type DFF DFF
add mapped point u_trb/output_data[3]/q u_trb_output_data_reg[3]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[6]/q u_in_buf_frm_reg_reg[6]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[10]/q u_in_buf_frm_reg_reg[10]/Q -type DFF DFF
add mapped point u_trb/output_data[6]/q u_trb_output_data_reg[6]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[11]/q u_in_buf_frm_reg_reg[11]/Q -type DFF DFF
add mapped point u_trb/output_data[7]/q u_trb_output_data_reg[7]/Q -type DFF DFF
add mapped point u_trb/output_data[5]/q u_trb_output_data_reg[5]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[7]/q u_in_buf_frm_reg_reg[7]/Q -type DFF DFF
add mapped point u_trb/output_data[2]/q u_trb_output_data_reg[2]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[15]/q u_in_buf_frm_reg_reg[15]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[9]/q u_in_buf_frm_reg_reg[9]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[8]/q u_in_buf_frm_reg_reg[8]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[0]/q u_in_buf_frm_reg_reg[0]/Q -type DFF DFF
add mapped point u_trb/output_data[4]/q u_trb_output_data_reg[4]/Q -type DFF DFF
add mapped point u_trb/output_data[0]/q u_trb_output_data_reg[0]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[2]/q u_in_buf_frm_reg_reg[2]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[12]/q u_in_buf_frm_reg_reg[12]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[3]/q u_in_buf_frm_reg_reg[3]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[13]/q u_in_buf_frm_reg_reg[13]/Q -type DFF DFF
add mapped point u_in_buf/frm_reg[14]/q u_in_buf_frm_reg_reg[14]/Q -type DFF DFF
add mapped point u_ctrl/cur_st[2]/q u_ctrl_cur_st_reg[2]/Q -type DFF DFF
add mapped point u_ctrl/output_done/q u_ctrl_output_done_reg/Q -type DFF DFF



//Black Boxes



//Empty Modules as Blackboxes
