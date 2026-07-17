import 'package:calculator/colors.dart';
import 'package:flutter/material.dart';

class Calculator extends StatefulWidget {
  const Calculator({super.key});
  @override
  State<Calculator> createState() => _CalculatorState();
}

class _CalculatorState extends State<Calculator> {
  String _output = '0';
  String _expression = '';
  String _currentInput = '';
  String _operator = '';
  double _firstOperand = 0;
  bool _waitingForOperand = false;
  List<String> _history = [];

  String _formatResult(double value) {
    if (value == value.toInt().toDouble()) {
      return value.toInt().toString();
    }
    String result = value.toStringAsFixed(10);
    result = result.replaceAll(RegExp(r'0+$'), '');
    result = result.replaceAll(RegExp(r'\.$'), '');
    return result;
  }

  void _onButtonPressed(String value) {
    setState(() {
      if (value == 'C') {
        _output = '0';
        _expression = '';
        _currentInput = '';
        _operator = '';
        _firstOperand = 0;
        _waitingForOperand = false;
      } else if (value == '⌫') {
        if (_currentInput.isNotEmpty && !_waitingForOperand) {
          _currentInput = _currentInput.substring(0, _currentInput.length - 1);
          _output = _currentInput.isEmpty ? '0' : _currentInput;
          if (_currentInput.isNotEmpty) {
            _expression =
                '${_formatResult(_firstOperand)} $_operator $_currentInput';
          } else {
            _expression = '${_formatResult(_firstOperand)} $_operator';
          }
        }
      } else if (value == '+/-') {
        if (_currentInput.isNotEmpty) {
          if (_currentInput.startsWith('-')) {
            _currentInput = _currentInput.substring(1);
          } else {
            _currentInput = '-$_currentInput';
          }
          _output = _currentInput;
          if (_operator.isNotEmpty) {
            _expression =
                '${_formatResult(_firstOperand)} $_operator $_currentInput';
          }
        }
      } else if (value == '%') {
        if (_currentInput.isNotEmpty) {
          double num = double.parse(_currentInput);
          _currentInput = _formatResult(num / 100);
          _output = _currentInput;
          if (_operator.isNotEmpty) {
            _expression =
                '${_formatResult(_firstOperand)} $_operator $_currentInput';
          }
        }
      } else if (value == '+' || value == '-' || value == 'x' || value == '÷') {
        if (_currentInput.isNotEmpty) {
          _firstOperand = double.parse(_currentInput);
          _operator = value;
          _waitingForOperand = true;
          _expression = '${_formatResult(_firstOperand)} $value';
          _output = _expression;
        }
      } else if (value == '=') {
        if (_operator.isNotEmpty && _currentInput.isNotEmpty) {
          double secondOperand = double.parse(_currentInput);
          double result = 0;
          switch (_operator) {
            case '+':
              result = _firstOperand + secondOperand;
              break;
            case '-':
              result = _firstOperand - secondOperand;
              break;
            case 'x':
              result = _firstOperand * secondOperand;
              break;
            case '÷':
              if (secondOperand != 0) {
                result = _firstOperand / secondOperand;
              } else {
                _output = 'Error';
                _expression = '';
                _currentInput = '';
                _operator = '';
                _waitingForOperand = false;
                return;
              }
              break;
          }
          String resultStr = _formatResult(result);
          _expression =
              '${_formatResult(_firstOperand)} $_operator ${_formatResult(secondOperand)} = $resultStr';
          String historyEntry = _expression;
          _history.insert(0, historyEntry);
          if (_history.length > 20) {
            _history = _history.sublist(0, 20);
          }
          _output = resultStr;
          _currentInput = resultStr;
          _operator = '';
          _waitingForOperand = false;
        }
      } else {
        if (value == '.' && _currentInput.contains('.')) {
          return;
        }
        if (_waitingForOperand) {
          _currentInput = '';
          _waitingForOperand = false;
        }
        if (_currentInput == '0' && value != '.') {
          _currentInput = value;
        } else {
          _currentInput += value;
        }
        _output = _currentInput;
        if (_operator.isNotEmpty) {
          _expression =
              '${_formatResult(_firstOperand)} $_operator $_currentInput';
          _output = _expression;
        }
      }
    });
  }

  void _showHistory() {
    showModalBottomSheet(
      context: context,
      backgroundColor: darkblack,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: MediaQuery.of(context).size.height * 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'History',
                    style: TextStyle(
                      color: white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: white, size: 28),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(color: grey, thickness: 1),
              const SizedBox(height: 10),
              Expanded(
                child: _history.isEmpty
                    ? Center(
                        child: Text(
                          'No calculations yet',
                          style: TextStyle(color: grey, fontSize: 18),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: InkWell(
                              onTap: () {
                                String resultPart = _history[index]
                                    .split(' = ')
                                    .last;
                                setState(() {
                                  _currentInput = resultPart;
                                  _output = resultPart;
                                  _waitingForOperand = false;
                                });
                                Navigator.pop(context);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: shadowgrey,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _history[index],
                                  style: TextStyle(
                                    color: whiteshade,
                                    fontSize: 18,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _calcbutton(String btntxt, Color bgclr, Color txtclr) {
    return SizedBox(
      width: 80,
      height: 80,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgclr,
          foregroundColor: txtclr,
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
        onPressed: () => _onButtonPressed(btntxt),
        child: Text(btntxt, style: TextStyle(color: txtclr, fontSize: 35)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: jetblack,
      appBar: AppBar(
        elevation: 5,
        title: const Text(
          'Calculator',
          style: TextStyle(
            color: Color(0xffF2EFE9),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: darkblack,
        actions: [
          IconButton(
            onPressed: _showHistory,
            icon: Icon(Icons.history, color: white, size: 28),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Text(
                  _output,
                  style: TextStyle(
                    color: white,
                    fontSize: _output.length > 12 ? 40 : 72,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _calcbutton("C", grey, white),
                _calcbutton("⌫", grey, white),
                _calcbutton("%", grey, white),
                _calcbutton("÷", lobsterpink, whiteshade),
              ],
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _calcbutton("7", sand, darkblack),
                _calcbutton("8", sand, darkblack),
                _calcbutton("9", sand, darkblack),
                _calcbutton("x", lobsterpink, whiteshade),
              ],
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _calcbutton("4", sand, darkblack),
                _calcbutton("5", sand, darkblack),
                _calcbutton("6", sand, darkblack),
                _calcbutton("-", lobsterpink, whiteshade),
              ],
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _calcbutton("1", sand, darkblack),
                _calcbutton("2", sand, darkblack),
                _calcbutton("3", sand, darkblack),
                _calcbutton("+", lobsterpink, whiteshade),
              ],
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _calcbutton("0", sand, darkblack),
                _calcbutton("+/-", sand, darkblack),
                _calcbutton(".", sand, darkblack),
                _calcbutton("=", lobsterpink, whiteshade),
              ],
            ),
            SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
