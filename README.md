&#x20;\<div align="center">

# 🛵 Delivery Growth & Profitability

### Evaluating the Impact of Free Delivery on Customer Conversion, Order Growth & Contribution Margin

\<a href="[https://zippto-night-owl-analysis-26.streamlit.app/](https://zippto-night-owl-analysis-26.streamlit.app/)">   \<img src="[https://img.shields.io/badge/LIVE_DASHBOARD-Open_App-FF4B4B?style=for-the-badge&logo=streamlit&logoColor=white](https://img.shields.io/badge/LIVE_DASHBOARD-Open_App-FF4B4B?style=for-the-badge\&logo=streamlit\&logoColor=white)" alt="Live Dashboard"/> \</a>

\<br/> \<br/>

\<img src="[https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white](https://img.shields.io/badge/Python-3776AB?style=for-the-badge\&logo=python\&logoColor=white)" alt="Python"/> \<img src="[https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge\&logo=mysql\&logoColor=white)" alt="MySQL"/> \<img src="[https://img.shields.io/badge/Pandas-150458?style=for-the-badge&logo=pandas&logoColor=white](https://img.shields.io/badge/Pandas-150458?style=for-the-badge\&logo=pandas\&logoColor=white)" alt="Pandas"/> \<img src="[https://img.shields.io/badge/NumPy-013243?style=for-the-badge&logo=numpy&logoColor=white](https://img.shields.io/badge/NumPy-013243?style=for-the-badge\&logo=numpy\&logoColor=white)" alt="NumPy"/> \<img src="[https://img.shields.io/badge/SciPy-8CAAE6?style=for-the-badge&logo=scipy&logoColor=white](https://img.shields.io/badge/SciPy-8CAAE6?style=for-the-badge\&logo=scipy\&logoColor=white)" alt="SciPy"/> \<img src="[https://img.shields.io/badge/Plotly-3F4F75?style=for-the-badge&logo=plotly&logoColor=white](https://img.shields.io/badge/Plotly-3F4F75?style=for-the-badge\&logo=plotly\&logoColor=white)" alt="Plotly"/> \<img src="[https://img.shields.io/badge/Streamlit-FF4B4B?style=for-the-badge&logo=streamlit&logoColor=white](https://img.shields.io/badge/Streamlit-FF4B4B?style=for-the-badge\&logo=streamlit\&logoColor=white)" alt="Streamlit"/> \<img src="[https://img.shields.io/badge/Git%20%26%20GitHub-181717?style=for-the-badge&logo=github&logoColor=white](https://img.shields.io/badge/Git%20%26%20GitHub-181717?style=for-the-badge\&logo=github\&logoColor=white)" alt="GitHub"/>

\<br/>

**An End-to-End Business Analytics & A/B Testing Project**

\</div>


---

## 📌 Project Overview

Does offering Free Delivery actually improve business profitability?

Food delivery platforms frequently use free delivery promotions to attract customers and increase order volume. However, higher order volume does not necessarily translate into higher profitability.

This project evaluates the impact of a Free Delivery experiment on customer behaviour and business performance using SQL, Python, statistical analysis, and an interactive Streamlit dashboard.

The analysis focuses on:

- Customer conversion and ordering behaviour.
- Overall and night-time order growth.
- Contribution margin and profitability.
- City-wise experiment performance.
- Statistical significance of observed differences.

## 🎯 Business Problem

The business wants to understand whether offering Free Delivery is an effective growth strategy.

The key business questions are:

1. Does Free Delivery increase customer ordering activity?
2. Does it encourage more night-time orders?
3. Does the increase in order volume compensate for the additional delivery-related costs?
4. How does the experiment perform across different cities?
5. Should the business continue offering Free Delivery?

The objective is to identify whether Free Delivery creates sustainable growth or increases order volume at the expense of profitability.

## 🧪 Experiment Design

An A/B testing approach was used to compare two customer groups.

| Parameter               | Details                      |
| ----------------------- | ---------------------------- |
| Experiment Type         | A/B Test                     |
| Control Group           | Standard Delivery            |
| Treatment Group         | Free Delivery                |
| Total Customers         | 42,000                       |
| Control Customers       | 20,902                       |
| Free Delivery Customers | 21,098                       |
| Assignment Date         | 28 September 2026            |
| Analysis Cutoff         | 23 November 2026 (exclusive) |
| Statistical Unit        | Customer                     |

### Experimental Approach

- Customers were assigned to either Control or Free Delivery groups.
- All assigned customers were included in the analysis, including customers who placed zero orders.
- Only orders placed on or after the customer's experiment assignment were considered.
- Customer-level metrics were used for the primary experiment evaluation.
- An Intention-to-Treat (ITT) approach was followed.

This ensures that the analysis evaluates the impact of the experiment on all assigned customers rather than only customers who placed orders.

## 🛠️ Technology Stack

| Technology   | Purpose                                                         |
| ------------ | --------------------------------------------------------------- |
| MySQL        | Data cleaning, transformation, joins, aggregations and analysis |
| Python       | Data analysis and statistical calculations                      |
| Pandas       | Data manipulation and processing                                |
| NumPy        | Numerical operations                                            |
| SciPy        | Statistical hypothesis testing                                  |
| Plotly       | Interactive visualizations                                      |
| Streamlit    | Interactive dashboard development                               |
| Git & GitHub | Version control and project management                          |

## 💰 Contribution Margin Methodology

A major objective of this project is to evaluate profitability rather than looking only at order growth.

Contribution Margin was calculated using the following approach:

### 1. Platform Revenue

Platform Revenue = (GMV - Discount) × 22% + Delivery Fee

### 2. Contribution Margin

Contribution Margin = Platform Revenue - Rider Cost - Packaging Cost

### Cost Assumptions

| Component           | Calculation               |
| ------------------- | ------------------------- |
| Platform Commission | 22% of GMV after discount |
| Delivery Fee        | Added to platform revenue |
| Rider Cost          | Based on order-hour       |
| Packaging Cost      | ₹7 per delivered order    |
| Night Period        | 12:00 AM – 03:59 AM       |
| Day Period          | 04:00 AM – 11:59 PM       |

Night-time store fixed costs were accounted for separately in the SQL analysis rather than being deducted again from the order-level contribution margin.

## 📊 Key Findings

The experiment revealed an important trade-off between order growth and profitability.

### Customer-Level Performance

| Metric                      | Control | Free Delivery |
| --------------------------- | ------: | ------------: |
| Delivered Orders / Customer |  4.0714 |        4.2006 |
| Night Orders / Customer     |  0.6501 |        0.7467 |
| Total CM / Customer         | ₹371.84 |       ₹364.37 |
| Night CM / Customer         |  ₹40.30 |        ₹27.82 |

### Impact of Free Delivery

| Metric                      |  Impact |
| --------------------------- | ------: |
| Delivered Orders / Customer |  +3.17% |
| Night Orders / Customer     | +14.86% |
| Total CM / Customer         |  -2.01% |
| Night CM / Customer         | -30.96% |

### Key Business Observation

Free Delivery increased customer ordering activity, particularly during night hours.

However, the additional order volume did not translate into better contribution margin per customer.

The treatment group generated more delivered orders but lower overall contribution margin per customer.

## 📈 Statistical Analysis

Welch's Independent Two-Sample T-Test was used to compare customer-level metrics between Control and Free Delivery groups.

### Primary Metric: Total Contribution Margin per Customer

| Metric           |            Result |
| ---------------- | ----------------: |
| Control Mean     |           ₹371.84 |
| Treatment Mean   |           ₹364.37 |
| Difference       |            -₹7.47 |
| P-value          |            0.0204 |
| Bootstrap 95% CI | [-₹13.87, -₹1.18] |

**Interpretation:**

The p-value is below the 0.05 significance threshold, indicating a statistically significant decrease in total contribution margin per customer in the Free Delivery group.

The bootstrap confidence interval also remains below zero.

### Statistical Considerations

- Customer-level observations were used as the statistical unit.
- Welch's t-test was used without assuming equal group variances.
- Four customer-level metrics were examined.
- Secondary comparisons use unadjusted p-values and should be interpreted as exploratory.
- City-wise comparisons are descriptive and were not independently tested for statistical significance.

## 🌙 Day vs Night Analysis

The experiment showed different patterns across day and night periods.

**Daytime:**

- Free Delivery increased overall delivered orders.
- Daytime contribution margin per customer was slightly higher in the treatment group.

**Night-time:**

- Night orders per customer increased by approximately 14.86%.
- Night contribution margin per customer decreased by approximately 30.96%.
- Increased night-time ordering did not translate into improved night-time profitability.

This highlights why businesses should evaluate order growth and contribution margin together.

## 🏙️ City-wise Analysis

The experiment was also evaluated across four cities:

- Bengaluru
- Gurugram
- Hyderabad
- Mumbai

The city-level analysis compares:

- Customer conversion.
- Night customer conversion.
- Delivered orders.
- Total contribution margin per customer.
- Night contribution margin per customer.
- Day contribution margin per customer.

City-level customer denominators were derived from assigned customers rather than only customers who placed orders.

This helps preserve the correct experiment population when comparing customer conversion.

*Note: City-level results are descriptive comparisons and should not be interpreted as statistically significant treatment effects.*

## 💡 Business Recommendations

Based on the experiment findings:

1. **Avoid blanket Free Delivery:** The overall contribution margin per customer declined in the treatment group.

2. **Explore targeted promotions:** Consider offering Free Delivery to selected customer segments rather than the entire customer base.

3. **Test minimum basket values:** Evaluate whether minimum order values can help offset delivery-related costs.

4. **Review night-time economics:** Night-time order growth was accompanied by a substantial decline in contribution margin per customer.

5. **Run further experiments:** Test different promotional conditions and evaluate their impact on both customer behaviour and profitability.

The objective should be to achieve profitable order growth rather than simply maximizing order volume.

## 📊 Interactive Streamlit Dashboard

The project includes an interactive dashboard built using Streamlit and Plotly.

[**🚀 Open Live Dashboard**](https://zippto-night-owl-analysis-26.streamlit.app/)

### Dashboard Sections

| Section                | Description                                          |
| ---------------------- | ---------------------------------------------------- |
| Executive Overview     | Overall experiment performance and key business KPIs |
| Experiment Performance | Control vs Free Delivery comparison                  |
| Day vs Night Analysis  | Comparison of daytime and night-time performance     |
| City-wise Analysis     | City-level customer and profitability metrics        |

## 📁 Project Structure

```text
zippto-night-owl/
│
├── app.py
├── README.md
├── requirements.txt
├── .gitignore
│
├── assets/
│   └── zippto_logo.png
│
├── data/
│   └── processed/
│       ├── sql04_customer_level_experiment_3.csv
│       └── city_level_experiment.csv
│
├── sql/
│   ├── 01_data_cleaning.sql
│   ├── 02_data_exploration.sql
│   ├── 03_unit_economics.sql
│   └── 04_experiment_analysis.sql
|   └── 05_city_level_dashboard_export.sql 
│
└── notebooks/
```

*The structure above represents the intended project organization. Keep only folders and files that actually exist in the repository, and update filenames if your local names differ.*

## ⚙️ Run Locally

Follow these steps to run the dashboard on your local machine.

### 1. Clone the Repository

```bash
git clone https://github.com/Dhairya-v72/zippto-night-owl.git
```

### 2. Navigate to the Project Directory

```bash
cd zippto-night-owl
```

### 3. Create a Virtual Environment

```bash
python -m venv .venv
```

### 4. Activate the Environment

For Windows:

```bash
.venv\Scripts\activate
```

### 5. Install Dependencies

```bash
pip install -r requirements.txt
```

### 6. Run the Streamlit Dashboard

```bash
streamlit run app.py
```

The dashboard will open in your browser.

## 👨‍💻 Author

**Dhairya Vishwakarma**

B.Tech – Chemical Engineering
Motilal Nehru National Institute of Technology (MNNIT), Allahabad

- GitHub: [Dhairya-v72](https://github.com/Dhairya-v72)
- Project Repository: [zippto-night-owl](https://github.com/Dhairya-v72/zippto-night-owl)
- Live Dashboard: [Delivery Growth & Profitability](https://zippto-night-owl-analysis-26.streamlit.app/)

---

\<div align="center">

**If you found this project interesting, consider giving it a ⭐**

\</div>
