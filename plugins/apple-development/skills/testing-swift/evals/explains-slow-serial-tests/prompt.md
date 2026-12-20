---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

My unit tests got really slow after I changed some build settings, and in the log they seem to run one after another instead of in parallel. Why? Here's my Package.swift and one of the test files.

Input files: Package.swift, CartTests.swift
