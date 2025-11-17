DocuFlow: Cross-Border Shipping Document Verification System

A blockchain-based smart contract for automated customs paperwork processing and cargo release on the Stacks network.

 Overview

DocuFlow is a Clarity smart contract designed to streamline international shipping by automating the verification of customs documents. It ensures all required documents are validated before cargo release, reducing processing time and eliminating manual paperwork delays.

 Features

 Automated Document Verification: Submit and verify shipping documents with cryptographic validation
 MultiVerifier Architecture: Support for multiple authorized verifiers to validate documents
 Shipment Tracking: Complete lifecycle management from creation to cargo release
 RealTime Status: Query verification progress at any time
 Audit Trail: Immutable record of all verification events with timestamps and verifier information
 Error Handling: Comprehensive error codes for debugging and monitoring

 Contract Functions

 Public Functions

 createshipment
Creates a new shipment with specified requirements.
 Parameters: shipmentid, origin, destination, requireddocs, cargovalue
 Access: Contract owner only
 Returns: (ok true) or error code

 submitdocument
Submits a document for verification.
 Parameters: shipmentid, docid, doctype, dochash
 Access: Public
 Returns: (ok true) or error code

 addverifier
Adds an address as an authorized verifier.
 Parameters: address
 Access: Contract owner only
 Returns: (ok true) or error code

 verifydocument
Verifies and approves a submitted document.
 Parameters: shipmentid, docid
 Access: Contract owner or authorized verifier
 Returns: (ok true) or error code

 releasecargo
Releases cargo when all required documents are verified.
 Parameters: shipmentid
 Access: Contract owner only
 Returns: (ok true) or error code

 ReadOnly Functions

 getshipment
Retrieves shipment details and verification progress.

 getdocument
Retrieves document verification status.

 getverificationstatus
Returns complete verification status for a shipment.

 isverifieraddress
Checks if an address is an authorized verifier.

 Error Codes

 401: Unauthorized access
 404: Shipment not found
 405: Document not found
 406: Invalid status transition
 407: Not all required documents verified

 Data Structures

 Shipment

{
  origin: string,
  destination: string,
  requireddocs: uint,
  verifieddocs: uint,
  status: uint,
  cargovalue: uint,
  createdat: uint,
  releasedat: optional<uint>
}


 Document

{
  doctype: string,
  dochash: buff,
  verified: bool,
  verifiedat: optional<uint>,
  verifiedby: optional<principal>
}


 Shipment Status

 0: Pending (awaiting documents)
 1: In Review (documents submitted)
 2: Verified (all documents validated)
 3: Released (cargo cleared for delivery)

 Usage Example

clarity
 Create a shipment requiring 3 documents
(contractcall? .docuflow createshipment u1001 "Singapore" "New York" u3 u100000)

 Submit documents
(contractcall? .docuflow submitdocument u1001 u1 "invoice" 0xabcd1234...)
(contractcall? .docuflow submitdocument u1001 u2 "packinglist" 0xefgh5678...)
(contractcall? .docuflow submitdocument u1001 u3 "customsform" 0xijkl9012...)

 Verify documents
(contractcall? .docuflow verifydocument u1001 u1)
(contractcall? .docuflow verifydocument u1001 u2)
(contractcall? .docuflow verifydocument u1001 u3)

 Release cargo
(contractcall? .docuflow releasecargo u1001)

 Check status
(contractcall? .docuflow getverificationstatus u1001)


 Deployment

 Prerequisites
 Stacks CLI installed
 Bitcoin wallet with testnet STX tokens

 Steps
bash
clarinet contract install docuflow
clarinet deployments generate
clarinet deployments apply


 Testing

Run the test suite with Clarinet:
bash
clarinet check
clarinet test


 Security Considerations

 Only contract owner can create shipments and release cargo
 All verifiers are whitelisted by contract owner
 Document verification requires explicit approval
 Immutable audit trail for compliance
 Hashbased document validation prevents tampering

 License

MIT

 Support

For issues or feature requests, please open an issue on the repository.