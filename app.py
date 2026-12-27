
import streamlit as st
import pandas as pd
import numpy as np
import plotly.express as px
from scipy.stats import ttest_ind

# =====================================================
# 1. PAGE CONFIGURATION
# =====================================================

st.set_page_config(
    page_title="Zippto | Night Owl Experiment",
    page_icon="🌙",
    layout="wide"
)

# =====================================================
# 2. LOAD CUSTOMER-LEVEL AND CITY-LEVEL DATA
# =====================================================

@st.cache_data
def load_data():

    df = pd.read_csv(
        "data/processed/sql04_customer_level_experiment_3.csv"
    )

    required_columns = [
        "customer_id",
        "experiment_group",
        "total_orders",
        "delivered_orders",
        "night_delivered_orders",
        "day_delivered_orders",
        "total_contribution_margin",
        "night_contribution_margin",
        "day_contribution_margin"
    ]

    missing_columns = set(required_columns) - set(df.columns)

    if missing_columns:
        raise ValueError(f"Missing customer columns: {missing_columns}")

    if df["customer_id"].duplicated().any():
        raise ValueError("Duplicate customer IDs found.")

    return df


@st.cache_data
def load_city_data():

    city_df = pd.read_csv(
        "data/processed/city_level_experiment.csv"
    )

    required_columns = [
        "city",
        "experiment_group",
        "assigned_customers",
        "delivered_ordering_customers",
        "night_ordering_customers",
        "delivered_orders",
        "night_delivered_orders",
        "day_delivered_orders",
        "customer_conversion_pct",
        "night_customer_conversion_pct",
        "delivered_orders_per_customer",
        "night_orders_per_customer",
        "total_contribution_margin",
        "night_contribution_margin",
        "day_contribution_margin",
        "total_cm_per_customer",
        "night_cm_per_customer",
        "day_cm_per_customer",
        "total_cm_per_order",
        "night_cm_per_order",
        "day_cm_per_order"
    ]

    missing_columns = set(required_columns) - set(city_df.columns)

    if missing_columns:
        raise ValueError(f"Missing city columns: {missing_columns}")

    if city_df.isnull().any().any():
        raise ValueError("Missing values found in city dataset.")

    expected_groups = {"control", "free_delivery"}

    if set(city_df["experiment_group"].unique()) != expected_groups:
        raise ValueError("Unexpected experiment groups in city dataset.")

    if city_df.duplicated(["city", "experiment_group"]).any():
        raise ValueError("Duplicate city/group rows found.")

    if len(city_df) != 8:
        raise ValueError("Expected 8 city-level rows (4 cities x 2 groups).")

    return city_df


try:
    df = load_data()
    city_df = load_city_data()

except Exception as e:
    st.error(f"Unable to load dataset: {e}")
    st.stop()


# =====================================================
# 3. DATA VALIDATION
# =====================================================

expected_groups = {"control", "free_delivery"}

if set(df["experiment_group"].unique()) != expected_groups:
    st.error("Unexpected experiment groups found.")
    st.stop()

if df.isnull().any().any():
    st.error("Missing values found in customer dataset.")
    st.stop()


# =====================================================
# 4. GROUP-LEVEL SUMMARY
# =====================================================

summary = (
    df.groupby("experiment_group")
    .agg(
        assigned_customers=("customer_id", "nunique"),
        ordering_customers=("total_orders", lambda x: (x > 0).sum()),
        total_orders=("total_orders", "sum"),
        delivered_orders=("delivered_orders", "sum"),
        night_orders=("night_delivered_orders", "sum"),
        day_orders=("day_delivered_orders", "sum"),
        total_cm=("total_contribution_margin", "sum"),
        night_cm=("night_contribution_margin", "sum"),
        day_cm=("day_contribution_margin", "sum")
    )
)

summary["ordering_customer_rate"] = (
    summary["ordering_customers"] /
    summary["assigned_customers"] * 100
)

summary["orders_per_customer"] = (
    summary["delivered_orders"] /
    summary["assigned_customers"]
)

summary["cm_per_customer"] = (
    summary["total_cm"] /
    summary["assigned_customers"]
)

summary["night_orders_per_customer"] = (
    summary["night_orders"] /
    summary["assigned_customers"]
)

summary["night_cm_per_customer"] = (
    summary["night_cm"] /
    summary["assigned_customers"]
)

summary["day_cm_per_customer"] = (
    summary["day_cm"] /
    summary["assigned_customers"]
)

summary["cm_per_delivered_order"] = (
    summary["total_cm"] /
    summary["delivered_orders"]
)

control = summary.loc["control"]
treatment = summary.loc["free_delivery"]


def percentage_change(control_value, treatment_value):

    if control_value == 0:
        return np.nan

    return (
        (treatment_value - control_value)
        / abs(control_value) * 100
    )


def format_delta(control_value, treatment_value):

    change = percentage_change(control_value, treatment_value)

    if pd.isna(change):
        return "N/A"

    return f"{change:+.2f}%"


def format_pvalue(p):

    if p < 0.0001:
        return "<0.0001"

    return f"{p:.4f}"


# =====================================================
# 5. SIDEBAR
# =====================================================

st.sidebar.image(
    "assets/zippto_logo.png",
    width=150
)

st.sidebar.title("Zippto Analytics")

page = st.sidebar.radio(
    "Navigate Dashboard",
    [
        "Executive Overview",
        "Experiment Performance",
        "Day vs Night Analysis",
        "City-wise Analysis"
    ]
)

st.sidebar.divider()

st.sidebar.caption("Experiment: Control vs Free Delivery")
st.sidebar.caption("Analysis unit: Assigned customer")
st.sidebar.caption("Dataset: 42,000 customers")


# =====================================================
# 6. EXECUTIVE OVERVIEW
# =====================================================

if page == "Executive Overview":

    st.title("Delivery Growth & Profitability")

    st.caption(
        "Evaluating the impact of Free Delivery on customer "
        "activity and contribution margin."
    )

    st.divider()

    col1, col2, col3, col4 = st.columns(4)

    col1.metric(
        "Assigned Customers",
        f"{len(df):,}"
    )

    col2.metric(
        "Delivered Orders",
        f"{summary['delivered_orders'].sum():,}"
    )

    col3.metric(
        "Control CM / Customer",
        f"₹{control['cm_per_customer']:.2f}"
    )

    col4.metric(
        "Free Delivery CM / Customer",
        f"₹{treatment['cm_per_customer']:.2f}",
        delta=format_delta(
            control["cm_per_customer"],
            treatment["cm_per_customer"]
        )
    )

    st.subheader("Control vs Free Delivery")

    col1, col2 = st.columns(2)

    with col1:

        fig = px.bar(
            summary.reset_index(),
            x="experiment_group",
            y="delivered_orders",
            color="experiment_group",
            title="Total Delivered Orders",
            text_auto=True
        )

        st.plotly_chart(fig, use_container_width=True)

    with col2:

        fig = px.bar(
            summary.reset_index(),
            x="experiment_group",
            y="cm_per_customer",
            color="experiment_group",
            title="Contribution Margin per Assigned Customer",
            text_auto=".2f"
        )

        st.plotly_chart(fig, use_container_width=True)

    st.subheader("Key Business Metrics")

    display = summary[
        [
            "assigned_customers",
            "total_orders",
            "delivered_orders",
            "ordering_customer_rate",
            "orders_per_customer",
            "cm_per_customer",
            "cm_per_delivered_order"
        ]
    ].T

    display.columns = ["Control", "Free Delivery"]

    st.dataframe(
        display.style.format({
            "Control": "{:,.2f}",
            "Free Delivery": "{:,.2f}"
        }),
        use_container_width=True
    )


# =====================================================
# 7. EXPERIMENT PERFORMANCE
# =====================================================

elif page == "Experiment Performance":

    st.title("Experiment Performance")

    st.caption(
        "Customer-level comparison of both experiment groups."
    )

    col1, col2, col3 = st.columns(3)

    col1.metric(
        "Delivered Orders / Customer",
        format_delta(
            control["orders_per_customer"],
            treatment["orders_per_customer"]
        )
    )

    col2.metric(
        "CM / Customer Impact",
        format_delta(
            control["cm_per_customer"],
            treatment["cm_per_customer"]
        )
    )

    col3.metric(
        "Ordering Customer Rate",
        f"{treatment['ordering_customer_rate']:.2f}%",
        delta=(
            f"{treatment['ordering_customer_rate'] - control['ordering_customer_rate']:+.2f} pp"
        )
    )

    st.subheader("Contribution Margin Comparison")

    chart_data = pd.DataFrame({
        "Experiment Group": ["Control", "Free Delivery"],
        "CM per Customer": [
            control["cm_per_customer"],
            treatment["cm_per_customer"]
        ]
    })

    fig = px.bar(
        chart_data,
        x="Experiment Group",
        y="CM per Customer",
        color="Experiment Group",
        text_auto=".2f",
        title="Contribution Margin per Assigned Customer"
    )

    st.plotly_chart(fig, use_container_width=True)

    st.subheader("Statistical Significance")

    metrics = {
        "Total Contribution Margin / Customer":
            "total_contribution_margin",
        "Night Contribution Margin / Customer":
            "night_contribution_margin",
        "Delivered Orders / Customer":
            "delivered_orders",
        "Night Delivered Orders / Customer":
            "night_delivered_orders"
    }

    test_results = []

    for metric_name, column in metrics.items():

        control_values = df.loc[
            df["experiment_group"] == "control", column
        ]

        treatment_values = df.loc[
            df["experiment_group"] == "free_delivery", column
        ]

        result = ttest_ind(
            control_values,
            treatment_values,
            equal_var=False
        )

        test_results.append({
            "Metric": metric_name,
            "Control Mean": control_values.mean(),
            "Treatment Mean": treatment_values.mean(),
            "Difference": (
                treatment_values.mean() -
                control_values.mean()
            ),
            "P-value": format_pvalue(result.pvalue),
            "Significant at 5%": (
                "Yes" if result.pvalue < 0.05 else "No"
            )
        })

    st.dataframe(
        pd.DataFrame(test_results),
        use_container_width=True,
        hide_index=True
    )

    st.caption(
        "Welch's t-test; customer is the unit of analysis. "
        "P-values shown are unadjusted for multiple testing."
    )


# =====================================================
# 8. DAY VS NIGHT ANALYSIS
# =====================================================

elif page == "Day vs Night Analysis":

    st.title("Day vs Night Analysis")

    daypart_data = pd.DataFrame({

        "Daypart": ["Day", "Day", "Night", "Night"],

        "Experiment Group": [
            "Control",
            "Free Delivery",
            "Control",
            "Free Delivery"
        ],

        "Delivered Orders": [
            control["day_orders"],
            treatment["day_orders"],
            control["night_orders"],
            treatment["night_orders"]
        ],

        "CM per Customer": [
            control["day_cm_per_customer"],
            treatment["day_cm_per_customer"],
            control["night_cm_per_customer"],
            treatment["night_cm_per_customer"]
        ]
    })

    col1, col2 = st.columns(2)

    with col1:

        fig = px.bar(
            daypart_data,
            x="Daypart",
            y="Delivered Orders",
            color="Experiment Group",
            barmode="group",
            title="Day vs Night Delivered Orders"
        )

        st.plotly_chart(fig, use_container_width=True)

    with col2:

        fig = px.bar(
            daypart_data,
            x="Daypart",
            y="CM per Customer",
            color="Experiment Group",
            barmode="group",
            title="Day vs Night CM per Customer"
        )

        st.plotly_chart(fig, use_container_width=True)

    st.subheader("Night-time Business Impact")

    night_cm_change = percentage_change(
        control["night_cm_per_customer"],
        treatment["night_cm_per_customer"]
    )

    night_order_change = percentage_change(
        control["night_orders_per_customer"],
        treatment["night_orders_per_customer"]
    )

    col1, col2 = st.columns(2)

    col1.metric(
        "Night Orders / Customer",
        f"{treatment['night_orders_per_customer']:.4f}",
        delta=f"{night_order_change:+.2f}%"
    )

    col2.metric(
        "Night CM / Customer",
        f"₹{treatment['night_cm_per_customer']:.2f}",
        delta=f"{night_cm_change:+.2f}%"
    )

    st.dataframe(
        daypart_data,
        use_container_width=True,
        hide_index=True
    )


# =====================================================
# 9. CITY-WISE ANALYSIS
# =====================================================

elif page == "City-wise Analysis":

    st.title("City-wise Analysis")

    st.caption(
        "Comparing Control and Free Delivery across four cities."
    )

    st.divider()

    # Prepare readable group labels
    city_plot = city_df.copy()

    city_plot["experiment_group"] = (
        city_plot["experiment_group"]
        .map({
            "control": "Control",
            "free_delivery": "Free Delivery"
        })
    )

    cities = sorted(city_plot["city"].unique())

    selected_city = st.selectbox(
        "Select City",
        ["All Cities"] + cities
    )

    if selected_city != "All Cities":

        city_view = city_plot[
            city_plot["city"] == selected_city
        ]

    else:

        city_view = city_plot.copy()

    # -------------------------------------------------
    # CITY LEVEL KPIs
    # -------------------------------------------------

    st.subheader("Customer and Order Performance")

    if selected_city == "All Cities":

        total_assigned = city_view["assigned_customers"].sum()

        total_delivered = city_view["delivered_orders"].sum()

        total_night = city_view["night_delivered_orders"].sum()

        st.write(
            f"**Cities included:** {len(cities)}"
        )

        st.write(
            f"**Total assigned customers:** {total_assigned:,}"
        )

        st.write(
            f"**Total delivered orders:** {total_delivered:,}"
        )

        st.write(
            f"**Total night delivered orders:** {total_night:,}"
        )

    else:

        city_control = city_view[
            city_view["experiment_group"] == "Control"
        ].iloc[0]

        city_treatment = city_view[
            city_view["experiment_group"] == "Free Delivery"
        ].iloc[0]

        col1, col2, col3 = st.columns(3)

        col1.metric(
            "Assigned Customers",
            f"{int(city_treatment['assigned_customers']):,}"
        )

        col2.metric(
            "Delivered Orders",
            f"{int(city_treatment['delivered_orders']):,}",
            delta=(
                f"{percentage_change(city_control['delivered_orders'], city_treatment['delivered_orders']):+.2f}%"
            )
        )

        col3.metric(
            "Night Delivered Orders",
            f"{int(city_treatment['night_delivered_orders']):,}",
            delta=(
                f"{percentage_change(city_control['night_delivered_orders'], city_treatment['night_delivered_orders']):+.2f}%"
            )
        )

    # -------------------------------------------------
    # CHART 1: DELIVERED ORDERS
    # -------------------------------------------------

    st.subheader("1. Delivered Orders by City")

    fig = px.bar(
        city_view,
        x="city",
        y="delivered_orders",
        color="experiment_group",
        barmode="group",
        text_auto=True,
        title="Control vs Free Delivery: Delivered Orders"
    )

    st.plotly_chart(fig, use_container_width=True)

    # -------------------------------------------------
    # CHART 2: CUSTOMER CONVERSION
    # -------------------------------------------------

    st.subheader("2. Customer Conversion Rate")

    fig = px.bar(
        city_view,
        x="city",
        y="customer_conversion_pct",
        color="experiment_group",
        barmode="group",
        text_auto=".2f",
        title="Delivered Customer Conversion (%)",
        labels={
            "customer_conversion_pct": "Conversion (%)",
            "city": "City",
            "experiment_group": "Experiment Group"
        }
    )

    st.plotly_chart(fig, use_container_width=True)

    # -------------------------------------------------
    # CHART 3: NIGHT CUSTOMER CONVERSION
    # -------------------------------------------------

    st.subheader("3. Night Customer Conversion Rate")

    fig = px.bar(
        city_view,
        x="city",
        y="night_customer_conversion_pct",
        color="experiment_group",
        barmode="group",
        text_auto=".2f",
        title="Night Ordering Customer Conversion (%)",
        labels={
            "night_customer_conversion_pct": "Night Conversion (%)",
            "city": "City",
            "experiment_group": "Experiment Group"
        }
    )

    st.plotly_chart(fig, use_container_width=True)

    # -------------------------------------------------
    # CHART 4: CM PER CUSTOMER
    # -------------------------------------------------

    st.subheader("4. Contribution Margin per Customer")

    fig = px.bar(
        city_view,
        x="city",
        y="total_cm_per_customer",
        color="experiment_group",
        barmode="group",
        text_auto=".2f",
        title="Total CM per Assigned Customer",
        labels={
            "total_cm_per_customer": "CM per Customer (₹)",
            "city": "City",
            "experiment_group": "Experiment Group"
        }
    )

    st.plotly_chart(fig, use_container_width=True)

    # -------------------------------------------------
    # CHART 5: NIGHT CM PER CUSTOMER
    # -------------------------------------------------

    st.subheader("5. Night Contribution Margin per Customer")

    fig = px.bar(
        city_view,
        x="city",
        y="night_cm_per_customer",
        color="experiment_group",
        barmode="group",
        text_auto=".2f",
        title="Night CM per Assigned Customer",
        labels={
            "night_cm_per_customer": "Night CM per Customer (₹)",
            "city": "City",
            "experiment_group": "Experiment Group"
        }
    )

    st.plotly_chart(fig, use_container_width=True)

    # -------------------------------------------------
    # CITY DATA TABLE
    # -------------------------------------------------

    st.subheader("City-wise Detailed Metrics")

    display_columns = [
        "city",
        "experiment_group",
        "assigned_customers",
        "delivered_orders",
        "night_delivered_orders",
        "customer_conversion_pct",
        "night_customer_conversion_pct",
        "total_cm_per_customer",
        "night_cm_per_customer",
        "total_cm_per_order",
        "night_cm_per_order"
    ]

    st.dataframe(
        city_view[display_columns],
        use_container_width=True,
        hide_index=True
    )

    st.caption(
        "City-level metrics use assigned customers as the denominator. "
        "Contribution margin is based on delivered orders."
    )


# =====================================================
# 10. FOOTER
# =====================================================

st.divider()

st.caption(
    "Zippto Night Owl Experiment | "
    "Control vs Free Delivery | Customer-level analysis"
)
