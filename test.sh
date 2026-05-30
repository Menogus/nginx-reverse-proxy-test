#!/bin/bash

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=============================================="
echo "  nginx reverse proxy chain - X-Forwarded-For test"
echo "=============================================="
echo

# Check if containers are running
echo -e "${YELLOW}[1/4] Checking if containers are running...${NC}"
docker ps --format "table {{.Names}}\t{{.Status}}" | grep -E "nginx1|nginx2|nginx3|app" || {
    echo -e "${RED}ERROR: Not all containers are running!${NC}"
    echo "Run: docker-compose up -d"
    exit 1
}
echo -e "${GREEN}OK: All containers are running${NC}"
echo

# Wait for services to be ready
echo -e "${YELLOW}[2/4] Waiting for services to be ready...${NC}"
sleep 2
echo -e "${GREEN}OK${NC}"
echo

# Test 1: Direct route
echo "=============================================="
echo -e "${YELLOW}[TEST 1] Direct route: client -> nginx1 -> app${NC}"
echo "Command: curl http://localhost:8081/direct"
echo "----------------------------------------------"
curl -s http://localhost:8081/direct
echo
echo

# Test 2: Chain route
echo "=============================================="
echo -e "${YELLOW}[TEST 2] Chain route: client -> nginx1 -> nginx2 -> nginx3 -> app${NC}"
echo "Command: curl http://localhost:8081/chain"
echo "----------------------------------------------"
curl -s http://localhost:8081/chain
echo
echo

# Test 3: Spoofing attempt
echo "=============================================="
echo -e "${YELLOW}[TEST 3] Spoofing protection test${NC}"
echo "Command: curl -H \"X-Forwarded-For: 8.8.8.8\" http://localhost:8081/chain"
echo "----------------------------------------------"
RESPONSE=$(curl -s -H "X-Forwarded-For: 8.8.8.8" http://localhost:8081/chain)
echo "$RESPONSE"
echo

# Check if spoofed IP is present
if echo "$RESPONSE" | grep -q "8.8.8.8"; then
    echo -e "${RED}[FAIL] Spoofed IP 8.8.8.8 was accepted!${NC}"
    exit 1
else
    echo -e "${GREEN}[PASS] Spoofed IP 8.8.8.8 was NOT found - protection works!${NC}"
fi
echo

# Test 4: Default route (same as chain)
echo "=============================================="
echo -e "${YELLOW}[TEST 4] Default route (same as chain)${NC}"
echo "Command: curl http://localhost:8081/"
echo "----------------------------------------------"
curl -s http://localhost:8081/
echo
echo

echo "=============================================="
echo -e "${GREEN}All tests completed!${NC}"
echo "=============================================="
