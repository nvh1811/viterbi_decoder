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

# 2. Chay Innovus trong thu muc Linux native (/tmp/viterbi_top_run_$$)
#    (vi /mnt/hgfs VMware Shared Folder khong ho tro mkfifo/symlink -> gay loi IMPOPT-804 & IMPIMEX-10004)
echo "=================================================================="
echo ">>> BUOC 2: CHAY INNOVUS LAYOUT GHEP 5 MACRO (viterbi_top)"
echo "=================================================================="
WORK_DIR="/tmp/viterbi_top_run_$$"
rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}/physical_design"
ln -s "${ROOT_DIR}/lef"                              "${WORK_DIR}/lef"
ln -s "${ROOT_DIR}/lib"                              "${WORK_DIR}/lib"
ln -s "${ROOT_DIR}/qrc"                              "${WORK_DIR}/qrc"
ln -s "${ROOT_DIR}/physical_design/macros"           "${WORK_DIR}/physical_design/macros"
cp -r "${ROOT_DIR}/physical_design/scripts"          "${WORK_DIR}/physical_design/scripts"
ln -s "${ROOT_DIR}/physical_design/viterbi_netlis.v" "${WORK_DIR}/physical_design/viterbi_netlis.v"
ln -s "${ROOT_DIR}/physical_design/viterbi_sdc.sdc"  "${WORK_DIR}/physical_design/viterbi_sdc.sdc"

(
    cd "${WORK_DIR}/physical_design" || exit 1
    innovus -stylus -files scripts/run_top.tcl
)

# Copy toan bo ket qua (viterbi.gds, reports/, outputs/) tu /tmp ve physical_design/
mkdir -p "${ROOT_DIR}/physical_design/reports" "${ROOT_DIR}/physical_design/outputs"
[ -f "${WORK_DIR}/physical_design/innovus.log" ] && cp -f "${WORK_DIR}/physical_design/innovus.log" "${ROOT_DIR}/physical_design/reports/innovus_top.log"
[ -f "${WORK_DIR}/physical_design/viterbi.gds" ] && cp -f "${WORK_DIR}/physical_design/viterbi.gds" "${ROOT_DIR}/physical_design/viterbi.gds"
rm -f "${WORK_DIR}/physical_design/reports/drc_check_1.rpt" 2>/dev/null || true
cp -rf "${WORK_DIR}/physical_design/reports/"* "${ROOT_DIR}/physical_design/reports/" 2>/dev/null || true

# Bo symlink trong outputs/ truoc khi copy ve /mnt/hgfs (NTFS khong ho tro symlink)
find "${WORK_DIR}/physical_design/outputs" -type l -delete 2>/dev/null || true
rm -rf "${ROOT_DIR}/physical_design/outputs/"* 2>/dev/null || true
cp -rf "${WORK_DIR}/physical_design/outputs/"* "${ROOT_DIR}/physical_design/outputs/" 2>/dev/null || true

# Don thu muc tam & file rac cu (neu con)
rm -rf "${WORK_DIR}" \
       "${ROOT_DIR}/physical_design/innovus.cmd"* \
       "${ROOT_DIR}/physical_design/innovus.log"* \
       "${ROOT_DIR}/physical_design/for_cadence_support.GenusRestruct_innovus.log."* 2>/dev/null || true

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

AREA="N/A"
if [ -f "${RPT_DIR}/report_area.rpt" ]; then
    AREA=$(awk '/^viterbi_top[[:space:]]/ {print $NF; exit}' "${RPT_DIR}/report_area.rpt")
fi

PWR="N/A"
if [ -f "${RPT_DIR}/report_power.rpt" ]; then
    PWR=$(grep -m1 "Total Power:" "${RPT_DIR}/report_power.rpt" | awk '{print $3}')
fi

GDS_SZ="MISSING"
if [ -f "${GDS_FILE}" ]; then
    GDS_SZ="$(du -h "${GDS_FILE}" | awk '{print $1}')"
fi

MSG_SUM="N/A"
ERR_CNT="N/A"
if [ -f "${RPT_DIR}/innovus_top.log" ]; then
    MSG_SUM=$(grep '^\*\*\* Message Summary:' "${RPT_DIR}/innovus_top.log" | tail -n 1 | xargs)
    ERR_CNT=$(echo "${MSG_SUM}" | sed -n 's/.*warning(s), \([0-9][0-9]*\) error(s).*/\1/p')
    [ -z "${ERR_CNT}" ] && ERR_CNT="N/A"
fi

echo ""
echo "=================================================================="
echo "  TONG KET KET QUA LAYOUT MUC TOP (viterbi_top - 5 HARD MACRO)"
echo "=================================================================="
echo "  Total Area (um2) : ${AREA}"
echo "  Setup Slack (ns) : ${SETUP_SLK}"
echo "  Hold  Slack (ns) : ${HOLD_SLK}"
echo "  Total Power (mW) : ${PWR}"
echo "  DRC Status       : ${DRC}"
echo "  Connectivity     : ${CONN}"
echo "  Innovus Summary  : ${MSG_SUM}"
echo "  Final GDS        : physical_design/viterbi.gds (${GDS_SZ})"
echo "=================================================================="
if [ "${ERR_CNT}" != "N/A" ] && [ "${ERR_CNT}" -gt 0 ]; then
    echo ">>> Chi tiet cac dong **ERROR (ngoai tru symlink IMPIMEX-10004) trong reports/innovus_top.log:"
    grep '^\*\*ERROR:' "${RPT_DIR}/innovus_top.log" | grep -v 'IMPIMEX-10004'
fi
