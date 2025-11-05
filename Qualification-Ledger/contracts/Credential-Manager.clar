;; Professional Credentials Registry Smart Contract
;; A blockchain-based credential verification platform enabling trusted validation
;; of educational qualifications, employment history, and professional certifications.
;; Authorized organizations verify credentials that users add to their decentralized profiles,
;; creating a tamper-proof system for background verification in hiring and recruitment.

;; Contract administrator set at deployment time
(define-constant contract-administrator tx-sender)

;; Error constants for transaction failures
(define-constant ERR-ADMINISTRATOR-ONLY (err u100))
(define-constant ERR-RECORD-NOT-FOUND (err u101))
(define-constant ERR-PERMISSION-DENIED (err u102))
(define-constant ERR-DUPLICATE-ENTRY (err u103))
(define-constant ERR-VALIDATION-FAILED (err u104))
(define-constant ERR-CERTIFICATION-EXPIRED (err u105))
(define-constant ERR-INVALID-PARAMETER (err u106))

;; Sequential identifiers for credential records
(define-data-var next-education-id uint u0)
(define-data-var next-employment-id uint u0)
(define-data-var next-certification-id uint u0)

;; Registry of authorized credential-issuing entities
(define-map credential-issuers
  { issuer-id: (string-ascii 64) }
  {
    name: (string-ascii 100),
    domain: (string-ascii 64),
    verification-status: bool,
    authorized-wallet: principal
  }
)

;; Individual user profile registry
(define-map professional-profiles
  { wallet-address: principal }
  {
    display-name: (string-ascii 100),
    contact-email: (string-ascii 100),
    metadata-url: (optional (string-utf8 256)),
    registration-timestamp: uint,
    last-modified-timestamp: uint
  }
)

;; Educational qualification records
(define-map academic-credentials
  { 
    credential-holder: principal,
    credential-id: (string-ascii 64)
  }
  {
    institution-id: (string-ascii 64),
    degree-name: (string-ascii 100),
    major-field: (string-ascii 100),
    enrollment-start: uint,
    graduation-date: uint,
    verification-status: bool,
    verifier-wallet: (optional principal),
    verification-timestamp: (optional uint),
    supporting-documents-url: (optional (string-utf8 256))
  }
)

;; Employment history records
(define-map work-history-credentials
  { 
    credential-holder: principal,
    credential-id: (string-ascii 64)
  }
  {
    employer-id: (string-ascii 64),
    position-title: (string-ascii 100),
    role-description: (string-utf8 500),
    start-date: uint,
    end-date: (optional uint),
    verification-status: bool,
    verifier-wallet: (optional principal),
    verification-timestamp: (optional uint),
    supporting-documents-url: (optional (string-utf8 256))
  }
)

;; Professional certification and skill records
(define-map skill-certifications
  { 
    credential-holder: principal,
    credential-id: (string-ascii 64)
  }
  {
    certification-name: (string-ascii 100),
    issuing-organization: (optional (string-ascii 64)),
    awarded-date: uint,
    expiration-date: (optional uint),
    verification-status: bool,
    verifier-wallet: (optional principal),
    verification-timestamp: (optional uint),
    supporting-documents-url: (optional (string-utf8 256))
  }
)

;; Validates issuer identifier meets minimum and maximum length requirements
(define-private (is-valid-issuer-id (issuer-identifier (string-ascii 64)))
  (and 
    (>= (len issuer-identifier) u1)
    (<= (len issuer-identifier) u64)
  )
)

;; Validates credential identifier meets minimum and maximum length requirements
(define-private (is-valid-credential-id (credential-identifier (string-ascii 64)))
  (and 
    (>= (len credential-identifier) u1)
    (<= (len credential-identifier) u64)
  )
)

;; Verifies the transaction sender is the contract administrator
(define-private (is-administrator)
  (is-eq tx-sender contract-administrator)
)

;; Verifies the transaction sender has authority for specified issuing organization
(define-private (has-issuer-authority (issuer-identifier (string-ascii 64)))
  (if (is-valid-issuer-id issuer-identifier)
    (match (map-get? credential-issuers { issuer-id: issuer-identifier })
      issuer-record (is-eq tx-sender (get authorized-wallet issuer-record))
      false
    )
    false
  )
)

;; Checks if caller can verify credentials for an organization
(define-private (can-verify-credentials (issuer-identifier (string-ascii 64)))
  (if (is-valid-issuer-id issuer-identifier)
    (or (is-administrator) (has-issuer-authority issuer-identifier))
    false
  )
)

;; Checks if a professional profile exists for the given wallet address
(define-private (profile-exists (user-wallet principal))
  (is-some (map-get? professional-profiles { wallet-address: user-wallet }))
)

;; Checks if a credential issuer is registered in the system
(define-private (issuer-exists (issuer-identifier (string-ascii 64)))
  (if (is-valid-issuer-id issuer-identifier)
    (is-some (map-get? credential-issuers { issuer-id: issuer-identifier }))
    false
  )
)

;; Checks if an academic credential record exists
(define-private (academic-credential-exists (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (is-some (map-get? academic-credentials { credential-holder: holder-wallet, credential-id: credential-identifier }))
    false
  )
)

;; Checks if an employment history record exists
(define-private (work-credential-exists (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (is-some (map-get? work-history-credentials { credential-holder: holder-wallet, credential-id: credential-identifier }))
    false
  )
)

;; Checks if a skill certification record exists
(define-private (certification-exists (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (is-some (map-get? skill-certifications { credential-holder: holder-wallet, credential-id: credential-identifier }))
    false
  )
)

;; Registers a new organization authorized to issue credential verifications
(define-public (register-credential-issuer 
    (issuer-identifier (string-ascii 64)) 
    (organization-name (string-ascii 100)) 
    (organization-domain (string-ascii 64)))
  (begin
    ;; Validate all input parameters
    (asserts! (is-valid-issuer-id issuer-identifier) ERR-INVALID-PARAMETER)
    (asserts! (>= (len organization-name) u1) ERR-INVALID-PARAMETER)
    (asserts! (>= (len organization-domain) u1) ERR-INVALID-PARAMETER)
    
    ;; Create issuer record with initial unverified status
    (let ((issuer-data {
          name: organization-name,
          domain: organization-domain,
          verification-status: false,
          authorized-wallet: tx-sender
        }))
      ;; Prevent duplicate registrations
      (if (issuer-exists issuer-identifier)
        ERR-DUPLICATE-ENTRY
        (ok (map-set credential-issuers { issuer-id: issuer-identifier } issuer-data))
      )
    )
  )
)

;; Grants verification status to a registered organization
(define-public (approve-credential-issuer (issuer-identifier (string-ascii 64)))
  (begin
    ;; Validate issuer identifier
    (asserts! (is-valid-issuer-id issuer-identifier) ERR-INVALID-PARAMETER)
    ;; Restrict to contract administrator
    (asserts! (is-administrator) ERR-ADMINISTRATOR-ONLY)
    
    ;; Update existing issuer record with verified status
    (match (map-get? credential-issuers { issuer-id: issuer-identifier })
      issuer-data (ok (map-set credential-issuers 
                { issuer-id: issuer-identifier } 
                (merge issuer-data { verification-status: true })))
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Updates information for an existing credential issuer
(define-public (update-issuer-information 
    (issuer-identifier (string-ascii 64)) 
    (organization-name (string-ascii 100)) 
    (organization-domain (string-ascii 64)))
  (begin
    ;; Validate all input parameters
    (asserts! (is-valid-issuer-id issuer-identifier) ERR-INVALID-PARAMETER)
    (asserts! (>= (len organization-name) u1) ERR-INVALID-PARAMETER)
    (asserts! (>= (len organization-domain) u1) ERR-INVALID-PARAMETER)
    ;; Verify caller has authority over this issuer
    (asserts! (has-issuer-authority issuer-identifier) ERR-PERMISSION-DENIED)
    
    ;; Update issuer record with new information
    (match (map-get? credential-issuers { issuer-id: issuer-identifier })
      issuer-data (ok (map-set credential-issuers 
                { issuer-id: issuer-identifier } 
                (merge issuer-data { 
                  name: organization-name, 
                  domain: organization-domain 
                })))
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Creates or updates a professional profile for the transaction sender
(define-public (create-or-update-profile 
    (user-name (string-ascii 100)) 
    (email-address (string-ascii 100))
    (metadata-uri (optional (string-utf8 256))))
  (begin
    ;; Validate required profile fields
    (asserts! (>= (len user-name) u1) ERR-INVALID-PARAMETER)
    (asserts! (>= (len email-address) u3) ERR-INVALID-PARAMETER)
    
    ;; Get current blockchain timestamp
    (let ((current-time (default-to u0 (get-block-info? time (- block-height u1))))
          (profile-data {
           display-name: user-name,
           contact-email: email-address,
           metadata-url: metadata-uri,
           registration-timestamp: current-time,
           last-modified-timestamp: current-time
         })
         (existing-profile (is-some (map-get? professional-profiles { wallet-address: tx-sender }))))
      ;; Update existing profile or create new one
      (if existing-profile
        (match (map-get? professional-profiles { wallet-address: tx-sender })
          current-profile 
          (ok (map-set professional-profiles 
                { wallet-address: tx-sender } 
                (merge current-profile { 
                  display-name: user-name, 
                  contact-email: email-address, 
                  metadata-url: metadata-uri,
                  last-modified-timestamp: current-time
                })))
          ERR-RECORD-NOT-FOUND
        )
        (ok (map-set professional-profiles { wallet-address: tx-sender } profile-data))
      )
    )
  )
)

;; Adds an educational credential to the caller's professional profile
(define-public (add-academic-credential
    (institution-identifier (string-ascii 64))
    (degree-title (string-ascii 100))
    (study-major (string-ascii 100))
    (enrollment-date uint)
    (completion-date uint)
    (document-uri (optional (string-utf8 256))))
  (begin
    ;; Validate all input parameters
    (asserts! (is-valid-issuer-id institution-identifier) ERR-INVALID-PARAMETER)
    (asserts! (>= (len degree-title) u1) ERR-INVALID-PARAMETER)
    (asserts! (>= (len study-major) u1) ERR-INVALID-PARAMETER)
    ;; Verify profile exists before adding credentials
    (asserts! (profile-exists tx-sender) ERR-RECORD-NOT-FOUND)
    ;; Validate date logic
    (asserts! (<= enrollment-date completion-date) ERR-VALIDATION-FAILED)
    
    ;; Generate unique credential identifier and store record
    (let ((current-id (var-get next-education-id))
          (credential-identifier (unwrap-panic 
                          (as-max-len? 
                            (concat "EDU-" 
                                   (concat (unwrap-panic (as-max-len? institution-identifier u20)) 
                                           (concat "-" (unwrap-panic (as-max-len? degree-title u8)))))
                            u64)))
          (credential-data {
            institution-id: institution-identifier,
            degree-name: degree-title,
            major-field: study-major,
            enrollment-start: enrollment-date,
            graduation-date: completion-date,
            verification-status: false,
            verifier-wallet: none,
            verification-timestamp: none,
            supporting-documents-url: document-uri
          }))
      ;; Increment counter for next credential
      (var-set next-education-id (+ current-id u1))
      (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
      
      (ok (map-set academic-credentials 
            { credential-holder: tx-sender, credential-id: credential-identifier } 
            credential-data))
    )
  )
)

;; Adds an employment history credential to the caller's professional profile
(define-public (add-work-history-credential
    (employer-identifier (string-ascii 64))
    (job-title (string-ascii 100))
    (job-responsibilities (string-utf8 500))
    (employment-start uint)
    (employment-end (optional uint))
    (document-uri (optional (string-utf8 256))))
  (begin
    ;; Validate all input parameters
    (asserts! (is-valid-issuer-id employer-identifier) ERR-INVALID-PARAMETER)
    (asserts! (>= (len job-title) u1) ERR-INVALID-PARAMETER)
    (asserts! (>= (len job-responsibilities) u1) ERR-INVALID-PARAMETER)
    ;; Verify profile exists before adding credentials
    (asserts! (profile-exists tx-sender) ERR-RECORD-NOT-FOUND)
    
    ;; Validate end date if provided
    (match employment-end
      end-timestamp (asserts! (<= employment-start end-timestamp) ERR-VALIDATION-FAILED)
      true
    )
    
    ;; Generate unique credential identifier and store record
    (let ((current-id (var-get next-employment-id))
          (credential-identifier (unwrap-panic 
                          (as-max-len? 
                            (concat "EMP-" 
                                   (concat (unwrap-panic (as-max-len? employer-identifier u20)) 
                                           (concat "-" (unwrap-panic (as-max-len? job-title u8)))))
                            u64)))
          (credential-data {
            employer-id: employer-identifier,
            position-title: job-title,
            role-description: job-responsibilities,
            start-date: employment-start,
            end-date: employment-end,
            verification-status: false,
            verifier-wallet: none,
            verification-timestamp: none,
            supporting-documents-url: document-uri
          }))
      ;; Increment counter for next credential
      (var-set next-employment-id (+ current-id u1))
      (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
      
      (ok (map-set work-history-credentials 
            { credential-holder: tx-sender, credential-id: credential-identifier } 
            credential-data))
    )
  )
)

;; Adds a professional skill or certification credential to the caller's profile
(define-public (add-skill-certification
    (certification-title (string-ascii 100))
    (certifying-organization (optional (string-ascii 64)))
    (issuance-date uint)
    (expiration-date (optional uint))
    (document-uri (optional (string-utf8 256))))
  (begin
    ;; Validate certification title
    (asserts! (>= (len certification-title) u1) ERR-INVALID-PARAMETER)
    
    ;; Validate certifying organization if provided
    (match certifying-organization
      org-identifier (begin
                  (asserts! (is-valid-issuer-id org-identifier) ERR-INVALID-PARAMETER)
                  (asserts! (issuer-exists org-identifier) ERR-RECORD-NOT-FOUND))
      true
    )
    
    ;; Verify profile exists before adding credentials
    (asserts! (profile-exists tx-sender) ERR-RECORD-NOT-FOUND)
    
    ;; Validate expiration date if provided
    (match expiration-date
      expire-timestamp (asserts! (<= issuance-date expire-timestamp) ERR-VALIDATION-FAILED)
      true
    )
    
    ;; Generate unique credential identifier and store record
    (let ((current-id (var-get next-certification-id))
          (org-substring (match certifying-organization
                          some-org-id (unwrap-panic (as-max-len? some-org-id u15))
                          "none"))
          (credential-identifier (unwrap-panic 
                          (as-max-len? 
                            (concat "SKILL-" 
                                   (concat org-substring 
                                           (concat "-" (unwrap-panic (as-max-len? certification-title u15)))))
                            u64)))
          (credential-data {
            certification-name: certification-title,
            issuing-organization: certifying-organization,
            awarded-date: issuance-date,
            expiration-date: expiration-date,
            verification-status: false,
            verifier-wallet: none,
            verification-timestamp: none,
            supporting-documents-url: document-uri
          }))
      ;; Increment counter for next credential
      (var-set next-certification-id (+ current-id u1))
      (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
      
      (ok (map-set skill-certifications 
            { credential-holder: tx-sender, credential-id: credential-identifier } 
            credential-data))
    )
  )
)

;; Verifies an academic credential on behalf of the issuing institution
(define-public (verify-academic-credential
    (holder-wallet principal)
    (credential-identifier (string-ascii 64))
    (institution-identifier (string-ascii 64)))
  (begin
    ;; Validate all identifiers
    (asserts! (is-valid-issuer-id institution-identifier) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
    ;; Verify caller has verification authority
    (asserts! (can-verify-credentials institution-identifier) ERR-PERMISSION-DENIED)
    (asserts! (is-verified-issuer institution-identifier) ERR-PERMISSION-DENIED)
    ;; Verify credential exists
    (asserts! (academic-credential-exists holder-wallet credential-identifier) ERR-RECORD-NOT-FOUND)
    
    ;; Update credential with verification details
    (match (map-get? academic-credentials 
            { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (begin
        ;; Verify this institution issued the credential
        (asserts! (is-eq (get institution-id credential-record) institution-identifier) ERR-PERMISSION-DENIED)
        (ok (map-set academic-credentials 
              { credential-holder: holder-wallet, credential-id: credential-identifier } 
              (merge credential-record { 
                verification-status: true, 
                verifier-wallet: (some tx-sender),
                verification-timestamp: (some (default-to u0 (get-block-info? time (- block-height u1))))
              })))
      )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Verifies an employment history credential on behalf of the employer
(define-public (verify-work-credential
    (holder-wallet principal)
    (credential-identifier (string-ascii 64))
    (employer-identifier (string-ascii 64)))
  (begin
    ;; Validate all identifiers
    (asserts! (is-valid-issuer-id employer-identifier) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
    ;; Verify caller has verification authority
    (asserts! (can-verify-credentials employer-identifier) ERR-PERMISSION-DENIED)
    (asserts! (is-verified-issuer employer-identifier) ERR-PERMISSION-DENIED)
    ;; Verify credential exists
    (asserts! (work-credential-exists holder-wallet credential-identifier) ERR-RECORD-NOT-FOUND)
    
    ;; Update credential with verification details
    (match (map-get? work-history-credentials 
            { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (begin
        ;; Verify this employer issued the credential
        (asserts! (is-eq (get employer-id credential-record) employer-identifier) ERR-PERMISSION-DENIED)
        (ok (map-set work-history-credentials 
              { credential-holder: holder-wallet, credential-id: credential-identifier } 
              (merge credential-record { 
                verification-status: true, 
                verifier-wallet: (some tx-sender),
                verification-timestamp: (some (default-to u0 (get-block-info? time (- block-height u1))))
              })))
      )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Verifies a skill certification credential on behalf of the certifying organization
(define-public (verify-skill-certification
    (holder-wallet principal)
    (credential-identifier (string-ascii 64))
    (certifier-identifier (string-ascii 64)))
  (begin
    ;; Validate all identifiers
    (asserts! (is-valid-issuer-id certifier-identifier) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
    ;; Verify caller has verification authority
    (asserts! (can-verify-credentials certifier-identifier) ERR-PERMISSION-DENIED)
    (asserts! (is-verified-issuer certifier-identifier) ERR-PERMISSION-DENIED)
    ;; Verify credential exists
    (asserts! (certification-exists holder-wallet credential-identifier) ERR-RECORD-NOT-FOUND)
    
    ;; Update credential with verification details
    (match (map-get? skill-certifications 
            { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (begin
        ;; Verify this organization issued the certification
        (match (get issuing-organization credential-record)
          org-identifier (asserts! (is-eq org-identifier certifier-identifier) ERR-PERMISSION-DENIED)
          true
        )
        
        ;; Check certification has not expired
        (match (get expiration-date credential-record)
          expire-timestamp (asserts! (> expire-timestamp (default-to u0 (get-block-info? time (- block-height u1)))) ERR-CERTIFICATION-EXPIRED)
          true
        )
        
        (ok (map-set skill-certifications 
              { credential-holder: holder-wallet, credential-id: credential-identifier } 
              (merge credential-record { 
                verification-status: true, 
                verifier-wallet: (some tx-sender),
                verification-timestamp: (some (default-to u0 (get-block-info? time (- block-height u1))))
              })))
      )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Revokes verification status from an academic credential
(define-public (revoke-academic-verification
    (holder-wallet principal)
    (credential-identifier (string-ascii 64))
    (institution-identifier (string-ascii 64)))
  (begin
    ;; Validate all identifiers
    (asserts! (is-valid-issuer-id institution-identifier) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
    ;; Verify caller has revocation authority
    (asserts! (or (is-administrator) (has-issuer-authority institution-identifier)) ERR-PERMISSION-DENIED)
    ;; Verify credential exists
    (asserts! (academic-credential-exists holder-wallet credential-identifier) ERR-RECORD-NOT-FOUND)
    
    ;; Remove verification details from credential
    (match (map-get? academic-credentials 
            { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (begin
        ;; Verify this institution issued the credential
        (asserts! (is-eq (get institution-id credential-record) institution-identifier) ERR-PERMISSION-DENIED)
        ;; Verify credential is currently verified
        (asserts! (get verification-status credential-record) ERR-VALIDATION-FAILED)
        (ok (map-set academic-credentials 
              { credential-holder: holder-wallet, credential-id: credential-identifier } 
              (merge credential-record { 
                verification-status: false, 
                verifier-wallet: none,
                verification-timestamp: none 
              })))
      )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Revokes verification status from an employment credential
(define-public (revoke-work-verification
    (holder-wallet principal)
    (credential-identifier (string-ascii 64))
    (employer-identifier (string-ascii 64)))
  (begin
    ;; Validate all identifiers
    (asserts! (is-valid-issuer-id employer-identifier) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
    ;; Verify caller has revocation authority
    (asserts! (or (is-administrator) (has-issuer-authority employer-identifier)) ERR-PERMISSION-DENIED)
    ;; Verify credential exists
    (asserts! (work-credential-exists holder-wallet credential-identifier) ERR-RECORD-NOT-FOUND)
    
    ;; Remove verification details from credential
    (match (map-get? work-history-credentials 
            { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (begin
        ;; Verify this employer issued the credential
        (asserts! (is-eq (get employer-id credential-record) employer-identifier) ERR-PERMISSION-DENIED)
        ;; Verify credential is currently verified
        (asserts! (get verification-status credential-record) ERR-VALIDATION-FAILED)
        (ok (map-set work-history-credentials 
              { credential-holder: holder-wallet, credential-id: credential-identifier } 
              (merge credential-record { 
                verification-status: false, 
                verifier-wallet: none,
                verification-timestamp: none 
              })))
      )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Revokes verification status from a skill certification credential
(define-public (revoke-certification-verification
    (holder-wallet principal)
    (credential-identifier (string-ascii 64))
    (certifier-identifier (string-ascii 64)))
  (begin
    ;; Validate all identifiers
    (asserts! (is-valid-issuer-id certifier-identifier) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-credential-id credential-identifier) ERR-INVALID-PARAMETER)
    ;; Verify caller has revocation authority
    (asserts! (or (is-administrator) (has-issuer-authority certifier-identifier)) ERR-PERMISSION-DENIED)
    ;; Verify credential exists
    (asserts! (certification-exists holder-wallet credential-identifier) ERR-RECORD-NOT-FOUND)
    
    ;; Remove verification details from credential
    (match (map-get? skill-certifications 
            { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (begin
        ;; Verify this organization issued the certification
        (match (get issuing-organization credential-record)
          org-identifier (asserts! (is-eq org-identifier certifier-identifier) ERR-PERMISSION-DENIED)
          true
        )
        ;; Verify credential is currently verified
        (asserts! (get verification-status credential-record) ERR-VALIDATION-FAILED)
        (ok (map-set skill-certifications 
              { credential-holder: holder-wallet, credential-id: credential-identifier } 
              (merge credential-record { 
                verification-status: false, 
                verifier-wallet: none,
                verification-timestamp: none 
              })))
      )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Retrieves complete profile information for a specified wallet address
(define-read-only (get-professional-profile (wallet-address principal))
  (map-get? professional-profiles { wallet-address: wallet-address })
)

;; Retrieves complete information about a credential issuing organization
(define-read-only (get-issuer-details (issuer-identifier (string-ascii 64)))
  (if (is-valid-issuer-id issuer-identifier)
    (map-get? credential-issuers { issuer-id: issuer-identifier })
    none
  )
)

;; Retrieves complete details of an academic credential
(define-read-only (get-academic-credential-details (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (map-get? academic-credentials { credential-holder: holder-wallet, credential-id: credential-identifier })
    none
  )
)

;; Retrieves complete details of an employment history credential
(define-read-only (get-work-credential-details (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (map-get? work-history-credentials { credential-holder: holder-wallet, credential-id: credential-identifier })
    none
  )
)

;; Retrieves complete details of a skill certification credential
(define-read-only (get-certification-details (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (map-get? skill-certifications { credential-holder: holder-wallet, credential-id: credential-identifier })
    none
  )
)

;; Checks if an academic credential has been verified by the issuing institution
(define-read-only (is-academic-credential-verified (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (match (map-get? academic-credentials { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record (get verification-status credential-record)
      false
    )
    false
  )
)

;; Checks if an employment credential has been verified by the employer
(define-read-only (is-work-credential-verified (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (match (map-get? work-history-credentials { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record (get verification-status credential-record)
      false
    )
    false
  )
)

;; Checks if a skill certification is verified and has not expired
(define-read-only (is-certification-valid (holder-wallet principal) (credential-identifier (string-ascii 64)))
  (if (is-valid-credential-id credential-identifier)
    (match (map-get? skill-certifications { credential-holder: holder-wallet, credential-id: credential-identifier })
      credential-record 
      (and 
        (get verification-status credential-record)
        (match (get expiration-date credential-record)
          expire-timestamp (> expire-timestamp (default-to u0 (get-block-info? time (- block-height u1))))
          true
        )
      )
      false
    )
    false
  )
)

;; Checks if an organization has been approved to verify credentials
(define-read-only (is-verified-issuer (issuer-identifier (string-ascii 64)))
  (if (is-valid-issuer-id issuer-identifier)
    (match (map-get? credential-issuers { issuer-id: issuer-identifier })
      issuer-record (get verification-status issuer-record)
      false
    )
    false
  )
)