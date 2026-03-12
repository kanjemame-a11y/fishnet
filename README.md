FishNet is a blockchain-based fishery monitoring system built on Stacks using Clarity smart contracts. The system tracks and limits overfishing by managing fishing quotas, recording catches, and enforcing sustainable fishing practices.

## Features

### Core Functionality
- **Vessel Registration**: Register fishing vessels with owner information
- **Quota Management**: Set and track fishing quotas by species and time period
- **Catch Recording**: Log fishing activities with location, species, and quantity
- **Quota Enforcement**: Prevent overfishing by enforcing quota limits
- **Compliance Monitoring**: Track vessel compliance with fishing regulations

### Key Components
- **Vessel Management**: Register and manage fishing vessel information
- **Species Quota System**: Define quotas for different fish species
- **Catch Logging**: Record all fishing activities with timestamps
- **Enforcement Mechanisms**: Automatic quota limit enforcement
- **Reporting System**: Generate compliance and catch reports

## Smart Contract Architecture

### Data Structures
- **Vessels**: Store vessel ID, owner, license status, and registration info
- **Quotas**: Define species-specific quotas with limits and time periods
- **Catches**: Log individual fishing events with full details
- **Compliance**: Track vessel compliance status and violations

### Key Functions
- `register-vessel`: Register a new fishing vessel
- `set-quota`: Define fishing quotas for species
- `record-catch`: Log a fishing event
- `check-quota`: Verify remaining quota for species
- `get-vessel-catches`: Retrieve catch history for a vessel

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain development environment

### Installation
1. Clone the repository
2. Navigate to the project directory
3. Run `clarinet check` to validate contracts
4. Use `clarinet console` for testing

### Usage
1. Register fishing vessels using `register-vessel`
2. Set species quotas with `set-quota`
3. Record fishing catches via `record-catch`
4. Monitor compliance and remaining quotas

## Contract Functions

### Administrative Functions
- Register and manage fishing vessels
- Set and update fishing quotas
- Monitor system compliance

### Public Functions
- Record fishing catches
- Check quota availability
- Query vessel information
- Retrieve catch history

## Security Features
- Owner-only administrative functions
- Quota limit enforcement
- Input validation for all parameters
- Immutable catch records

## Environmental Impact
FishNet promotes sustainable fishing by:
- Preventing quota overages
- Providing transparent catch tracking
- Enabling regulatory compliance
- Supporting conservation efforts

## Development
Built with Clarity smart contracts on the Stacks blockchain, ensuring transparency, immutability, and decentralized governance of fishing activities.