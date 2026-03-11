# Agent Skills Security Scan Report

**Timestamp:** 2026-03-10T17:22:55.668935+00:00

## Summary

- **Total Skills Scanned:** 1
- **Safe Skills:** 1
- **Total Findings:** 2

### Findings by Severity

- **Critical:** 0
- **High:** 0
- **Medium:** 0
- **Low:** 1
- **Info:** 1

## Skill Results


---

### [OK] nhi

- **Max Severity:** LOW
- **Findings:** 2
- **Directory:** /Users/maclee/Downloads/nhi-main/nhi-claude-plugin/plugins/nhi/skills/nhi

  #### [LOW] Vague skill description
  
  **Severity:** LOW
  **Category:** social_engineering
  **Rule ID:** SOCIAL_ENG_VAGUE_DESCRIPTION
  **Location:** SKILL.md
  
  **Description:** Skill description is too short (16 chars). Provide detailed explanation.
  
  **Remediation:** Provide a clear, detailed description of what the skill does and when to use it

  #### [INFO] Skill does not specify a license
  
  **Severity:** INFO
  **Category:** policy_violation
  **Rule ID:** MANIFEST_MISSING_LICENSE
  **Location:** SKILL.md
  
  **Description:** Skill manifest does not include a 'license' field. Specifying a license helps users understand usage terms.
  
  **Remediation:** Add 'license' field to SKILL.md frontmatter (e.g., MIT, Apache-2.0)
