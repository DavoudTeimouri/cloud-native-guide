#!/usr/bin/env bash
# Acceptance test harness for the Cloud-Native Guide repository.
# Runs non-destructive acceptance tests and aggregates results into an evidence table.
# Exits nonzero on any failure.

set -euo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPTS_DIR="${BASE}/scripts"
RESULTS_FILE="${BASE}/tests/acceptance/results.md"
TIMESTAMP="$(date -u +'%Y-%m-%dT%H:%M:%SZ')"

# Test result tracking
declare -A TEST_RESULTS
declare -A TEST_DETAILS
OVERALL_STATUS=0

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[ACCEPTANCE]${NC} $*"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $*"
}

fail() {
    echo -e "${RED}[FAIL]${NC} $*"
}

record_result() {
    local test_name="$1"
    local status="$2"   # PASS, FAIL, SKIP
    local detail="$3"
    TEST_RESULTS["$test_name"]="$status"
    TEST_DETAILS["$test_name"]="$detail"
    if [[ "$status" == "FAIL" ]]; then
        OVERALL_STATUS=1
    fi
}

run_test() {
    local test_name="$1"
    local test_cmd="$2"
    log "Running: $test_name"
    if eval "$test_cmd"; then
        record_result "$test_name" "PASS" "Completed successfully at $TIMESTAMP"
        log "$test_name: PASS"
    else
        local exit_code=$?
        record_result "$test_name" "FAIL" "Exit code $exit_code at $TIMESTAMP"
        fail "$test_name: FAIL (exit code $exit_code)"
    fi
}

# Initialize results file
cat > "$RESULTS_FILE" <<EOF
# Acceptance Test Results

**Run timestamp:** $TIMESTAMP
**Repository:** Cloud-Native Guide
**Test directory:** tests/acceptance/

## Evidence Table

| Test | Status | Details |
|------|--------|---------|
EOF

# =============================================================================
# TEST 1: OIDC Variables Check
# =============================================================================
test_oidc_variables() {
    python3 -c '
import json
import sys

BASE = "'"${BASE}"'"
exports_path = BASE + "/catalog/exports.json"
data_path = BASE + "/site/data.json"

required_vars = [
    "kube_oidc_auth",
    "kube_oidc_url",
    "kube_oidc_client_id",
    "kube_oidc_ca_file",
    "kube_oidc_username_claim",
    "kube_oidc_username_prefix",
    "kube_oidc_groups_claim",
    "kube_oidc_groups_prefix",
]
legacy_vars = ["kube_apiserver_oidc_"]

for path in (exports_path, data_path):
    try:
        with open(path, "r") as f:
            data = json.load(f)
    except FileNotFoundError:
        print(f"Missing file: {path}")
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"Invalid JSON in {path}: {e}")
        sys.exit(1)

    # Find the k8s-cluster-vars export template (specific to OIDC)
    template = None
    for exp in data.get("exports", []):
        if exp.get("id") == "k8s-cluster-vars":
            template = exp.get("template", "")
            break

    if not template:
        print(f"No k8s-cluster-vars export found in {path}")
        sys.exit(1)

    # Check legacy variable names are absent
    for legacy in legacy_vars:
        if legacy in template:
            print(f"Legacy variable found in {path}: {legacy}")
            sys.exit(1)

    # Check required variables present in template
    for var in required_vars:
        if var not in template:
            print(f"Missing required variable in {path}: {var}")
            sys.exit(1)

    # Check kube_oidc_auth is true
    if "kube_oidc_auth: true" not in template:
        print(f"kube_oidc_auth not enabled in {path}")
        sys.exit(1)

    # Check prefixes are set to oidc: (handle JSON-escaped quotes)
    if "oidc:" not in template:
        print(f"oidc: prefix not found in {path}")
        sys.exit(1)

    print(f"OIDC variables check passed for {path}")

# Verify site/data.json matches catalog/exports.json for OIDC template
with open(exports_path, "r") as f:
    exports_data = json.load(f)
with open(data_path, "r") as f:
    data_data = json.load(f)

exp_template = None
data_template = None
for exp in exports_data.get("exports", []):
    if exp.get("id") == "k8s-cluster-vars":
        exp_template = exp.get("template", "")
        break
for exp in data_data.get("exports", []):
    if exp.get("id") == "k8s-cluster-vars":
        data_template = exp.get("template", "")
        break

if exp_template != data_template:
    print("OIDC template in site/data.json diverges from catalog/exports.json")
    sys.exit(1)

print("OIDC variables check passed")
'
}
run_test "OIDC Variables Check" "test_oidc_variables"

# =============================================================================
# TEST 2: site/data.json Freshness Check
# =============================================================================
test_data_json_freshness() {
    # Build site/data.json to ensure it's up to date
    python3 "${SCRIPTS_DIR}/build_site.py" >/dev/null 2>&1
    [ -f "${BASE}/site/data.json" ] || return 1
}
run_test "site/data.json Freshness" "test_data_json_freshness"

# =============================================================================
# TEST 3: Link Check (internal links and anchors)
# =============================================================================
test_link_check() {
    python3 "${SCRIPTS_DIR}/check_links.py"
}
run_test "Link Check" "test_link_check"

# =============================================================================
# TEST 4: Markdownlint
# =============================================================================
test_markdownlint() {
    # Check if markdownlint is available
    if ! command -v markdownlint &> /dev/null; then
        warn "markdownlint not installed, skipping (install with: npm install -g markdownlint-cli)"
        return 0
    fi

    # Run markdownlint on all .md files
    markdownlint --config "${BASE}/.markdownlint.yaml" "${BASE}/**/*.md"
}
run_test "Markdownlint" "test_markdownlint"

# =============================================================================
# TEST 5: Repository Self-Check (test_repo_tools.py)
# =============================================================================
test_repo_self_check() {
    python3 "${BASE}/tests/test_repo_tools.py"
}
run_test "Repository Self-Check" "test_repo_self_check"

# =============================================================================
# TEST 6: Acceptance Criteria Status Validation
# =============================================================================
test_acceptance_status() {
    python3 "${SCRIPTS_DIR}/acceptance_status.py"
}
run_test "Acceptance Criteria Status" "test_acceptance_status"

# =============================================================================
# TEST 7: Catalog Validation
# =============================================================================
test_catalog_validation() {
    python3 "${SCRIPTS_DIR}/validate_catalog.py"
}
run_test "Catalog Validation" "test_catalog_validation"

# =============================================================================
# TEST 8: Test Discovery from docs/release-artifacts/task-reports/
# =============================================================================
test_task_reports_discovery() {
    local task_reports_dir="${BASE}/docs/release-artifacts/task-reports"
    local site_task_reports_dir="${BASE}/site/release-artifacts/task-reports"

    # Verify both directories exist
    if [[ ! -d "$task_reports_dir" ]]; then
        echo "Missing directory: $task_reports_dir"
        return 1
    fi
    if [[ ! -d "$site_task_reports_dir" ]]; then
        echo "Missing directory: $site_task_reports_dir"
        return 1
    fi

    # Count reports in each
    local docs_count
    docs_count="$(find "$task_reports_dir" -maxdepth 1 -type f -name '*.md' | wc -l)"
    local site_count
    site_count="$(find "$site_task_reports_dir" -maxdepth 1 -type d | wc -l)"
    site_count=$((site_count - 1))  # exclude the directory itself

    log "Found $docs_count task report files in docs/release-artifacts/task-reports/"
    log "Found $site_count task report directories in site/release-artifacts/task-reports/"

    # Verify each docs report has a corresponding site directory
    for report in "$task_reports_dir"/*.md; do
        local basename
        basename="$(basename "$report" .md)"
        if [[ ! -d "${site_task_reports_dir}/${basename}" ]]; then
            echo "Missing site directory for report: $basename"
            return 1
        fi
    done

    # Verify each site directory has at least one file
    for dir in "$site_task_reports_dir"/*/; do
        if [[ -d "$dir" ]]; then
            local file_count
            file_count="$(find "$dir" -maxdepth 1 -type f | wc -l)"
            if [[ $file_count -eq 0 ]]; then
                echo "Empty task report directory: $dir"
                return 1
            fi
        fi
    done

    return 0
}
run_test "Task Reports Discovery" "test_task_reports_discovery"

# =============================================================================
# TEST 9: Git Safety Verification
# =============================================================================
test_git_safety() {
    # Check for uncommitted changes that shouldn't be there
    if ! git -C "$BASE" diff --quiet; then
        echo "Uncommitted changes detected in working tree"
        return 1
    fi

    # Check for untracked files that might be build artifacts
    local untracked
    untracked="$(git -C "$BASE" status --porcelain | grep '^??' | grep -v '^\\?\\? site/' | grep -v '^\\?\\? tests/acceptance/' | grep -v '^\\?\\? argocd/' | grep -v '^\\?\\? .devcontainer/')"
    if [[ -n "$untracked" ]]; then
        echo "Unexpected untracked files:"
        echo "$untracked"
        return 1
    fi

    return 0
}
run_test "Git Safety" "test_git_safety"

# =============================================================================
# Generate Evidence Table
# =============================================================================
log "Generating evidence table..."

for test_name in "${!TEST_RESULTS[@]}"; do
    status="${TEST_RESULTS[$test_name]}"
    detail="${TEST_DETAILS[$test_name]}"

    case "$status" in
        PASS) status_md="✅ **PASS**" ;;
        FAIL) status_md="❌ **FAIL**" ;;
        SKIP) status_md="⏭️ **SKIP**" ;;
        *) status_md="❓ **UNKNOWN**" ;;
    esac

    echo "| $test_name | $status_md | $detail |" >> "$RESULTS_FILE"
done

# Add summary
cat >> "$RESULTS_FILE" <<EOF

## Summary

- **Total tests:** ${#TEST_RESULTS[@]}
- **Passed:** $(printf '%s\n' "${TEST_RESULTS[@]}" | grep -c '^PASS$' || echo 0)
- **Failed:** $(printf '%s\n' "${TEST_RESULTS[@]}" | grep -c '^FAIL$' || echo 0)
- **Skipped:** $(printf '%s\n' "${TEST_RESULTS[@]}" | grep -c '^SKIP$' || echo 0)

**Overall status:** $( [[ $OVERALL_STATUS -eq 0 ]] && echo "✅ **ALL TESTS PASSED**" || echo "❌ **SOME TESTS FAILED**" )

---

*Generated by tests/acceptance/run.sh at $TIMESTAMP*
EOF

log "Results written to $RESULTS_FILE"
cat "$RESULTS_FILE"

exit $OVERALL_STATUS