import json
import sys

with open('tfplan.json') as f:
    plan = json.load(f)

opa_input = {
    'terraform_plan': plan
}

with open('opa-input.json', 'w') as f:
    json.dump(opa_input, f)

print("OPA input written to opa-input.json")
