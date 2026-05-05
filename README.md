# 📂 File Organizer Script

![CI](https://github.com/AkanchaRani/file-organizer/actions/workflows/shellcheck.yml/badge.svg)

A powerful **Bash script** that automatically organizes files in a directory into categorized folders such as Images, Documents, Videos, Music, and more.

---

## 🚀 Features

* 📁 Automatically sorts files into categories
* 🖼️ Supports Images, Documents, Videos, Music, Archives
* ⚡ Fast and lightweight (pure Bash)
* 🧠 Handles files with spaces
* 🛡️ Prevents overwriting existing files
* 🔄 Works on Linux and Git Bash (Windows)
* 🤖 CI/CD enabled using GitHub Actions

---

## 📂 Supported File Types

| Category  | Extensions               |
| --------- | ------------------------ |
| Images    | .jpg, .jpeg, .png, .gif  |
| Documents | .pdf, .docx, .txt, .pptx |
| Videos    | .mp4, .mkv, .avi         |
| Music     | .mp3, .wav               |
| Archives  | .zip, .tar, .gz          |
| Others    | All remaining files      |

---

## ⚙️ Installation

Clone the repository:

```bash
git clone https://github.com/AkanchaRani/file-organizer.git
cd file-organizer
```

Give execution permission:

```bash
chmod +x file-organizer.sh
```

---

## ▶️ Usage

```bash
./file-organizer.sh <directory>
```

### Example:

```bash
./file-organizer.sh ~/Downloads
```

---

## 📸 Example

### Before:

```
photo.jpg
resume.pdf
movie.mp4
song.mp3
```

### After:

```
Images/photo.jpg
Documents/resume.pdf
Videos/movie.mp4
Music/song.mp3
```

---

## 🧪 CI/CD Pipeline

This project uses **GitHub Actions** to:

* Run ShellCheck for script validation
* Automatically test script execution
* Ensure code quality on every push

---

## 🛠️ Tech Stack

* Bash (Shell Scripting)
* Linux / Git Bash
* Git & GitHub
* GitHub Actions (CI/CD)

---

## 📌 Project Structure

```
file-organizer/
│── file-organizer.sh
│── README.md
│── .gitignore
│── .github/
│   └── workflows/
│       └── shellcheck.yml
```

---

## 🔮 Future Improvements

* Add `--dry-run` mode
* Add `--verbose` logging
* Organize files by date
* Convert to Python (GUI version)

---

## 🤝 Contributing

Contributions are welcome!
Feel free to fork this repo and submit a pull request.

---


## 👨‍💻 Author

**Akancha Rani**
GitHub: https://github.com/AkanchaRani
