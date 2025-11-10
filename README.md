# Rental Assistance Voucher Program

A blockchain-based housing support platform managing Section 8 vouchers, landlord participation, unit inspections, and rent payment processing to ensure safe, affordable housing for eligible tenants.

## Overview

The Rental Assistance Voucher Program System provides transparent, immutable tracking of housing vouchers, tenant eligibility, landlord participation, unit inspections, and rent payments to streamline affordable housing administration.

## Core Features

### Voucher Management
- Issue vouchers to eligible tenants with assistance amounts
- Track voucher status and expiration dates
- Monitor voucher utilization and availability
- Support various voucher types (Section 8, emergency, special needs)

### Tenant Eligibility
- Verify tenant income and household composition
- Track eligibility periods and recertification dates
- Document income changes and adjustments
- Maintain tenant participation history

### Landlord Participation
- Register landlords and rental properties
- Track landlord compliance and performance
- Manage property participation status
- Process landlord payments

### Unit Inspections
- Schedule Housing Quality Standards (HQS) inspections
- Document inspection findings and violations
- Track re-inspections and compliance
- Approve units for voucher use

### Rent Payment Processing
- Calculate tenant and program payment portions
- Process monthly rent payments to landlords
- Track payment history and schedules
- Handle payment adjustments

## Smart Contract

### voucher-program-administrator
Primary contract managing voucher issuance, tenant eligibility verification, unit inspection coordination, rent payment processing, and landlord participation tracking.

## Getting Started

```bash
cd Rental-assistance-voucher-program
clarinet check
clarinet test
```

## Contract Interaction

### Issue Voucher
```clarity
(contract-call? .voucher-program-administrator issue-voucher tenant-principal assistance-amount expiration-date)
```

### Register Landlord
```clarity
(contract-call? .voucher-program-administrator register-landlord landlord-principal property-address)
```

### Schedule Inspection
```clarity
(contract-call? .voucher-program-administrator schedule-inspection unit-id inspection-date inspector-principal)
```

**Built with Clarity on Stacks Blockchain**
