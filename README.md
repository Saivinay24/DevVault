# DevVault

A macOS-native developer storage manager for the vibe coding era.

## Features

- **7 scan categories**: Python envs, node_modules, package caches, AI tool caches, extension versions, library caches, project scanner
- **Explanation layer**: Every item has a plain-English explanation of why it's safe to delete
- **Trash, not rm -rf**: Everything goes to macOS Trash — fully reversible
- **Active vs. dead awareness**: Smart status classification (Active, Stale, Orphaned, No Manifest)

## Build

```bash
swift build
```

## Run

```bash
swift run DevVault
```

Or open in Xcode and build/run from there.

## Requirements

- macOS 14 (Sonoma) or later
- Xcode 15+ / Swift 5.9+
