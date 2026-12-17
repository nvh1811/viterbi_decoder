#!/usr/bin/env bash
# =====================================================================
# CHAY TU DONG TONG HOP + LAYOUT GHEP 5 HARD MACRO MUC TOP (viterbi_top)
# Cach dung (dung tai thu muc goc Viterbi_decoder/):
#   bash -i physical_design/run_top.sh           -> chay ca Genus Top + Innovus Top
#   bash -i physical_design/run_top.sh layout    -> chi chay Innovus Top (bo qua Genus)
# =====================================================================

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
MODE="${1:-all}"

# Chuyen line ending sang LF neu may co dos2unix
if command -v dos2unix >/dev/null 2>&1; then
    dos2unix -q "${ROOT_DIR}/synthesis/synthesis.tcl" \
                "${ROOT_DIR}/physical_design/scripts/run_top.tcl" \
                "${ROOT_DIR}/physical_design/scripts/viterbi_top_mmmc.view" 2>/dev/null || true
fi

# 1. Chay Genus tong hop muc Top voi 5 Hard Macro (tru khi chi dinh 'layout')
if [ "${MODE}" != "layout" ]; then
    echo "=================================================================="
    echo ">>> BUOC 1: CHAY GENUS TONG HOP MUC TOP (synthesis/synthesis.tcl)"
    echo "=================================================================="
    (
        cd "${ROOT_DIR}/synthesis" || exit 1
        genus -batch -f synthesis.tcl
        rm -rf fv genus.cmd* genus.log* 2>/dev/null || true
    ) || exit 1
fi

# Kiem tra netlist & SDC da co trong physical_design/ chua
if [ ! -f "${ROOT_DIR}/physical_design/viterbi_netlis.v" ] || [ ! -f "${ROOT_DIR}/physical_design/viterbi_sdc.sdc" ]; then
    echo "[ERROR] Khong tim thay physical_design/viterbi_netlis.v hoac viterbi_sdc.sdc!"
    exit 1
fi

# 2. Chay Innovus auto-layout ghep 5 Hard Macro
echo "=================================================================="
echo ">>> BUOC 2: CHAY INNOVUS LAYOUT GHEP 5 MACRO (viterbi_top)"
echo "=================================================================="
(
    cd "${ROOT_DIR}/physical_design" || exit 1
    innovus -stylus -files scripts/run_top.tcl

    # Don file rac tam cua Innovus
    rm -rf collectGenusLibrary.log *.rpt *.rpt.old innovus.cmd* innovus.log* \
           rc_model.bin streamOut.map timingReports reports/drc_check_1.rpt 2>/dev/null || true
)

# 3. In bang tong ket kiem tra nhanh
RPT_DIR="${ROOT_DIR}/physical_design/reports"
GDS_FILE="${ROOT_DIR}/physical_design/viterbi.gds"

DRC="N/A"
if [ -f "${RPT_DIR}/report_drc.rpt" ]; then
    DRC=$(grep -m1 "Total Violations" "${RPT_DIR}/report_drc.rpt" | xargs)
    if [ -z "${DRC}" ]; then
        DRC=$(grep -m1 "No DRC violations" "${RPT_DIR}/report_drc.rpt" | xargs)
    fi
    if [ -z "${DRC}" ]; then
        DRC=$(grep -m1 "Verification Complete" "${RPT_DIR}/report_drc.rpt" | xargs)
    fi
fi

CONN="N/A"
if [ -f "${RPT_DIR}/report_connectivity.rpt" ]; then
    CONN=$(grep -m1 -E "Found no problems|total info|Problem\(s\)" "${RPT_DIR}/report_connectivity.rpt" | xargs)
fi

SETUP_SLK="N/A"
if [ -f "${RPT_DIR}/report_timing_setup.rpt" ]; then
    SETUP_SLK=$(grep -m1 "Slack:=" "${RPT_DIR}/report_timing_setup.rpt" | awk '{print $2}')
fi

HOLD_SLK="N/A"
if [ -f "${RPT_DIR}/report_timing_hold.rpt" ]; then
    HOLD_SLK=$(grep -m1 "Slack:=" "${RPT_DIR}/report_timing_hold.rpt" | awk '{print $2}')
fi

PWR="N/A"
if [ -f "${RPT_DIR}/report_power.rpt" ]; then
    PWR=$(grep -m1 "Total Power:" "${RPT_DIR}/report_power.rpt" | awk '{print $3}')
fi

GDS_SZ="MISSING"
if [ -f "${GDS_FILE}" ]; then
    GDS_SZ="$(du -h "${GDS_FILE}" | awk '{print $1}')"
fi

echo ""
echo "=================================================================="
echo "  TONG KET KET QUA LAYOUT MUC TOP (viterbi_top - 5 HARD MACRO)"
echo "=================================================================="
echo "  Setup Slack (ns) : ${SETUP_SLK}"
echo "  Hold  Slack (ns) : ${HOLD_SLK}"
echo "  Total Power (mW) : ${PWR}"
echo "  DRC Status       : ${DRC}"
echo "  Connectivity     : ${CONN}"
echo "  Final GDS        : physical_design/viterbi.gds (${GDS_SZ})"
echo "=================================================================="
