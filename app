"""버튼 패드 방식의 다기능 계산기 (Streamlit).

사칙연산 + 모듈러 + 지수 + 로그를 일반 계산기처럼 눌러서 계산합니다.
"""

import ast
import html
import math
import operator
from datetime import datetime

import streamlit as st

st.set_page_config(page_title="계산기", page_icon="🧮", layout="centered")

MAX_HISTORY = 20

# 화면에 보이는 기호 → 파이썬 연산자
REPLACEMENTS = {
    "×": "*",
    "÷": "/",
    "−": "-",
    "^": "**",
    " mod ": "%",
    "√": "sqrt",
    "π": "pi",
    "log₂": "log2",
}

FUNCTIONS = {"log": math.log10, "ln": math.log, "log2": math.log2, "sqrt": math.sqrt}
CONSTANTS = {"pi": math.pi, "e": math.e}
BIN_OPS = {
    ast.Add: operator.add,
    ast.Sub: operator.sub,
    ast.Mult: operator.mul,
    ast.Div: operator.truediv,
    ast.Mod: operator.mod,
    ast.Pow: operator.pow,
}
OPERATOR_TOKENS = {"+", "−", "×", "÷", "^", " mod ", ")"}


# ──────────────────────────────── 계산 엔진 ────────────────────────────────
def to_python(expression: str) -> str:
    """디스플레이용 식을 파이썬 식으로 바꾸고, 닫히지 않은 괄호를 채운다."""
    for symbol, replacement in REPLACEMENTS.items():
        expression = expression.replace(symbol, replacement)
    return expression + ")" * (expression.count("(") - expression.count(")"))


def evaluate_node(node):
    """허용한 문법만 골라서 직접 계산한다 (eval 미사용)."""
    if isinstance(node, ast.Expression):
        return evaluate_node(node.body)
    if isinstance(node, ast.Constant) and isinstance(node.value, (int, float)):
        return node.value
    if isinstance(node, ast.UnaryOp) and isinstance(node.op, (ast.UAdd, ast.USub)):
        value = evaluate_node(node.operand)
        return value if isinstance(node.op, ast.UAdd) else -value
    if isinstance(node, ast.BinOp) and type(node.op) in BIN_OPS:
        left, right = evaluate_node(node.left), evaluate_node(node.right)
        if isinstance(node.op, ast.Pow):
            if abs(right) > 10000:
                raise ValueError("지수가 너무 큽니다. 10000 이하로 계산해 주세요.")
            if left < 0 and not float(right).is_integer():
                raise ValueError("음수를 실수 지수로 올리면 실수 범위를 벗어납니다.")
        return BIN_OPS[type(node.op)](left, right)
    if isinstance(node, ast.Name) and node.id in CONSTANTS:
        return CONSTANTS[node.id]
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in FUNCTIONS:
        args = [evaluate_node(arg) for arg in node.args]
        if node.func.id == "log" and len(args) == 2:
            return math.log(args[0], args[1])  # log(x, b) = 밑이 b인 로그
        if len(args) != 1:
            raise ValueError("함수에 넣은 값의 개수를 확인해 주세요.")
        return FUNCTIONS[node.func.id](args[0])
    raise ValueError("계산할 수 없는 식입니다.")


def calculate(expression: str) -> float:
    """식 하나를 계산한다. 문제가 있으면 ValueError로 이유를 알린다."""
    if not expression.strip():
        raise ValueError("계산할 식이 없습니다.")
    try:
        tree = ast.parse(to_python(expression), mode="eval")
    except SyntaxError:
        raise ValueError("식의 형태를 확인해 주세요.")
    try:
        result = evaluate_node(tree)
    except ZeroDivisionError:
        raise ValueError("0으로는 나눌 수 없습니다.")
    except OverflowError:
        raise ValueError("결과가 너무 커서 표현할 수 없습니다.")
    except ValueError as error:
        message = str(error)
        if "math domain error" in message:
            raise ValueError("로그의 진수는 양수, 제곱근 안은 0 이상이어야 합니다.")
        raise
    if isinstance(result, complex):
        raise ValueError("결과가 실수 범위를 벗어납니다.")
    return result


def format_number(value) -> str:
    """정수는 천 단위로 끊고, 실수는 유효숫자 12자리까지 보여준다."""
    if isinstance(value, int):
        return f"{value:,}"
    if math.isnan(value) or math.isinf(value):
        return "정의되지 않음"
    if value.is_integer() and abs(value) < 1e15:
        return f"{int(value):,}"
    return f"{value:.12g}"


# ──────────────────────────────── 상태 ────────────────────────────────
for key, default in {
    "tokens": [],
    "result": "",
    "error": "",
    "answer": "",
    "just_evaluated": False,
    "history": [],
}.items():
    st.session_state.setdefault(key, default)


def press(token: str) -> None:
    """버튼 하나를 누른 결과를 식에 반영한다."""
    if st.session_state.just_evaluated:
        # 계산 직후: 연산자를 누르면 결과에 이어서, 숫자를 누르면 새 식으로 시작
        st.session_state.tokens = [st.session_state.answer] if token in OPERATOR_TOKENS else []
        st.session_state.just_evaluated = False
        st.session_state.result = ""
    st.session_state.tokens.append(token)
    st.session_state.error = ""


def clear_all() -> None:
    st.session_state.tokens = []
    st.session_state.result = ""
    st.session_state.error = ""
    st.session_state.just_evaluated = False


def backspace() -> None:
    if st.session_state.just_evaluated:
        clear_all()
    elif st.session_state.tokens:
        st.session_state.tokens.pop()
    st.session_state.error = ""


def equals() -> None:
    expression = "".join(st.session_state.tokens)
    try:
        value = calculate(expression)
    except ValueError as error:
        st.session_state.error = str(error)
        st.session_state.result = ""
        return
    st.session_state.result = format_number(value)
    st.session_state.answer = f"{value:.12g}"
    st.session_state.error = ""
    st.session_state.just_evaluated = True
    st.session_state.history.insert(
        0,
        {
            "time": datetime.now().strftime("%H:%M:%S"),
            "expression": expression,
            "result": st.session_state.result,
        },
    )
    del st.session_state.history[MAX_HISTORY:]


# ──────────────────────────────── 화면 ────────────────────────────────
st.markdown(
    """
    <style>
      div.stButton > button {
        height: 3.1rem;
        width: 100%;
        font-size: 1.1rem;
        font-weight: 600;
      }
      .calc-display {
        background: #111827;
        border-radius: 12px;
        padding: 1rem 1.15rem;
        margin-bottom: 1rem;
        text-align: right;
        font-family: "SFMono-Regular", Consolas, monospace;
        min-height: 6.2rem;
      }
      .calc-expr { color: #9ca3af; font-size: 1.05rem; word-break: break-all; min-height: 1.6rem; }
      .calc-result { color: #f9fafb; font-size: 2.1rem; font-weight: 700; word-break: break-all; }
      .calc-error { color: #fca5a5; font-size: 1rem; padding-top: 0.5rem; }
    </style>
    """,
    unsafe_allow_html=True,
)

st.title("🧮 계산기")

expression_text = "".join(st.session_state.tokens)
preview = st.session_state.result
if not preview and expression_text and not st.session_state.error:
    try:  # 입력하는 동안 중간 결과를 미리 보여준다
        preview = format_number(calculate(expression_text))
    except ValueError:
        preview = ""

st.markdown(
    f"""
    <div class="calc-display">
      <div class="calc-expr">{html.escape(expression_text) or "&nbsp;"}</div>
      <div class="calc-result">{html.escape(preview) or "0"}</div>
      {'<div class="calc-error">' + html.escape(st.session_state.error) + "</div>" if st.session_state.error else ""}
    </div>
    """,
    unsafe_allow_html=True,
)

# 버튼 패드: 5열 × 6행
KEYPAD = [
    [("C", clear_all), ("⌫", backspace), ("(", "("), (")", ")"), ("mod", " mod ")],
    [("7", "7"), ("8", "8"), ("9", "9"), ("÷", "÷"), ("xʸ", "^")],
    [("4", "4"), ("5", "5"), ("6", "6"), ("×", "×"), ("√", "√(")],
    [("1", "1"), ("2", "2"), ("3", "3"), ("−", "−"), ("log", "log(")],
    [("0", "0"), (".", "."), ("π", "π"), ("+", "+"), ("ln", "ln(")],
]

for row_index, row in enumerate(KEYPAD):
    for column, (label, action) in zip(st.columns(5), row):
        with column:
            if callable(action):
                st.button(label, key=f"key_{row_index}_{label}", on_click=action)
            else:
                st.button(label, key=f"key_{row_index}_{label}", on_click=press, args=(action,))

last_row = st.columns([1, 1, 1, 1, 2])
for column, (label, token) in zip(last_row, [("e", "e"), ("log₂", "log₂("), (",", ", "), ("Ans", None)]):
    with column:
        if token is None:
            st.button(
                "Ans",
                key="key_ans",
                on_click=press,
                args=(st.session_state.answer or "0",),
                disabled=not st.session_state.answer,
            )
        else:
            st.button(label, key=f"key_last_{label}", on_click=press, args=(token,))
with last_row[4]:
    st.button("=", key="key_equals", on_click=equals, type="primary")

st.caption(
    "괄호는 닫지 않아도 자동으로 닫힙니다. `log(x)`는 상용로그, `log(x, b)`는 밑이 b인 로그입니다 "
    "(`,` 버튼 사용). `mod`는 나머지, `xʸ`는 거듭제곱입니다."
)

with st.sidebar:
    st.header("계산 기록")
    if st.session_state.history:
        for item in st.session_state.history:
            st.write(f"`{item['time']}` {item['expression']} = **{item['result']}**")
        if st.button("기록 지우기", key="clear_history"):
            st.session_state.history.clear()
            st.rerun()
    else:
        st.caption("계산을 하면 최근 20건이 여기에 쌓입니다.")
