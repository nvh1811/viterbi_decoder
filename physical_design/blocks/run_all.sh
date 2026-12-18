#!/usr/bin/env bash
# =====================================================================
# CHAY TU DONG LAYOUT HARD MACRO CHO CAC KHOI CON (CADENCE INNOVUS 23.x)
# Cach dung (dung tai thu muc goc Viterbi_decoder/):
#   bash physical_design/blocks/run_all.sh            -> chay 4 khoi con lai (ctrl, met_upd, sur_mem, trb)
#   bash physical_design/blocks/run_all.sh all        -> chay ca 5 khoi (gom ca in_buf)
#   bash physical_design/blocks/run_all.sh ctrl trb   -> chay rieng cac khoi chi dinh
# =====================================================================

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [ $# -eq 0 ]; then
    BLOCKS=("ctrl" "met_upd" "sur_mem" "trb")
elif [ "$1" = "all" ]; then
    BLOCKS=("ctrl" "in_buf" "met_upd" "sur_mem" "trb")
else
    BLOCKS=("$@")
fi

# Chuyen line ending sang LF neu may co dos2unix
if command -v dos2unix >/dev/null 2>&1; then
    dos2unix -q "${ROOT_DIR}/physical_design/blocks/run_block_common.tcl" \
                "${ROOT_DIR}/physical_design/blocks"/*/scripts/*.tcl \
                "${ROOT_DIR}/physical_design/blocks"/*/scripts/mmmc.view 2>/dev/null || true
fi

for BLK in "${BLOCKS[@]}"; do
    BLK_DIR="${ROOT_DIR}/physical_design/blocks/${BLK}"
    if [ ! -d "${BLK_DIR}" ]; then
        echo "[ERROR] Khong tim thay thu muc: ${BLK_DIR}"
        continue
    fi

    echo "=================================================================="
    echo ">>> DANG CHAY INNOVUS AUTO-LAYOUT CHO KHOI: ${BLK}"
    echo "=================================================================="

    (
        cd "${BLK_DIR}" || exit 1
        innovus -stylus -files scripts/run.tcl

        # Don file rac tam cua Innovus sau khi chay xong
        rm -rf collectGenusLibrary.log *.rpt *.rpt.old innovus.cmd* innovus.log* \
               rc_model.bin streamOut.map timingReports reports/drc_check_1.rpt
        rm -f ../../macros/lib/model.asrt*
    )
done

echo ""
echo "=================================================================="
echo "  TONG KET KIEM TRA CAC KHOI MACRO DA CHAY"
echo "=================================================================="
printf "%-10s | %-12s | %-12s | %-14s | %-10s | %-10s | %-10s\n" \
       "BLOCK" "DRC_VIOLS" "SLACK(ns)" "MACRO_SIZE" "AREA(um2)" "OBS_MET5" "FF_VOLT"
echo "--------------------------------------------------------------------------------"

TOT_AREA="0"
for BLK in ctrl in_buf met_upd sur_mem trb; do
    RPT_DIR="${ROOT_DIR}/physical_design/blocks/${BLK}/reports"
    LEF_FILE="${ROOT_DIR}/physical_design/macros/lef/${BLK}.lef"
    FF_LIB="${ROOT_DIR}/physical_design/macros/lib/${BLK}_ff.lib"

    DRC="N/A"
    if [ -f "${RPT_DIR}/report_drc.rpt" ]; then
        if grep -q "No DRC violations were found" "${RPT_DIR}/report_drc.rpt"; then
            DRC="0 Viols"
        else
            DRC=$(grep -m1 -E "Total Violations|Verification Complete" "${RPT_DIR}/report_drc.rpt" | xargs)
        fi
    fi

    SLK="N/A"
    if [ -f "${RPT_DIR}/report_timing.rpt" ]; then
        SLK=$(grep -m1 "Slack:=" "${RPT_DIR}/report_timing.rpt" | awk '{print $2}')
    fi

    SZ="N/A"
    MAREA="N/A"
    MET5="N/A"
    if [ -f "${LEF_FILE}" ]; then
        SZ=$(grep -m1 "SIZE " "${LEF_FILE}" | awk '{printf "%.1fx%.1f", $2, $4}')
        MAREA=$(grep -m1 "SIZE " "${LEF_FILE}" | awk '{printf "%.1f", $2 * $4}')
        TOT_AREA=$(awk -v a="${TOT_AREA}" -v b="${MAREA}" 'BEGIN{printf "%.1f", a + b}')
        if grep -q "LAYER met5" "${LEF_FILE}"; then
            MET5="BLOCKED!"
        else
            MET5="OK(free)"
        fi
    fi

    FFV="N/A"
    if [ -f "${FF_LIB}" ]; then
        FFV=$(grep -m1 "nom_voltage" "${FF_LIB}" | awk '{print $3}' | tr -d ';')
    fi

    printf "%-10s | %-12s | %-12s | %-14s | %-10s | %-10s | %-10s\n" \
           "${BLK}" "${DRC}" "${SLK}" "${SZ}" "${MAREA}" "${MET5}" "${FFV}"
done
echo "--------------------------------------------------------------------------------"
echo "  TONG DIEN TICH 5 HARD MACRO (LEF): ${TOT_AREA} um2 (Chi tieu <= 7000 um2)"
echo "================================================================================"
