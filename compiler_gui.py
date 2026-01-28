"""
Enhanced Pseudo-to-C Mini Compiler with Detailed Phase Visualization
"""

import sys
import os
import subprocess
import json
from PyQt6.QtWidgets import (QApplication, QMainWindow, QWidget, QVBoxLayout, 
                             QHBoxLayout, QTextEdit, QPushButton, QLabel, 
                             QSplitter, QScrollArea, QFrame, QMessageBox,
                             QComboBox, QTableWidget, QTableWidgetItem)
from PyQt6.QtCore import Qt, QThread, pyqtSignal
from PyQt6.QtGui import QFont, QTextCharFormat, QColor, QSyntaxHighlighter
import requests

# Configuration - IMPORTANT: Add your OpenRouter API key here
OPENROUTER_API_KEY = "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"  # Replace with your actual API key
OPENROUTER_API_URL = "https://openrouter.ai/api/v1/chat/completions"

class CompilerThread(QThread):
    """Thread for running compilation process"""
    compilation_complete = pyqtSignal(dict)
    
    def __init__(self, pseudo_code):
        super().__init__()
        self.pseudo_code = pseudo_code
        
    def run(self):
        """Execute compilation"""
        try:
            # Write pseudo code to input file
            with open('input.pseudo', 'w') as f:
                f.write(self.pseudo_code)
            
            # Run the compiler
            result = subprocess.run(
                ['./pseudo_compiler', 'input.pseudo'],
                capture_output=True,
                text=True,
                timeout=10
            )
            
            # Run optimizer if compilation succeeded
            if result.returncode == 0 and os.path.exists('phases.json'):
                subprocess.run(
                    ['python3', 'optimizer.py', 'phases.json'],
                    capture_output=True,
                    text=True,
                    timeout=5
                )
            
            # Parse output
            output = {
                'success': result.returncode == 0,
                'stdout': result.stdout,
                'stderr': result.stderr,
                'c_code': '',
                'phases': {}
            }
            
            # Read generated C code if successful
            if os.path.exists('output.c'):
                with open('output.c', 'r') as f:
                    output['c_code'] = f.read()
            
            # Read phase information
            if os.path.exists('phases.json'):
                try:
                    with open('phases.json', 'r') as f:
                        output['phases'] = json.load(f)
                except Exception as e:
                    output['phases'] = {'error': f'Could not parse phases: {str(e)}'}
            
            self.compilation_complete.emit(output)
            
        except subprocess.TimeoutExpired:
            self.compilation_complete.emit({
                'success': False,
                'stdout': '',
                'stderr': 'Compilation timeout',
                'c_code': '',
                'phases': {}
            })
        except Exception as e:
            self.compilation_complete.emit({
                'success': False,
                'stdout': '',
                'stderr': str(e),
                'c_code': '',
                'phases': {}
            })


class LLMThread(QThread):
    """Thread for LLM API calls"""
    llm_response = pyqtSignal(str)
    
    def __init__(self, prompt, api_key):
        super().__init__()
        self.prompt = prompt
        self.api_key = api_key
        
    def run(self):
        """Call LLM API"""
        try:
            # Check if API key is set
            if not self.api_key or self.api_key == "your-api-key-here":
                self.llm_response.emit("⚠️ API Key Not Configured\n\nPlease set your OpenRouter API key in compiler_gui.py:\n\n1. Get an API key from: https://openrouter.ai/\n2. Edit compiler_gui.py\n3. Replace 'your-api-key-here' with your actual key")
                return
            
            headers = {
                "Authorization": f"Bearer {self.api_key}",
                "Content-Type": "application/json",
                "HTTP-Referer": "https://github.com/your-repo",
                "X-Title": "Pseudo-to-C Compiler" 
            }
            
            data = {
                "model": "deepseek/deepseek-r1",
                "messages": [
                    {
                        "role": "system",
                        "content": "You are an expert compiler assistant. Provide clear, concise explanations."
                    },
                    {
                        "role": "user",
                        "content": self.prompt
                    }
                ],
                "max_tokens": 1000,
                "temperature": 0.7
            }
            
            response = requests.post(OPENROUTER_API_URL, headers=headers, json=data, timeout=30)
            
            if response.status_code == 200:
                result = response.json()
                message = result['choices'][0]['message']['content']
                self.llm_response.emit(message)
            elif response.status_code == 402:
                self.llm_response.emit("API Error 402: Payment Required\n\nYour OpenRouter account has insufficient credits.\n\nSolutions:\n1. Add credits at: https://openrouter.ai/credits\n2. Check your usage limits\n3. Verify your API key is correct\n\nNote: Some models require prepaid credits.")
            elif response.status_code == 401:
                self.llm_response.emit("API Error 401: Unauthorized\n\nYour API key is invalid or expired.\n\n1. Check your API key in compiler_gui.py\n2. Generate a new key at: https://openrouter.ai/keys")
            else:
                error_msg = response.text
                self.llm_response.emit(f"API Error {response.status_code}\n\n{error_msg}\n\nCheck https://openrouter.ai/docs for details")
                
        except requests.exceptions.Timeout:
            self.llm_response.emit("Request Timeout\n\nThe API request took too long. Please try again.")
        except requests.exceptions.ConnectionError:
            self.llm_response.emit("Connection Error\n\nCannot connect to OpenRouter API. Check your internet connection.")
        except Exception as e:
            self.llm_response.emit(f"Error calling LLM API:\n\n{str(e)}")


class PseudoCodeHighlighter(QSyntaxHighlighter):
    """Syntax highlighter for pseudo-code"""
    
    def __init__(self, parent=None):
        super().__init__(parent)
        
        self.highlighting_rules = []
        
        # Keywords
        keyword_format = QTextCharFormat()
        keyword_format.setForeground(QColor("#569CD6"))
        keyword_format.setFontWeight(QFont.Weight.Bold)
        keywords = [
            'if', 'else', 'while', 'for', 'do', 'return', 'break', 'continue',
            'function', 'procedure', 'declare', 'as', 'integer', 'float', 
            'character', 'string', 'array', 'print', 'read', 'input', 'then', 'end','switch', 'case', 'default',
            'struct', 'typedef', 'enum','pointer', 'reference', 'allocate', 'deallocate', 'free', 'new',  # ADD THESE
            'boolean', 'true', 'false','and', 'or', 'not'
        ]
        for word in keywords:
            self.highlighting_rules.append((f'\\b{word}\\b', keyword_format))
        
        # Numbers
        number_format = QTextCharFormat()
        number_format.setForeground(QColor("#B5CEA8"))
        self.highlighting_rules.append(('\\b[0-9]+\\b', number_format))
        
        # Strings
        string_format = QTextCharFormat()
        string_format.setForeground(QColor("#CE9178"))
        self.highlighting_rules.append(('"[^"]*"', string_format))
        
        # Comments
        comment_format = QTextCharFormat()
        comment_format.setForeground(QColor("#6A9955"))
        self.highlighting_rules.append(('//[^\n]*', comment_format))
        
    def highlightBlock(self, text):
        """Apply syntax highlighting"""
        import re
        for pattern, format in self.highlighting_rules:
            for match in re.finditer(pattern, text):
                self.setFormat(match.start(), match.end() - match.start(), format)


class DetailedPhaseWidget(QWidget):
    """Widget to display detailed phase information"""
    
    def __init__(self):
        super().__init__()
        self.init_ui()
        self.phases_data = {}
        
    def init_ui(self):
        """Initialize UI"""
        layout = QVBoxLayout()
        layout.setContentsMargins(10, 10, 10, 10)
        
        # Title
        title = QLabel("Compilation Phases")
        title.setStyleSheet("font-size: 16px; font-weight: bold; padding: 5px; color: #D4D4D4;")
        layout.addWidget(title)
        
        # Phase selector dropdown
        self.phase_selector = QComboBox()
        self.phase_selector.addItems([
            "Lexical Analysis",
            "Syntax Analysis",
            "Semantic Analysis",
            "Intermediate Code",
            "Code Optimization"
        ])
        self.phase_selector.setStyleSheet("""
            QComboBox {
                background-color: #2D2D30;
                color: #D4D4D4;
                border: 1px solid #3E3E42;
                padding: 8px;
                font-size: 13px;
                border-radius: 3px;
            }
            QComboBox::drop-down {
                border: none;
            }
            QComboBox::down-arrow {
                image: none;
                border-left: 5px solid transparent;
                border-right: 5px solid transparent;
                border-top: 5px solid #D4D4D4;
            }
            QComboBox QAbstractItemView {
                background-color: #2D2D30;
                color: #D4D4D4;
                selection-background-color: #0E639C;
            }
        """)
        self.phase_selector.currentIndexChanged.connect(self.update_phase_display)
        layout.addWidget(self.phase_selector)
        
        # Scroll area for phase content
        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setStyleSheet("QScrollArea { border: none; background-color: #1E1E1E; }")
        
        self.content_widget = QWidget()
        self.content_layout = QVBoxLayout()
        self.content_layout.setContentsMargins(0, 0, 0, 0)
        self.content_widget.setLayout(self.content_layout)
        
        scroll.setWidget(self.content_widget)
        layout.addWidget(scroll)
        
        self.setLayout(layout)
        
    def set_phases_data(self, phases_data):
        """Set the phases data"""
        self.phases_data = phases_data
        self.update_phase_display()
        
    def update_phase_display(self):
        """Update display based on selected phase"""
        # Clear existing content
        for i in reversed(range(self.content_layout.count())):
            widget = self.content_layout.itemAt(i).widget()
            if widget:
                widget.setParent(None)
        
        if not self.phases_data:
            return
        
        phase = self.phase_selector.currentText()
        
        if phase == "Lexical Analysis":
            self.display_lexical_analysis()
        elif phase == "Syntax Analysis":
            self.display_syntax_analysis()
        elif phase == "Semantic Analysis":
            self.display_semantic_analysis()
        elif phase == "Intermediate Code":
            self.display_intermediate_code()
        elif phase == "Code Optimization":
            self.display_optimization()
    
    def display_lexical_analysis(self):
        """Display lexical analysis details"""
        if 'lexical' not in self.phases_data:
            return
        
        lexical = self.phases_data['lexical']
        
        # Header
        header = QLabel(f"Total Tokens: {lexical.get('total_tokens', 0)}")
        header.setStyleSheet("font-size: 14px; font-weight: bold; color: #4EC9B0; padding: 10px;")
        self.content_layout.addWidget(header)
        
        # Token line summaries (abbreviations)
        if 'token_lines' in lexical and lexical['token_lines']:
            summary_label = QLabel("Token Summary by Line (kw=keyword, id=identifier, type=type, dl=delimiter, op=operator)")
            summary_label.setStyleSheet("font-size: 12px; color: #9CDCFE; padding: 5px;")
            summary_label.setWordWrap(True)
            self.content_layout.addWidget(summary_label)
            
            summary_area = QTextEdit()
            summary_area.setReadOnly(True)
            summary_area.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #4EC9B0;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                    font-weight: bold;
                }
            """)
            summary_area.setMaximumHeight(200)
            summary_text = "\n".join(lexical['token_lines'])
            summary_area.setPlainText(summary_text)
            self.content_layout.addWidget(summary_area)
        
        # Detailed token list
        if 'tokens' in lexical and lexical['tokens']:
            detail_label = QLabel("Detailed Token List")
            detail_label.setStyleSheet("font-size: 12px; color: #9CDCFE; padding: 5px; margin-top: 10px;")
            self.content_layout.addWidget(detail_label)
            
            text_area = QTextEdit()
            text_area.setReadOnly(True)
            text_area.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                }
            """)
            
            tokens_text = "\n".join(lexical['tokens'])
            text_area.setPlainText(tokens_text)
            self.content_layout.addWidget(text_area)
    
    def display_syntax_analysis(self):
        """Display syntax analysis with parse tree"""
        if 'syntax' not in self.phases_data:
            return
        
        syntax = self.phases_data['syntax']
        
        # Visual Parse Tree
        if 'parse_tree_visual' in syntax and syntax['parse_tree_visual'] and syntax['parse_tree_visual'].strip():
            tree_header = QLabel("Parse Tree Visualization")
            tree_header.setStyleSheet("font-size: 14px; font-weight: bold; color: #569CD6; padding: 10px;")
            self.content_layout.addWidget(tree_header)
            
            tree_area = QTextEdit()
            tree_area.setReadOnly(True)
            
            # Use basic monospace font
            tree_area.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #4FC1FF;
                    border: 1px solid #3E3E42;
                    padding: 15px;
                    font-family: 'Courier New', 'Courier', monospace;
                    font-size: 11px;
                    line-height: 1.2;
                }
            """)
            tree_area.setMaximumHeight(500)
            tree_area.setPlainText(syntax['parse_tree_visual'])
            self.content_layout.addWidget(tree_area)
        else:
            # Debug message if tree is missing
            debug_label = QLabel("⚠️ Parse tree visualization not available")
            debug_label.setStyleSheet("font-size: 12px; color: #FFA500; padding: 10px;")
            self.content_layout.addWidget(debug_label)
            
            # Show what we have
            if 'parse_tree_visual' in syntax:
                debug_text = QLabel(f"Debug: parse_tree_visual exists but is empty or whitespace")
                debug_text.setStyleSheet("font-size: 10px; color: #888; padding: 5px;")
                self.content_layout.addWidget(debug_text)
            else:
                debug_text = QLabel(f"Debug: parse_tree_visual key not found in phases.json")
                debug_text.setStyleSheet("font-size: 10px; color: #888; padding: 5px;")
                self.content_layout.addWidget(debug_text)
        
        # Grammar rules header
        header = QLabel("Grammar Rules Applied")
        header.setStyleSheet("font-size: 14px; font-weight: bold; color: #569CD6; padding: 10px; margin-top: 10px;")
        self.content_layout.addWidget(header)
        
        # Parse tree rules
        if 'parse_tree' in syntax and syntax['parse_tree']:
            text_area = QTextEdit()
            text_area.setReadOnly(True)
            text_area.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                }
            """)
            
            # Format as numbered list
            tree_text = "Parse Tree:\n" + "="*50 + "\n\n"
            for i, rule in enumerate(syntax['parse_tree'], 1):
                indent = "  " * (rule.count('->'))
                tree_text += f"{i}. {indent}{rule}\n"
            
            text_area.setPlainText(tree_text)
            self.content_layout.addWidget(text_area)
    
    def display_semantic_analysis(self):
        """Display semantic analysis with symbol table"""
        if 'semantic' not in self.phases_data:
            return
        
        semantic = self.phases_data['semantic']
        
        # Checks
        if 'checks' in semantic and semantic['checks']:
            header = QLabel("Semantic Checks")
            header.setStyleSheet("font-size: 14px; font-weight: bold; color: #C586C0; padding: 10px;")
            self.content_layout.addWidget(header)
            
            checks_text = QTextEdit()
            checks_text.setReadOnly(True)
            checks_text.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                }
            """)
            checks_text.setPlainText("\n".join(semantic['checks']))
            checks_text.setMaximumHeight(150)
            self.content_layout.addWidget(checks_text)
        
        # Symbol Table
        if 'symbol_table' in semantic and semantic['symbol_table']:
            st_header = QLabel("Symbol Table")
            st_header.setStyleSheet("font-size: 14px; font-weight: bold; color: #C586C0; padding: 10px;")
            self.content_layout.addWidget(st_header)
            
            # Create table
            table = QTableWidget()
            table.setColumnCount(3)
            table.setHorizontalHeaderLabels(['Name', 'Type', 'Size/Scope'])
            table.setStyleSheet("""
                QTableWidget {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    gridline-color: #3E3E42;
                }
                QHeaderView::section {
                    background-color: #2D2D30;
                    color: #D4D4D4;
                    padding: 5px;
                    border: 1px solid #3E3E42;
                    font-weight: bold;
                }
                QTableWidget::item {
                    padding: 5px;
                }
            """)
            
            symbols = semantic['symbol_table']
            table.setRowCount(len(symbols))
            
            for i, symbol in enumerate(symbols):
                table.setItem(i, 0, QTableWidgetItem(symbol.get('name', '')))
                table.setItem(i, 1, QTableWidgetItem(symbol.get('type', '')))
                size = symbol.get('size', 0)
                table.setItem(i, 2, QTableWidgetItem(str(size) if size > 0 else 'scalar'))
            
            table.resizeColumnsToContents()
            self.content_layout.addWidget(table)
    
    def display_intermediate_code(self):
        """Display three-address code"""
        if 'intermediate' not in self.phases_data:
            return
        
        intermediate = self.phases_data['intermediate']
        
        # Header
        header = QLabel("Three-Address Code (TAC)")
        header.setStyleSheet("font-size: 14px; font-weight: bold; color: #DCDCAA; padding: 10px;")
        self.content_layout.addWidget(header)
        
        # TAC display
        if 'three_address_code' in intermediate and intermediate['three_address_code']:
            text_area = QTextEdit()
            text_area.setReadOnly(True)
            text_area.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                }
            """)
            
            tac_text = "Three-Address Code:\n" + "="*50 + "\n\n"
            for i, code in enumerate(intermediate['three_address_code'], 1):
                tac_text += f"{i:3d}: {code}\n"
            
            text_area.setPlainText(tac_text)
            self.content_layout.addWidget(text_area)
    
    def display_optimization(self):
        """Display code optimization details"""
        if 'optimization' not in self.phases_data:
            return
        
        optimization = self.phases_data['optimization']
        
        # Techniques
        if 'techniques' in optimization:
            header = QLabel("Optimization Techniques Applied")
            header.setStyleSheet("font-size: 14px; font-weight: bold; color: #CE9178; padding: 10px;")
            self.content_layout.addWidget(header)
            
            techniques_text = QTextEdit()
            techniques_text.setReadOnly(True)
            techniques_text.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                }
            """)
            techniques_text.setPlainText("\n\n".join(optimization['techniques']))
            techniques_text.setMaximumHeight(150)
            self.content_layout.addWidget(techniques_text)
        
        # Optimized code
        if 'optimized_code' in optimization and optimization['optimized_code']:
            opt_header = QLabel("Optimized Code")
            opt_header.setStyleSheet("font-size: 14px; font-weight: bold; color: #CE9178; padding: 10px;")
            self.content_layout.addWidget(opt_header)
            
            text_area = QTextEdit()
            text_area.setReadOnly(True)
            text_area.setStyleSheet("""
                QTextEdit {
                    background-color: #1E1E1E;
                    color: #D4D4D4;
                    border: 1px solid #3E3E42;
                    padding: 10px;
                    font-family: 'Consolas', 'Courier New', monospace;
                    font-size: 12px;
                }
            """)
            
            opt_text = "Optimized Three-Address Code:\n" + "="*50 + "\n\n"
            for i, code in enumerate(optimization['optimized_code'], 1):
                opt_text += f"{i:3d}: {code}\n"
            
            text_area.setPlainText(opt_text)
            self.content_layout.addWidget(text_area)


class MainWindow(QMainWindow):
    """Main application window"""
    
    def __init__(self):
        super().__init__()
        self.init_ui()
        
    def init_ui(self):
        """Initialize UI"""
        self.setWindowTitle("Pseudo-to-C Compiler - Detailed Phase Visualization")
        self.setGeometry(100, 100, 1600, 900)
        self.setStyleSheet("""
            QMainWindow {
                background-color: #1E1E1E;
            }
            QTextEdit {
                background-color: #1E1E1E;
                color: #D4D4D4;
                border: 1px solid #3E3E42;
                font-family: 'Consolas', 'Courier New', monospace;
                font-size: 12px;
                padding: 10px;
            }
            QPushButton {
                background-color: #0E639C;
                color: white;
                border: none;
                padding: 10px 20px;
                font-size: 13px;
                border-radius: 4px;
                font-weight: bold;
            }
            QPushButton:hover {
                background-color: #1177BB;
            }
            QPushButton:pressed {
                background-color: #0D5A8F;
            }
            QLabel {
                color: #D4D4D4;
            }
        """)
        
        # Central widget
        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        
        # Main layout
        main_layout = QHBoxLayout()
        central_widget.setLayout(main_layout)
        
        # Left: Pseudo code input
        left_widget = QWidget()
        left_layout = QVBoxLayout()
        
        left_label = QLabel("Pseudo Code Input")
        left_label.setStyleSheet("font-size: 15px; font-weight: bold; padding: 5px;")
        
        self.pseudo_input = QTextEdit()
        self.pseudo_input.setPlaceholderText(
            "Write your pseudo-code here...\n\n"
            "Example:\n"
            "declare x as integer\n"
            "declare y as integer\n"
            "x = 10\n"
            "y = 20\n"
            "if x < y then\n"
            "    print x\n"
            "else\n"
            "    print y\n"
            "end if"
        )
        
        # Apply syntax highlighting
        self.highlighter = PseudoCodeHighlighter(self.pseudo_input.document())
        
        compile_btn = QPushButton("▶ Compile")
        compile_btn.clicked.connect(self.compile_code)
        
        left_layout.addWidget(left_label)
        left_layout.addWidget(self.pseudo_input)
        left_layout.addWidget(compile_btn)
        left_widget.setLayout(left_layout)
        
        # Middle: C code output + LLM
        middle_widget = QWidget()
        middle_layout = QVBoxLayout()
        
        c_label = QLabel("Generated C Code")
        c_label.setStyleSheet("font-size: 15px; font-weight: bold; padding: 5px;")
        
        self.c_output = QTextEdit()
        self.c_output.setReadOnly(True)
        
        llm_label = QLabel("AI Assistant")
        llm_label.setStyleSheet("font-size: 15px; font-weight: bold; padding: 5px;")
        
        self.llm_output = QTextEdit()
        self.llm_output.setReadOnly(True)
        self.llm_output.setMaximumHeight(180)
        
        middle_layout.addWidget(c_label)
        middle_layout.addWidget(self.c_output, 3)
        middle_layout.addWidget(llm_label)
        middle_layout.addWidget(self.llm_output, 1)
        middle_widget.setLayout(middle_layout)
        
        # Right: Detailed phase visualizer
        self.phase_visualizer = DetailedPhaseWidget()
        self.phase_visualizer.setMinimumWidth(450)
        self.phase_visualizer.setMaximumWidth(600)
        self.phase_visualizer.setStyleSheet("background-color: #252526;")
        
        # Splitter for resizable panels
        splitter = QSplitter(Qt.Orientation.Horizontal)
        splitter.addWidget(left_widget)
        splitter.addWidget(middle_widget)
        splitter.addWidget(self.phase_visualizer)
        splitter.setStretchFactor(0, 2)
        splitter.setStretchFactor(1, 2)
        splitter.setStretchFactor(2, 2)
        
        main_layout.addWidget(splitter)
        
    def compile_code(self):
        """Compile pseudo code"""
        pseudo_code = self.pseudo_input.toPlainText()
        
        if not pseudo_code.strip():
            QMessageBox.warning(self, "Warning", "Please enter pseudo-code first!")
            return
        
        # Clear previous outputs
        self.c_output.clear()
        self.llm_output.setText("Compiling...")
        
        # Start compilation thread
        self.compiler_thread = CompilerThread(pseudo_code)
        self.compiler_thread.compilation_complete.connect(self.handle_compilation_result)
        self.compiler_thread.start()
        
    def handle_compilation_result(self, result):
        """Handle compilation result"""
        if result['success']:
            self.c_output.setPlainText(result['c_code'])
            self.phase_visualizer.set_phases_data(result['phases'])
            
            # Call LLM
            prompt = f"""The following pseudo-code was successfully compiled:

PSEUDO-CODE:
{self.pseudo_input.toPlainText()}

GENERATED C CODE:
{result['c_code']}

Provide brief optimization suggestions (3-5 points max)."""
            
            self.call_llm(prompt)
        else:
            error_msg = result['stderr'] if result['stderr'] else "Compilation failed"
            self.c_output.setPlainText(f"ERROR:\n{error_msg}")
            
            if result['phases']:
                self.phase_visualizer.set_phases_data(result['phases'])
            
            prompt = f"""Compilation failed:

PSEUDO-CODE:
{self.pseudo_input.toPlainText()}

ERROR:
{error_msg}

Briefly explain the error and how to fix it (3-5 points max)."""
            
            self.call_llm(prompt)
    
    def call_llm(self, prompt):
        """Call LLM API"""
        self.llm_thread = LLMThread(prompt, OPENROUTER_API_KEY)
        self.llm_thread.llm_response.connect(self.handle_llm_response)
        self.llm_thread.start()
        
    def handle_llm_response(self, response):
        """Handle LLM response"""
        self.llm_output.setPlainText(response)


def main():
    """Main entry point"""
    app = QApplication(sys.argv)
    app.setStyle('Fusion')
    
    window = MainWindow()
    window.show()
    
    sys.exit(app.exec())


if __name__ == '__main__':
    main()