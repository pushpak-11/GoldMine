Got it 👍
Below is a **single, complete, production-ready `README.md`** for your GitHub repository.
You can **copy-paste this exactly** and just change the GitHub URL if you want.

---

```md
# GoldMine 🟡
### Safe Xray-Based Bug Bounty Automation Tool

GoldMine is a **low-noise, bug bounty–friendly automation tool** that helps security researchers safely perform reconnaissance and vulnerability scanning on a single domain or a list of hosts.

It is built with **safety-first defaults**, controlled concurrency, and strict timeouts to ensure compliance with bug bounty program rules on platforms like HackerOne, Bugcrowd, and private programs.

---

## 🚀 Key Features

- Passive subdomain enumeration
- Alive host detection using httpx
- Safe xray-based web vulnerability scanning
- Controlled concurrency and rate limiting
- Strict per-host timeout enforcement
- Optional lightweight nuclei scanning
- Per-host HTML vulnerability reports
- Clean project-based output structure
- Bug bounty–friendly by design

---

## 🧰 Tools Used

GoldMine integrates the following open-source security tools:

- **xray** – primary web vulnerability scanner
- **subfinder** – passive subdomain discovery
- **assetfinder** – additional subdomain enumeration
- **amass (passive)** – recon enrichment
- **httpx** – alive host probing
- **nuclei (optional)** – safe template-based scanning
- **anew (optional)** – deduplication utility

---

## 📂 Output Directory Structure

For a target domain, GoldMine creates the following structure:

```

<base_dir>/<domain>/
├── subs.txt        # Discovered subdomains
├── alive.txt       # Alive HTTP/HTTPS hosts
├── xray/           # Xray HTML reports (per host)
└── nuclei/         # Nuclei scan output (optional)

````

---

## 🛠 Installation

### 1️⃣ Clone the Repository

```bash
git clone https://github.com/<your-username>/GoldMine.git
cd GoldMine
chmod +x goldmine.sh
````

---

### 2️⃣ Install Required Tools

Ensure the following tools are installed and available in your `$PATH`:

```bash
subfinder
assetfinder
amass
httpx
xray
nuclei
```

Optional but recommended:

```bash
anew
```

---

### 3️⃣ Xray Configuration

Place the xray binary and configuration files inside the following directory:

```bash
/root/xray/
```

Required files:

* `xray_linux_amd64` (or xray binary in PATH)
* `xray.yaml`
* `module.xray.yaml`
* `plugin.xray.yaml`

GoldMine automatically detects the xray binary location.

---

## 🧪 Usage

### ▶️ Scan a Single Domain

```bash
./goldmine.sh example.com
```

---

### ▶️ Scan Using Command-Line Options

```bash
./goldmine.sh -d example.com -p 2 -t 1800 -b /root
```

#### Available Options

| Option | Description                                 |
| ------ | ------------------------------------------- |
| `-d`   | Target domain                               |
| `-f`   | File containing hosts                       |
| `-p`   | Parallel xray scans (default: 1)            |
| `-t`   | Timeout per host in seconds (default: 1800) |
| `-b`   | Base output directory (default: /root)      |

---

### ▶️ Scan Using a Hosts File

```bash
./goldmine.sh -f alive.txt
```

This is useful when you already have scoped or pre-validated targets.

---

## 🔍 What GoldMine Scans For

### Xray Plugins Enabled

* Cross-Site Scripting (XSS)
* SQL Injection Detection
* XML External Entity (XXE)
* Server-Side Request Forgery (SSRF)
* Command Injection
* Path Traversal

### Nuclei (Optional)

* Runs only if nuclei and templates are present
* Uses lightweight, non-intrusive templates
* Excludes noisy SSL and network checks

---

## 🛡 Safety & Bug Bounty Friendly Design

GoldMine is intentionally designed to minimize risk:

* Passive reconnaissance only
* No brute force or fuzzing
* No authentication attacks
* Strict rate limiting
* Low CPU and disk priority
* Single-host scanning by default
* Automatic timeouts per target

⚠️ **Always follow program scope and rules before scanning.**

---

## 📊 Output & Reports

* **Xray Reports:** HTML files generated per host
* **Nuclei Output:** Plain text report files
* Easy to review and map findings per asset

---

## ⚠️ Disclaimer

This tool is intended for **authorized security testing only**.

You must have explicit permission to scan the target systems.
The author is not responsible for any misuse or damage caused by this tool.

---

## 🤝 Contributing

Contributions, improvements, and suggestions are welcome.
Feel free to open issues or submit pull requests.

---

## ⭐ Credits

GoldMine is built using powerful open-source security tools maintained by the community.

Special thanks to the maintainers of:

* xray
* httpx
* nuclei
* subfinder
* amass

---

## 👤 Author

**Pushpak Pawar**
Security Researcher
LinkedIn: [https://www.linkedin.com/in/pushpak-pawar-hunter/](https://www.linkedin.com/in/pushpak-pawar-hunter/)

---

## 📌 License

This project is released under the **MIT License**.

```

---

### ✅ What you can safely update later
- GitHub repository URL  
- Base directory paths  
- Tool list  
- Add screenshots or badges  

If you want next, I can:
- 🎨 Design a GitHub banner/logo
- 🏷 Add shields.io badges
- 📊 Add sample output screenshots
- 🧠 Add roadmap section
- 🐙 Optimize repo description + tags

Just tell me 👑
```
