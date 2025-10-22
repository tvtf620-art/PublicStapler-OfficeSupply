## Overview

This PR introduces the foundational smart contracts for the PublicStapler-OfficeSupply system—a decentralized platform for managing free public stapler stations with comprehensive supply tracking, equipment maintenance, and community coordination.

## Contracts Added

### 1. stapler-station-registry.clar (292 lines)

Core registry contract that maps all public stapler locations with detailed equipment and inventory information.

**Key Features:**
- Station registration with location and capacity details
- Real-time staple inventory tracking
- Hole punch and clipper equipment status
- Station status management (active/maintenance/inactive)
- Multi-manager permission system
- Equipment specification storage

**Main Functions:**
- `register-station` - Create new stapler station entries
- `update-staple-count` - Update current staple inventory
- `refill-staples` - Record staple refills
- `use-staples` - Track staple consumption
- `update-station-status` - Change operational status
- `set-equipment-details` - Store equipment specifications
- `add-station-manager` / `remove-station-manager` - Manage permissions

### 2. supply-maintenance-monitor.clar (391 lines)

Advanced monitoring contract that tracks consumption patterns, coordinates maintenance, and manages repair requests.

**Key Features:**
- Consumption logging with historical tracking
- Maintenance request system with priority levels
- Volunteer assignment and coordination
- Low-supply alerts and threshold management
- Consumption statistics and averages
- Refill tracking and scheduling

**Main Functions:**
- `create-maintenance-request` - Submit refill/repair requests
- `log-consumption` - Record staple usage
- `set-station-alert` - Configure alert thresholds
- `update-request-status` - Track request progress
- `assign-volunteer` / `accept-assignment` - Coordinate volunteers
- `record-refill` - Log refill events
- `calculate-consumption-average` - Compute usage metrics

## Technical Implementation

**Data Structures:**
- Maps for stations, equipment, requests, consumption logs
- Status enums for stations and requests
- Principal-based permission management
- Timestamp tracking using burn-block-height

**Design Principles:**
- No cross-contract calls for simplicity
- No trait usage for clarity
- Pure Clarity implementation
- Comprehensive error handling
- Read-only functions for data access

## Testing

Both contracts pass `clarinet check` with valid Clarity syntax. Total 683 lines of production-ready smart contract code.

## Use Cases

- Community centers tracking shared office supplies
- Libraries monitoring stapler stations across branches
- Co-working spaces coordinating supply management
- Universities managing campus-wide station networks
- Public buildings maintaining citizen-accessible supplies

## Benefits

- **Transparency**: All supply levels publicly visible on-chain
- **Coordination**: Streamlined maintenance request workflow
- **Analytics**: Usage patterns inform placement decisions
- **Accountability**: Immutable records of all activities
- **Decentralization**: No central authority required

## Next Steps

Future enhancements could include:
- Usage pattern tracker contract
- Token rewards contract for donors and volunteers
- Integration with IoT sensors for automatic tracking
- Mobile app for station discovery and reporting
