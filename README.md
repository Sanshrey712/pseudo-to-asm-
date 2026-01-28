# Pseudo-to-C Mini Compiler

A comprehensive compiler that translates pseudo-code into executable C code with detailed phase visualization and AI-powered assistance.

## 🌟 Features

### Core Compiler Features
- **Lexical Analysis**: Tokenization with detailed token tracking
- **Syntax Analysis**: Parse tree generation and grammar rule validation
- **Semantic Analysis**: Symbol table management and type checking
- **Intermediate Code**: Three-address code (TAC) generation
- **Code Optimization**: Constant folding, dead code elimination, CSE
- **Code Generation**: Clean, readable C code output

### Advanced Features
- 🖥️ **PyQt6 GUI** with real-time compilation
- 🤖 **AI Assistant** powered by OpenRouter API (DeepSeek R1)
- 📊 **Phase Visualization** with interactive phase selection
- 🎨 **Syntax Highlighting** for pseudo-code
- 📈 **Visual Parse Trees** with ASCII art representation
- 🔍 **Detailed Symbol Table** display
- ⚡ **Optimization Insights** with before/after comparison

### Language Support
- ✅ Variables & Arrays (integer, float, character, string, boolean)
- ✅ Control Flow (if-else, while, for, switch-case)
- ✅ Functions & Procedures
- ✅ Operators (arithmetic, logical, relational, bitwise)
- ✅ Structs, Enums, Typedefs
- ✅ Pointers & References
- ✅ Dynamic Memory (allocate/deallocate)
- ✅ I/O Operations (print, read)

---

## 📋 Table of Contents

1. [Installation](#installation)
2. [Quick Start](#quick-start)
3. [Usage](#usage)
4. [Language Syntax](#language-syntax)
5. [Compiler Architecture](#compiler-architecture)
6. [GUI Guide](#gui-guide)
7. [Examples](#examples)
8. [Troubleshooting](#troubleshooting)
9. [Contributing](#contributing)
10. [License](#license)

---

## 🔧 Installation

### Prerequisites

**Required:**
- GCC compiler
- Flex (lexical analyzer generator)
- Bison (parser generator)
- Python 3.8+
- Make

**Optional (for GUI):**
- PyQt6
- Requests library

### Platform-Specific Setup

#### Linux (Ubuntu/Debian)
```bash
# Install build tools
sudo apt-get update
sudo apt-get install gcc flex bison make python3 python3-pip

# Install Python dependencies
make install-deps
```

#### macOS
```bash
# Install Homebrew if not installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install tools
brew install flex bison gcc make python3

# Install Python dependencies
make install-deps
```

#### Windows (WSL2 or MinGW)
```bash
# Use WSL2 Ubuntu and follow Linux instructions
# Or install MinGW and follow similar steps
```

### Build the Compiler

```bash
# Clone the repository
git clone https://github.com/yourusername/pseudo-compiler.git
cd pseudo-compiler

# Build the compiler
make

# Verify installation
make test
```

---

## 🚀 Quick Start

### Command Line Usage

1. **Create a pseudo-code file** (`example.pseudo`):
```pseudo
declare x as integer
declare y as integer
x = 10
y = 20
print x + y
```

2. **Compile it**:
```bash
./pseudo_compiler example.pseudo
```

3. **View outputs**:
- Generated C code: `output.c`
- Compilation phases: `phases.json`

4. **Run optimization**:
```bash
python3 optimizer.py phases.json
```

### GUI Mode

```bash
# Launch the GUI
make gui
```

**Before using GUI:**
1. Get an API key from [OpenRouter](https://openrouter.ai/)
2. Add credits to your account
3. Edit `compiler_gui.py` and replace:
```python
OPENROUTER_API_KEY = "your-api-key-here"
```

---

## 📖 Usage

### Makefile Commands

| Command | Description |
|---------|-------------|
| `make` | Build the compiler |
| `make clean` | Remove generated files |
| `make test` | Run test compilation |
| `make gui` | Launch GUI interface |
| `make install-deps` | Install Python dependencies |
| `make help` | Show help message |

### Command Line Options

```bash
# Basic compilation
./pseudo_compiler input.pseudo

# With optimization
./pseudo_compiler input.pseudo && python3 optimizer.py phases.json

# Compile and run the C code
./pseudo_compiler input.pseudo && gcc output.c -o program && ./program
```

---

## 📝 Language Syntax

### Variable Declaration

```pseudo
declare x as integer
declare pi as float
declare ch as character
declare name as string
declare flag as boolean
```

### Array Declaration

```pseudo
declare arr as array of integer size 10
declare matrix as array of float size 100
```

### Assignment

```pseudo
x = 42
arr[0] = 100
name = "Hello"
flag = true
```

### Control Flow

#### If-Else Statement
```pseudo
if x > 0 then
    print x
else
    print 0
end if
```

#### While Loop
```pseudo
declare i as integer
i = 0
while i < 10 do
    print i
    i = i + 1
end while
```

#### For Loop
```pseudo
for i from 1 to 10 do
    print i
end for

for i from 1 to 100 step 5 do
    print i
end for
```

#### Switch Statement
```pseudo
switch x
    case 1:
        print 1
    case 2:
        print 2
    default:
        print 0
end switch
```

### Functions and Procedures

#### Function (returns value)
```pseudo
function add(a as integer, b as integer) returns integer
    return a + b
end function
```

#### Procedure (no return value)
```pseudo
procedure greet(name as string)
    print name
end procedure
```

### I/O Operations

```pseudo
read x
input y
print x + y
```

### Operators

#### Arithmetic
```pseudo
x = a + b    // Addition
x = a - b    // Subtraction
x = a * b    // Multiplication
x = a / b    // Division
x = a % b    // Modulo
```

#### Relational
```pseudo
x == y    // Equal
x != y    // Not equal
x < y     // Less than
x <= y    // Less than or equal
x > y     // Greater than
x >= y    // Greater than or equal
```

#### Logical
```pseudo
x and y   // Logical AND
x or y    // Logical OR
not x     // Logical NOT
```

#### Bitwise
```pseudo
x & y     // Bitwise AND
x | y     // Bitwise OR
x ^ y     // Bitwise XOR
~x        // Bitwise NOT
x << 2    // Left shift
x >> 2    // Right shift
```

### Advanced Features

#### Structures
```pseudo
struct Person
    declare name as string
    declare age as integer
end struct
```

#### Enumerations
```pseudo
enum Color [Red, Green, Blue]
```

#### Typedefs
```pseudo
typedef integer as MyInt
```

#### Pointers
```pseudo
declare ptr as integer pointer
ptr = address x
print dereference ptr
```

#### Dynamic Memory
```pseudo
declare arr as integer pointer
arr = allocate integer size 10
deallocate arr

// Alternative syntax
ptr = new integer
free ptr
```

#### Member Access
```pseudo
// Dot notation for structs
person.name = "John"

// Arrow notation for pointers
ptr->value = 42
```

---

## 🏗️ Compiler Architecture

### Compilation Pipeline

```
Pseudo Code → [Lexical] → Tokens → [Syntax] → Parse Tree → [Semantic] → 
AST + Symbol Table → [Intermediate] → TAC → [Optimization] → 
Optimized TAC → [Code Gen] → C Code
```

### Phase Details

#### 1. Lexical Analysis (`pseudo.l`)
- **Input**: Pseudo-code text
- **Output**: Token stream
- **Tasks**:
  - Tokenize keywords, identifiers, literals, operators
  - Track line numbers
  - Generate token summaries

#### 2. Syntax Analysis (`pseudo.y`)
- **Input**: Token stream
- **Output**: Abstract Syntax Tree (AST)
- **Tasks**:
  - Apply grammar rules
  - Build parse tree
  - Generate visual tree representation
  - Detect syntax errors

#### 3. Semantic Analysis (`symbol_table.c`)
- **Input**: AST
- **Output**: Validated AST + Symbol Table
- **Tasks**:
  - Type checking
  - Variable declaration verification
  - Scope analysis
  - Build symbol table

#### 4. Intermediate Code Generation (`code_generator.c`)
- **Input**: AST + Symbol Table
- **Output**: Three-Address Code (TAC)
- **Tasks**:
  - Generate intermediate representation
  - Temporary variable management
  - Label generation for control flow

#### 5. Code Optimization (`optimizer.py`)
- **Input**: TAC
- **Output**: Optimized TAC
- **Techniques**:
  - Constant folding
  - Dead code elimination
  - Common subexpression elimination (CSE)

#### 6. Code Generation (`code_generator.c`)
- **Input**: Optimized TAC
- **Output**: C source code
- **Tasks**:
  - Generate C declarations
  - Convert control structures
  - Format output code

### Key Data Structures

#### AST Node
```c
typedef struct ASTNode {
    NodeType type;
    union {
        int integer_value;
        float float_value;
        char char_value;
        char *string_value;
        char *identifier;
    } data;
    char *op, *var_type;
    struct ASTNode *left, *right, *next;
    // ... additional fields
} ASTNode;
```

#### Symbol Table Entry
```c
typedef struct Symbol {
    char *name;
    char *type;
    int size;
    int line;
    struct Symbol *next;
} Symbol;
```

---

## 🖥️ GUI Guide

### Interface Overview

The GUI consists of three main panels:

1. **Left Panel**: Pseudo-code input with syntax highlighting
2. **Middle Panel**: 
   - Generated C code (top)
   - AI Assistant output (bottom)
3. **Right Panel**: Phase visualization with dropdown selector

### Features

#### Syntax Highlighting
- Keywords highlighted in blue
- Types in light blue
- Operators in white
- Comments in green

#### Phase Viewer
Select from dropdown:
- **Lexical Analysis**: View tokens and line summaries
- **Syntax Analysis**: Interactive parse tree
- **Semantic Analysis**: Symbol table display
- **Intermediate Code**: Three-address code
- **Code Optimization**: Before/after comparison

#### AI Assistant
- Provides optimization suggestions
- Explains compilation errors
- Offers code improvements
- Powered by DeepSeek R1 via OpenRouter

### Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `Ctrl+Enter` | Compile code |
| `Ctrl+S` | Save pseudo-code |
| `Ctrl+Q` | Quit application |

---

## 💡 Examples

### Example 1: Hello World
```pseudo
declare message as string
message = "Hello, World!"
print message
```

**Output C Code:**
```c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main() {
    char* message;
    message = "Hello, World!";
    printf("%d\n", message);
    return 0;
}
```

### Example 2: Fibonacci Sequence
```pseudo
function fibonacci(n as integer) returns integer
    if n <= 1 then
        return n
    else
        return fibonacci(n - 1) + fibonacci(n - 2)
    end if
end function

declare result as integer
result = fibonacci(10)
print result
```

### Example 3: Array Operations
```pseudo
declare arr as array of integer size 5
declare i as integer
declare sum as integer

sum = 0
for i from 0 to 4 do
    arr[i] = i * 2
    sum = sum + arr[i]
end for

print sum
```

### Example 4: Struct Usage
```pseudo
struct Point
    declare x as integer
    declare y as integer
end struct

declare p1 as Point
p1.x = 10
p1.y = 20
print p1.x + p1.y
```

### Example 5: Pointer Operations
```pseudo
declare x as integer
declare ptr as integer pointer

x = 42
ptr = address x
print dereference ptr

ptr = allocate integer size 10
ptr[0] = 100
print ptr[0]
deallocate ptr
```

---

## 🔍 Troubleshooting

### Common Issues

#### Compilation Fails
```
Error: Cannot create output file
```
**Solution**: Check write permissions in directory

#### GUI Won't Start
```
ModuleNotFoundError: No module named 'PyQt6'
```
**Solution**: Run `make install-deps`

#### API Error 402
```
API Error 402: Payment Required
```
**Solution**: Add credits at [OpenRouter Credits](https://openrouter.ai/credits)

#### Lexical Error
```
Lexical Error: Unknown character '@' at line 5
```
**Solution**: Check pseudo-code syntax (see Language Syntax section)

#### Semantic Error
```
Semantic Error: Variable 'x' not declared at line 10
```
**Solution**: Declare all variables before use

### Debug Mode

Enable verbose output:
```bash
# Add debug flag
./pseudo_compiler -d input.pseudo

# View phases.json for detailed information
cat phases.json | python3 -m json.tool
```

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Development Guidelines

- Follow existing code style
- Add tests for new features
- Update documentation
- Ensure all tests pass

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👥 Authors

- **Your Name** - *Initial work* - [YourGitHub](https://github.com/yourusername)

---

## 🙏 Acknowledgments

- Flex and Bison communities
- PyQt6 framework
- OpenRouter API
- All contributors

---

## 📞 Contact

- **Email**: your.email@example.com
- **GitHub**: [@yourusername](https://github.com/yourusername)
- **Project Link**: [https://github.com/yourusername/pseudo-compiler](https://github.com/yourusername/pseudo-compiler)

---

## 🔗 Useful Links

- [Flex Manual](https://westes.github.io/flex/manual/)
- [Bison Manual](https://www.gnu.org/software/bison/manual/)
- [PyQt6 Documentation](https://www.riverbankcomputing.com/static/Docs/PyQt6/)
- [OpenRouter API Docs](https://openrouter.ai/docs)

---

**⭐ If you found this project helpful, please give it a star!**
