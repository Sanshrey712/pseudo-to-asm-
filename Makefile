# Makefile for Pseudo-to-C Mini Compiler

CC = gcc
LEX = flex
YACC = bison
CFLAGS = -Wall -g
PYTHON = python3

# Detect OS
UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
    # macOS doesn't need -lfl
    LDFLAGS = -lm
else
    # Linux needs -lfl or -ll
    LDFLAGS = -lfl -lm
endif

# Source files
LEX_SRC = pseudo.l
YACC_SRC = pseudo.y
C_SRCS = symbol_table.c code_generator.c
HEADERS = symbol_table.h code_generator.h

# Generated files
LEX_OUT = lex.yy.c
YACC_OUT = pseudo.tab.c pseudo.tab.h

# Target executable
TARGET = pseudo_compiler

# Python files
GUI = compiler_gui.py
OPTIMIZER = optimizer.py

.PHONY: all clean run gui install-deps test help

all: $(TARGET)

$(TARGET): $(YACC_OUT) $(LEX_OUT) $(C_SRCS) $(HEADERS)
	$(CC) $(CFLAGS) -o $(TARGET) pseudo.tab.c $(LEX_OUT) $(C_SRCS) $(LDFLAGS)

pseudo.tab.c pseudo.tab.h: $(YACC_SRC)
	$(YACC) -d $(YACC_SRC)

$(LEX_OUT): $(LEX_SRC)
	$(LEX) $(LEX_SRC)

clean:
	rm -f $(TARGET) $(LEX_OUT) pseudo.tab.c pseudo.tab.h *.o
	rm -f output.c phases.json input.pseudo test.pseudo
	rm -rf __pycache__

test: $(TARGET)
	@echo "Running test compilation..."
	@echo "declare x as integer" > test.pseudo
	@echo "declare y as integer" >> test.pseudo
	@echo "x = 10" >> test.pseudo
	@echo "y = 20" >> test.pseudo
	@echo "if x < y then" >> test.pseudo
	@echo "    print x" >> test.pseudo
	@echo "else" >> test.pseudo
	@echo "    print y" >> test.pseudo
	@echo "end if" >> test.pseudo
	./$(TARGET) test.pseudo
	@if [ -f phases.json ]; then \
		$(PYTHON) $(OPTIMIZER) phases.json; \
	fi
	@echo ""
	@echo "Generated C code:"
	@cat output.c

gui: $(TARGET)
	@echo "Launching GUI..."
	@echo "NOTE: Make sure to set your OpenRouter API key in $(GUI)"
	$(PYTHON) $(GUI)

install-deps:
	@echo "Installing Python dependencies..."
	pip3 install PyQt6 requests

help:
	@echo "Pseudo-to-C Mini Compiler - Makefile Help"
	@echo "=========================================="
	@echo ""
	@echo "Targets:"
	@echo "  make              - Build the compiler"
	@echo "  make clean        - Remove generated files"
	@echo "  make test         - Run a test compilation with optimization"
	@echo "  make gui          - Launch the PyQt6 GUI"
	@echo "  make install-deps - Install Python dependencies"
	@echo "  make help         - Show this help message"
	@echo ""
	@echo "Setup Instructions:"
	@echo "  1. Run 'make' to build the compiler"
	@echo "  2. Edit compiler_gui.py and add your OpenRouter API key"
	@echo "  3. Run 'make gui' to launch the GUI"
	@echo ""
	@echo "API Setup:"
	@echo "  - Get API key from: https://openrouter.ai/"
	@echo "  - Add credits at: https://openrouter.ai/credits"
	@echo "  - Edit OPENROUTER_API_KEY in compiler_gui.py"