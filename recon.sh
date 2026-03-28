#!/bin/bash

# HackPipe Recon Script v1.0 - by lyxsec
# Wiki: https://github.com/KyxCy98/hackpipe/wiki

RED='\e[1;31m'
GREEN='\e[1;32m'
BLUE='\e[1;34m'
YELLOW='\e[1;33m'
CYAN='\e[1;36m'
NC='\e[0m'
TARGET=${1:-"vulnweb.com"}
START_TIME=$(date +%s)
unalias gau # for debugging if gau is can't running

clear
echo -e "${CYAN}"
echo "  _    _            _    _____ _             "
echo " | |  | |          | |  |  __ (_)            "
echo " | |__| | __ _  ___| | _| |__) | _ __   ___  "
echo " |  __  |/ _\` |/ __| |/ /  ___/ | '_ \ / _ \ "
echo " | |  | | (_| | (__|   <| |   | | |_) |  __/ "
echo " |_|  |_|\__,_|\___|_|\_\_|   |_| .__/ \___| "
echo "                                | |          "
echo "        Powered by lyxsec       |_|          "
echo -e "${NC}"
echo -e "[*] ${BLUE}Starting Recon at: $(date)${NC}"
echo -e "[*] ${BLUE}Target: ${GREEN}$TARGET${NC}"
echo -e "--------------------------------------------------------"

check_tool() {
    if ! command -v "$1" &> /dev/null; then
        echo -e "[!] ${RED}Error: $1 Not found. Please install before run this program.${NC}"
        exit 1
    fi
}

echo -e "[i] ${YELLOW}Checking dependencies...${NC}"
tools=("subfinder" "httpx" "waybackurls" "gau" "uro")
for tool in "${tools[@]}"; do
    check_tool "$tool"
done

mkdir -p results/$TARGET/subdomain
echo -e "\n[1/4] ${BLUE}Enumerating Subdomains...${NC}"
subfinder -d "$TARGET" -silent 2>/dev/null | tee results/$TARGET/subdomain/subdo.txt | httpx -silent 2>/dev/null | tee results/$TARGET/subdomain/live.txt
echo -e "[+] ${GREEN}Subdomain discovery finished.${NC}"

mkdir -p results/$TARGET/direnum
echo -e "\n[2/4] ${BLUE}Fetching historical URL (Wayback & GAU)...${NC}"

if [ -s "results/$TARGET/subdomain/live.txt" ]; then
    cat results/$TARGET/subdomain/live.txt | xargs -I {} -P 5 sh -c "waybackurls '{}' >> results/$TARGET/direnum/wayback.txt"
    cat results/$TARGET/subdomain/live.txt | gau --subs --threads 10 2>/dev/null | sort -u > results/$TARGET/direnum/gau.txt
	echo -e "[+] ${GREEN}Done.${NC}"
else
    echo -e "[!] ${RED}No live subdomains found to fetch URLs.${NC}"
fi

mkdir -p results/$TARGET/filter
echo -e "\n[3/4] ${BLUE}Cleaning parameters with uro...${NC}"

if [ -f "results/$TARGET/direnum/wayback.txt" ] || [ -f "results/$TARGET/direnum/gau.txt" ]; then
    cat results/$TARGET/direnum/wayback.txt results/$TARGET/direnum/gau.txt 2>/dev/null | uro | grep "=" | sort -u > results/$TARGET/filter/clean.txt
    echo -e "[+] ${GREEN}Filtered parameters saved to filter/clean.txt${NC}"
fi

echo -e "\n[4/4] ${BLUE}Filtering advanced. note this filtering may take a little while.${NC}"

if [ -f "results/$TARGET/direnum/wayback.txt" ]; then
	input="results/$TARGET/direnum/wayback.txt"
	output="results/$TARGET/filter"
	
	# for more filtering you can added this
	# xss sqli lfi aws-key base64 cors debug-pages firebase idor ssrf ssti rce php-errors php-curl redirect s3-buckets takeovers
	
	for bug in xss sqli lfi aws-key cors firebase idor ssrf ssti rce s3-buckets; do
		cat "$input" 2>/dev/null | gf "$bug" 2>/dev/null | tee "$output/${bug}filter.txt" > /dev/null
		echo "saved $output/${bug}filter.txt"
	done
fi

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo -e "\nSummary recon:"
echo -e "	Recon Completed in $DURATION seconds."
echo -e "	Output folder: results/$TARGET/"
tree results/$TARGET/ 2>/dev/null || ls -R results/$TARGET/
