# Immunization Chain Tracker Contract

## Overview

The Immunization Chain Tracker is a blockchain-based smart contract system designed to manage the complete vaccine supply chain from manufacturing through patient administration. Built on the Stacks blockchain using Clarity, this contract provides a decentralized, transparent, and immutable platform for vaccine management, ensuring integrity throughout the cold chain, preventing counterfeit vaccines, and maintaining comprehensive immunization records.

## Key Features

### Vaccine Batch Management
- Register and track vaccine batches with complete manufacturing details
- Monitor dose availability in real-time
- Track expiration dates and enforce usage before expiry
- Record storage temperatures and cold chain compliance
- Update batch status throughout the lifecycle

### Cold Chain Integrity
- Enforce strict temperature storage requirements (between -70°C and 8°C)
- Record temperature breach events
- Automatically flag compromised batches after multiple violations
- Maintain temperature reading history for facilities

### Patient Immunization Records
- Create comprehensive immunization histories for each patient
- Track multiple doses with proper sequencing
- Enforce minimum intervals between doses (21 days)
- Record administration location and healthcare provider
- Support for medical exemptions and adverse event reporting
- Limit maximum doses per patient (4 doses)

### Healthcare Provider Management
- Register authorized healthcare providers with credentials
- Associate providers with specific facilities
- Validate license expiration dates
- Restrict sensitive operations to authorized personnel only

### Storage Facility Tracking
- Register healthcare facilities with capacity limits
- Monitor current inventory levels
- Maintain historical temperature readings
- Track facility addresses and storage capabilities

## Smart Contract Architecture

### Data Structures

#### Batch Inventory
Stores comprehensive information about each vaccine batch:
- Manufacturer and product name
- Manufacturing and expiration timestamps
- Available dose count
- Storage temperature and breach count
- Current status and facility location
- Additional notes

#### Patient Records
Maintains complete immunization history:
- List of up to 10 vaccination events
- Total doses administered
- Reported side effects (up to 5)
- Optional exemption reasons
- Each vaccination record includes batch reference, timestamp, product name, dose sequence, provider, location, and next scheduled dose

#### Provider Credentials
Tracks authorized healthcare providers:
- Role designation
- Affiliated facility
- License validity period

#### Facility Inventory
Manages storage facility information:
- Physical address
- Storage capacity and current inventory
- Temperature reading history (up to 100 readings)

### Constants and Thresholds

- Minimum storage temperature: -70°C
- Maximum storage temperature: 8°C
- Required dose interval: 21 days
- Maximum doses per patient: 4
- Maximum temperature breaches before batch compromise: 2

## Core Functions

### Administrative Functions

#### change-admin
Transfer contract administration rights to a new principal.
- Parameters: new-admin (principal)
- Access: Admin only
- Returns: Success or error code

#### add-provider
Register a new healthcare provider with credentials.
- Parameters: provider-address, provider-role, affiliated-facility, license-expiration
- Access: Admin only
- Returns: Success or error code

#### add-facility
Register a new storage facility.
- Parameters: facility-name, physical-address, storage-capacity
- Access: Admin only
- Returns: Success or error code

### Batch Management Functions

#### create-batch
Register a new vaccine batch in the system.
- Parameters: batch-identifier, manufacturer-name, vaccine-product, production-timestamp, expiration-timestamp, initial-doses, temperature, storage-facility
- Access: Authorized providers only
- Validations: Unique batch ID, positive dose count, valid temperature range, future expiration, valid facility
- Returns: Success or error code

#### modify-batch-status
Update the operational status of a vaccine batch.
- Parameters: batch-identifier, updated-status
- Access: Authorized providers only
- Returns: Success or error code

#### record-temperature-breach
Log a cold chain temperature violation event.
- Parameters: batch-identifier, recorded-temperature
- Access: Authorized providers only
- Effect: Increments breach count, automatically marks batch as "compromised" after 2 breaches
- Returns: Success or error code

### Vaccination Functions

#### record-vaccination
Administer a vaccine dose to a patient and record the event.
- Parameters: patient-identifier, batch-identifier, administration-location
- Access: Authorized providers only
- Validations:
  - Batch has available doses
  - Batch is active and not expired
  - Patient hasn't exceeded maximum doses
  - Minimum interval between doses is met (for subsequent doses)
- Effects:
  - Decrements batch inventory
  - Creates or updates patient immunization record
  - Calculates next scheduled dose date
- Returns: Success or error code

### Read-Only Functions

#### get-admin
Retrieve the current contract administrator's address.
- Returns: Principal address

#### is-provider-authorized
Check if a provider has valid credentials.
- Parameters: provider (principal)
- Returns: Boolean

#### get-batch-info
Retrieve complete information about a vaccine batch.
- Parameters: batch-id
- Returns: Batch data or none

#### get-patient-history
Retrieve complete immunization record for a patient.
- Parameters: patient-id
- Returns: Patient record or none

#### get-facility-info
Retrieve information about a storage facility.
- Parameters: facility-name
- Returns: Facility data or none

#### is-batch-usable
Verify if a vaccine batch is valid for administration.
- Parameters: batch-id
- Returns: Boolean (checks status, dose availability, expiration, and temperature breach count)

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (100): Caller lacks required permissions
- ERR-INVALID-BATCH-DATA (101): Batch data validation failed
- ERR-BATCH-ALREADY-EXISTS (102): Batch ID already registered
- ERR-BATCH-NOT-FOUND (103): Specified batch does not exist
- ERR-INSUFFICIENT-DOSES (104): Batch has no available doses
- ERR-INVALID-PATIENT-DATA (105): Patient data validation failed
- ERR-PATIENT-ALREADY-DOSED (106): Patient already received this dose
- ERR-TEMPERATURE-VIOLATION (107): Temperature outside acceptable range
- ERR-BATCH-EXPIRED (108): Batch expiration date has passed
- ERR-INVALID-FACILITY (109): Facility data validation failed
- ERR-MAX-DOSES-EXCEEDED (110): Patient exceeded maximum allowed doses
- ERR-DOSE-INTERVAL-VIOLATION (111): Insufficient time between doses
- ERR-ADMIN-ONLY (112): Operation restricted to administrator
- ERR-INVALID-INPUT-DATA (113): General input validation failure
- ERR-INVALID-EXPIRATION (114): Invalid expiration timestamp
- ERR-INVALID-CAPACITY (115): Invalid facility capacity value
- ERR-INVALID-PRINCIPAL (116): Invalid principal address provided
- ERR-SELF-TRANSFER (117): Cannot transfer to same address

## Security Features

### Access Control
- Administrative functions restricted to contract admin
- Batch and vaccination operations require authorized provider credentials
- Provider licenses validated with expiration dates
- Principal address validation prevents zero-address usage

### Data Integrity
- Immutable audit trail of all vaccinations
- Batch uniqueness enforced
- Temperature monitoring with automatic batch flagging
- Expiration date enforcement
- Dose interval validation prevents premature subsequent doses

### Input Validation
- Comprehensive text field validation for minimum lengths
- Timestamp validation ensures future dates where required
- Quantity validation requires positive values
- Temperature range validation for cold chain compliance
- Principal address validation

## Use Cases

### Public Health Authorities
- Track vaccine distribution across regions
- Monitor cold chain compliance
- Identify compromised batches quickly
- Generate immunization coverage statistics
- Audit vaccine administration records

### Healthcare Providers
- Verify vaccine batch authenticity
- Access patient immunization histories
- Record vaccinations with complete traceability
- Monitor facility inventory levels
- Ensure proper dosage intervals

### Patients
- Verify vaccination records
- Access complete immunization history
- Confirm vaccine batch authenticity
- Track next scheduled doses

### Manufacturers and Distributors
- Register authentic vaccine batches
- Track distribution and usage
- Monitor cold chain integrity
- Verify batch status before distribution

## Deployment Considerations

### Initial Setup
1. Deploy contract (deployer becomes initial admin)
2. Register all storage facilities
3. Register authorized healthcare providers
4. Begin batch registration and vaccine administration

### Ongoing Management
- Regularly update provider license expiration dates
- Monitor temperature breach events
- Update batch statuses as needed
- Archive or mark expired batches

### Integration Points
- Patient identification systems
- Facility temperature monitoring systems
- Healthcare provider credential databases
- Regulatory reporting systems

## Compliance and Regulatory Features

- Complete audit trail for regulatory compliance
- Immutable vaccination records
- Temperature monitoring for FDA/WHO guidelines
- Batch traceability for recall scenarios
- Provider credential validation
- Dose interval enforcement per CDC guidelines

## Limitations

- Maximum 10 vaccination events per patient record
- Maximum 5 reported side effects per patient
- Maximum 100 temperature readings per facility
- Text field length restrictions for efficiency
- No built-in encryption (data is publicly readable on blockchain)