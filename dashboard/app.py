"""Run with python -m streamlit run dashboard/app.py from the project root."""
from pathlib import Path
import pandas as pd
import plotly.graph_objects as go
import streamlit as st

st.set_page_config(page_title="Zippto Night Owl", layout="wide")
folder = Path(__file__).resolve().parent
orange, blue = "#FF9851", "#79CBFF"
st.markdown("""
<style>
.stApp, [data-testid="stHeader"] {background:#091323;color:#F1F6FF}
.stApp h1,.stApp h3,.stApp label,.stApp summary {color:#F1F6FF!important}
.block-container {padding-top:3.7rem;max-width:1450px}
[data-testid="stMetric"] {background:#14243B;border:1px solid #2A405B;
border-top:3px solid #FF9851;border-radius:10px;padding:12px;color:white}
[data-testid="stMetricValue"] {font-size:clamp(18px,1.65vw,30px)}
[data-testid="stCaptionContainer"] {color:#BBCDE3}
[data-baseweb="select"]>div {background:#192D47;color:white}
</style>
<div style="color:#FF9851;font-weight:700;letter-spacing:3px">ZIPPTO &nbsp; / &nbsp; OPERATIONS</div>
""", unsafe_allow_html=True)
st.title("Night Owl")
st.caption("28 Sep – 22 Nov 2026  ·  Delivered orders  ·  Night runs from midnight to 4 AM IST")

orders = pd.read_csv(folder / "dashboard_data.csv")
repeat = pd.read_csv(folder / "repeat_data.csv")
keys = ["city", "order_period", "week_start", "experiment_group"]
labels = ["City", "Hour band", "Week starting", "Experiment group"]
names = {"Day":"Day · 04:00–24:00", "Night":"Night · 00:00–04:00",
         "free_delivery":"Free delivery", "control":"Control"}
# Sum financial measures, but look up the distinct-customer rate for the exact slice.
data = orders
for box, key, label in zip(st.columns(4), keys, labels):
    options = ["All"] + sorted(orders[key].unique())
    choice = box.selectbox(label, options, format_func=lambda v: names.get(v,v))
    if choice != "All":
        data = data[data[key] == choice]
    repeat = repeat[repeat[key] == choice]

if data.empty or len(repeat) != 1:
    st.warning("No matching orders or repeat-rate record. Check the filters and CSV exports.")
    st.stop()

count = data.total_orders.sum()
gmv = data.total_gmv.sum()
cm = data.total_margin.sum()/count
def rupees(value):
    return ("−" if value < 0 else "") + f"₹{abs(value):,.2f}"

metrics = [
    ("Orders", f"{count:,.0f}"), ("GMV", f"₹{gmv:,.0f}"),
    ("Avg order value", rupees(gmv/count)), ("CM / order", rupees(cm)),
    ("Repeat rate", f"{repeat.repeat_rate.iloc[0]:.2f}%"),
    ("On time", f"{100*data.on_time_orders.sum()/count:.2f}%")]
for col, (title, value) in zip(st.columns(6), metrics):
    col.metric(title, value)
st.caption("CM includes allocated store costs. Repeat rate counts customers with at least two orders in the selected period and filters.")

def summary(frame, by):
    totals = ["total_orders","total_gmv","total_margin","on_time_orders"]
    out = frame.groupby(by, as_index=False)[totals].sum()
    out["AOV"] = out.total_gmv/out.total_orders
    out["CM"] = out.total_margin/out.total_orders
    out["On time %"] = 100*out.on_time_orders/out.total_orders
    return out

def chart(box, title, key, measure, line=False):
    values = summary(data, key)
    x = values[key].astype(str)
    if key == "order_hour":
        x = x.str.zfill(2)+":00"
    if key == "week_start":
        x = pd.to_datetime(x).dt.strftime("%d %b")
    y = values[measure]
    fmt = "₹%{y:,.2f}" if measure=="CM" else "%{y:,.0f} orders"
    hover = "%{x}<br>"+fmt+"<extra></extra>"
    if line:
        trace = go.Scatter(x=x,y=y,mode="lines+markers",line_color=orange,
                           marker_size=9,hovertemplate=hover)
    else:
        colors = [orange if v<0 or measure!="CM" else blue for v in y]
        trace = go.Bar(x=x,y=y,marker_color=colors,hovertemplate=hover,
                       texttemplate=fmt if measure=="CM" else None,
                       textposition="auto")
    fig = go.Figure(trace)
    fig.update_layout(height=285,title=dict(text=title,font_size=16),
        margin=dict(l=15,r=20,t=55,b=25),paper_bgcolor="#122138",
        plot_bgcolor="#122138",font_color="#E1ECFB",showlegend=False,
        xaxis=dict(type="category",showgrid=False),
        yaxis=dict(gridcolor="#263952",zerolinecolor="#7690B0",rangemode="tozero"))
    box.plotly_chart(fig,theme=None,width='stretch',
                     config={"displayModeBar":False})

left,right = st.columns(2)
chart(left,"Contribution per order by period (₹)","order_period","CM")
chart(right,"Contribution per order by city (₹)","city","CM")
left,right = st.columns(2)
chart(left,"Weekly orders","week_start","total_orders",True)
chart(right,"Orders by hour (IST)","order_hour","total_orders")

st.subheader("Order breakdown")
levels = ["city","order_period","week_start","order_hour","experiment_group"]
depth = st.radio("Drill down to",["City","Period","Week","Hour","Group"],horizontal=True)
n = ["City","Period","Week","Hour","Group"].index(depth)+1
detail = summary(data,levels[:n]).drop(columns="on_time_orders")
detail = detail.rename(columns={"city":"City","order_period":"Period","week_start":"Week",
    "order_hour":"Hour (IST)","experiment_group":"Group","total_orders":"Orders",
    "total_gmv":"GMV (₹)","total_margin":"Total CM (₹)","AOV":"AOV (₹)","CM":"CM / order (₹)"})
st.dataframe(detail.round(2),hide_index=True,width='stretch')
