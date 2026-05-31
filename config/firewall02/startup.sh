#!/bin/sh
set -e

FW_NAME="firewall02"
FW_TRANSIT_IP="10.50.1.3"
FW_STUDENT_IP="192.168.30.3"
FW_TEACHER_IP="192.168.40.3"
FW_EXTERNAL_IP="172.20.0.3"
FW_INSIDE_DEV="eth1"

. /opt/firewall-common/startup-common.sh
