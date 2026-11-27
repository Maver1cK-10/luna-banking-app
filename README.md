# Luna Banking App

### Salesforce-Based Retail Banking CRM and Loan Management System

Luna Banking App is a Salesforce Lightning application demonstrating retail banking workflows, loan origination, EMI management, payment tracking, collections, reporting, and role-based access control.

The project uses Salesforce declarative automation, Apex, Lightning Web Components (LWC), asynchronous processing, and simulated external integrations.

**Platform:** Salesforce Lightning Platform
**Development environment:** Salesforce Developer Edition, Agentforce Vibes IDE
**Source API version:** 68.0
**Primary language:** Apex, JavaScript, HTML, XML
**Currency:** USD

## 1. Project Overview

The application models a simplified retail banking lifecycle:

1. Register customers and manage bank branches.
2. Create and submit loan applications.
3. Route loan applications through an approval workflow.
4. Create loan accounts for approved applications.
5. Generate EMI repayment schedules after disbursement.
6. Record payments and track installment status.
7. Identify overdue installments and manage collection cases.
8. Monitor loan portfolios through reports and dashboards.

This is an educational and portfolio project, not a production banking or payment-processing system.

## 2. Technology Stack

| Layer | Technology |
|---|---|
| Application | Salesforce Lightning Experience |
| Backend | Apex classes and triggers |
| Frontend | Lightning Web Components |
| Automation | Salesforce Flows and Approval Process |
| Asynchronous processing | Batch Apex, Queueable Apex, Schedulable Apex |
| Integration | REST callout using Named Credentials; simulated SOAP service |
| Data | Salesforce custom objects and relationships |
| Security | Profiles, permission sets, sharing rules, public groups |
| Analytics | Salesforce Reports and Dashboards |
| Testing | Apex unit tests and HTTP callout mocks |
| Source control | Git and GitHub |

## 3. Data Model

The application contains eight custom objects:

| Object | Purpose |
|---|---|
| `Branch__c` | Bank branch details |
| `Customer__c` | Customer profile, KYC information and credit score |
| `Loan_Application__c` | Loan requests, terms and approval status |
| `Loan_Account__c` | Approved loans and disbursement details |
| `EMI_Schedule__c` | Scheduled installments, due dates and repayment status |
| `Payment__c` | Payments recorded against installments |
| `Fixed_Deposit__c` | Fixed-deposit records and maturity information |
| `Collection_Case__c` | Overdue-loan follow-up and collection tracking |

The metadata includes custom fields, relationships, validation rules and list views.

## 4. Loan Origination and Approval

The loan origination workflow combines Salesforce Flow, approval automation and Apex.

**Main components:**

- `Luna_Loan_Application_Wizard` — screen Flow for loan application entry
- `Luna_Loan_Approval_Routing` — record-triggered routing Flow
- `Luna_Loan_Approval_Process` — formal approval process
- `LoanApplicationTrigger` — Apex trigger for loan application events
- `LoanApplicationHandler` — loan processing business logic

The approval workflow models review through Credit Manager and senior approval roles. Approval-related automation supports the creation of associated loan accounts.

## 5. EMI and Payment Management

**EMI generation**

`LoanAccountTrigger` works with `EMIGenerator` to create an installment schedule when a loan reaches the required disbursement state.

The EMI schedule tracks:

- Due date
- Installment amount
- Principal
- Interest
- Payment status

**Payment tracking**

The application records payments against EMI schedules and updates installment status using Salesforce automation.

**Automated reminders**

`EMIReminderBatch` and `EMIReminderScheduler` support reminder notifications for installments approaching their due dates.

## 6. Collections and Risk Monitoring

Overdue payment monitoring is implemented using:

- `OverdueCollectionBatch`
- `OverdueCollectionScheduler`
- `CollectionDashboardController`

These components support overdue installment processing, collection-case management and simplified non-performing asset (NPA) monitoring.

NPA classifications in this demonstration are simplified and should not be treated as an implementation of regulatory banking standards.

## 7. Lightning Web Components

Four custom LWC components provide the primary user interface.

| Component | Function |
|---|---|
| `loanApplicationTracker` | Displays loan application progress and status |
| `emiCalendar` | Displays loan repayment schedules |
| `creditScoreWidget` | Shows customer credit information |
| `collectionDashboard` | Presents collection and overdue-loan metrics |

The components are embedded in the Luna Banking Lightning application and relevant record pages.

Currency displays use USD.

## 8. External Integrations

### Credit Bureau REST Integration

`CreditBureauReviewJob` implements Queueable Apex and `Database.AllowsCallouts`.

It uses:

- Named Credential: `Luna_Credit_Bureau`
- External Credential: `Luna_Credit_Bureau_Auth`
- A simulated external HTTP endpoint
- HTTP callout mocking in Apex tests

Authentication and endpoint configuration must be reviewed and configured appropriately when deploying to another Salesforce org.

### SOAP Integration

The project also includes a simulated core banking system SOAP integration exercise. The corresponding service metadata should be retrieved and included in the repository if available in the source org.

Neither integration represents a live production banking service.

## 9. Reports and Dashboard

The application includes three reports:

1. **Luna Loan Portfolio Summary**
2. **Luna EMI Collection Report**
3. **Luna NPA Aging Report**

The **Luna Risk Management Dashboard** brings together loan portfolio, collection, overdue and risk metrics.

The dashboard uses an org-specific running-user configuration, which must be reviewed when deploying to a different org.

## 10. Security and Access Control

The application demonstrates Salesforce access controls using:

- Custom banking profiles
- Permission sets, including `KYC_Viewer`
- Public groups for relationship managers and collection agents
- Criteria-based sharing rules
- Organization-wide sharing configuration
- Field-level security for customer identity information

Sensitive customer fields such as PAN and Aadhaar require restricted access.

The repository contains metadata and source code, not an export of actual customer records.

Security settings should be reviewed and validated separately before deployment in any real-world environment.

## 11. Project Structure

```text
force-app/
  main/
    default/
      applications/
      approvalProcesses/
      classes/
      dashboards/
      externalCredentials/
      flexipages/
      flows/
      groups/
      lwc/
      namedCredentials/
      objects/
      permissionsets/
      profiles/
      reports/
      sharingRules/
      triggers/

config/
scripts/
sfdx-project.json
package.json
README.md
```

## 12. Setup and Deployment

### Prerequisites

- A Salesforce development org
- Salesforce CLI
- Visual Studio Code with Salesforce extensions, or Agentforce Vibes IDE
- Permission to deploy Salesforce metadata

### Authenticate

```bash
sf org login web
```

For browser-based development, use an already authorized Salesforce org where applicable.

### Confirm org access

```bash
sf org list
```

### Deploy

Deployment should be performed in dependency-aware stages.

Custom objects, fields, access controls, public groups, application metadata, Apex, Flows, approval processes and analytics may depend on one another.

Review the metadata and target-org configuration before deploying. A full deployment into an empty org is not guaranteed to succeed without additional setup.

### Run Apex tests

```bash
sf apex run test --test-level RunLocalTests --result-format human --code-coverage --wait 30
```

### Post-deployment configuration

Depending on the target Salesforce org:

- Assign appropriate profiles and permission sets.
- Verify object, field and record access.
- Configure the external integration endpoint and authentication.
- Activate and test the required Flows and approval process.
- Set up scheduled Apex jobs where required.
- Verify Lightning Page assignments.
- Review dashboard running-user access.
- Create demonstration records for functional testing.

## 13. Testing

The development org's most recent comprehensive local Apex regression run reported:

| Metric | Result |
|---|---|
| Apex test methods | 27 passed |
| Test pass rate | 100% |
| Org-wide Apex coverage | 77% |

Salesforce CLI output also reported 33 tests run when including test setup executions.

Testing covers the loan workflow, EMI generation, scheduled jobs, dashboard controllers and mocked credit bureau callouts.

These results describe the tested development org state; results may differ in another org or after source changes.

## 14. Limitations

- This project is a simulated banking application.
- Credit bureau integration uses a demonstration endpoint.
- Actual banking transactions and real payment-gateway integrations are not implemented.
- Automated processing may require scheduled jobs to be configured manually.
- Salesforce security and approval configurations require target-org validation.
- Analytics require appropriate sample data.
- Org-specific usernames and configurations may need adjustment.
- Regulatory compliance and production security have not been independently certified.

## 15. Future Enhancements

Potential extensions include customer self-service, production-grade integration authentication, improved loan risk assessment, automated reconciliation, advanced portfolio analytics and comprehensive CI/CD deployment automation.

---

**Project:** Luna Banking App
**Category:** Salesforce Development / Banking CRM / Loan Management
**Status:** Functional development project, prepared for source control and portfolio demonstration
