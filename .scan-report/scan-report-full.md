# Agent Skills Security Scan Report

**Timestamp:** 2026-03-10T17:28:04.642827+00:00

## Summary

- **Total Skills Scanned:** 1
- **Safe Skills:** 1
- **Total Findings:** 3

### Findings by Severity

- **Critical:** 0
- **High:** 0
- **Medium:** 0
- **Low:** 2
- **Info:** 1

## Skill Results


---

### [OK] nhi

- **Max Severity:** LOW
- **Findings:** 3
- **Directory:** /Users/maclee/Downloads/nhi-main/nhi-claude-plugin/plugins/nhi/skills/nhi

  #### [LOW] Missing Optional Metadata in YAML Manifest
  
  **Severity:** LOW
  **Category:** skill_discovery_abuse
  **Rule ID:** LLM_SKILL_DISCOVERY_ABUSE
  **Location:** SKILL.md
  
  **Description:** The YAML manifest is missing optional fields such as 'description', 'license', 'compatibility', and 'allowed-tools'. While these are not required, their absence can lead to ambiguity about the skill's capabilities and restrictions.
  
  **Code Snippet:**
  ```
  - description: (no description)
  - license: Not specified
  - compatibility: Not specified
  - allowed-tools: Not specified
  ```
  
  **Remediation:** Consider adding these optional fields to provide clarity on the skill's purpose, licensing, compatibility, and tool usage restrictions.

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
