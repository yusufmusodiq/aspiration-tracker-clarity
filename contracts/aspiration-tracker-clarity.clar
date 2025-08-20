;; ================================================================
;; Aspiration Tracking Framework
;; A decentralized system for personal and team goal management
;; ================================================================

;; Standard response codes for error handling
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_DUPLICATE_ENTRY (err u409))
(define-constant ERR_BAD_REQUEST (err u400))

;; ================================================================
;; DATA STORAGE STRUCTURES
;; ================================================================

;; Primary data store for individual aspirations
(define-map aspiration-vault
    principal
    {
        aspiration-text: (string-ascii 100),
        completion-indicator: bool
    }
)

;; Secondary data store for aspiration importance metrics
(define-map aspiration-significance
    principal
    {
        importance-metric: uint
    }
)

;; Temporal constraints for aspirations
(define-map aspiration-timeframes
    principal
    {
        target-block: uint,
        notification-sent: bool
    }
)

;; ================================================================
;; UTILITY FUNCTIONS
;; ================================================================

;; Client-facing verification endpoint
;; Non-state-modifying function to check aspiration existence and metadata
(define-public (verify-aspiration-records)
    (let
        (
            (user-identity tx-sender)
            (existing-entry (map-get? aspiration-vault user-identity))
        )
        (if (is-some existing-entry)
            (let
                (
                    (retrieved-record (unwrap! existing-entry ERR_NOT_FOUND))
                    (aspiration-content (get aspiration-text retrieved-record))
                    (aspiration-status (get completion-indicator retrieved-record))
                )
                (ok {
                    entry-exists: true,
                    content-size: (len aspiration-content),
                    is-completed: aspiration-status
                })
            )
            (ok {
                entry-exists: false,
                content-size: u0,
                is-completed: false
            })
        )
    )
)

;; ================================================================
;; CORE MANIPULATION FUNCTIONS
;; ================================================================

;; Creates a new aspiration entry in the system
;; Ensures no duplicate entries are created for the same principal
(define-public (create-aspiration 
    (aspiration-content (string-ascii 100)))
    (let
        (
            (user-identity tx-sender)
            (existing-entry (map-get? aspiration-vault user-identity))
        )
        (if (is-none existing-entry)
            (begin
                (if (is-eq aspiration-content "")
                    (err ERR_BAD_REQUEST)
                    (begin
                        (map-set aspiration-vault user-identity
                            {
                                aspiration-text: aspiration-content,
                                completion-indicator: false
                            }
                        )
                        (ok "New aspiration successfully documented in the system.")
                    )
                )
            )
            (err ERR_DUPLICATE_ENTRY)
        )
    )
)

;; Updates an existing aspiration's details
;; Allows modification of both description and completion status
(define-public (update-aspiration
    (aspiration-content (string-ascii 100))
    (completion-status bool))
    (let
        (
            (user-identity tx-sender)
            (existing-entry (map-get? aspiration-vault user-identity))
        )
        (if (is-some existing-entry)
            (begin
                (if (is-eq aspiration-content "")
                    (err ERR_BAD_REQUEST)
                    (begin
                        (if (or (is-eq completion-status true) (is-eq completion-status false))
                            (begin
                                (map-set aspiration-vault user-identity
                                    {
                                        aspiration-text: aspiration-content,
                                        completion-indicator: completion-status
                                    }
                                )
                                (ok "Aspiration details successfully refreshed in the system.")
                            )
                            (err ERR_BAD_REQUEST)
                        )
                    )
                )
            )
            (err ERR_NOT_FOUND)
        )
    )
)

;; Completely eliminates an aspiration from the system
;; Purges all associated data from blockchain storage
(define-public (delete-aspiration)
    (let
        (
            (user-identity tx-sender)
            (existing-entry (map-get? aspiration-vault user-identity))
        )
        (if (is-some existing-entry)
            (begin
                (map-delete aspiration-vault user-identity)
                (ok "Aspiration successfully eliminated from records.")
            )
            (err ERR_NOT_FOUND)
        )
    )
)

;; ================================================================
;; COLLABORATIVE FUNCTIONALITY
;; ================================================================

;; Enables delegation of aspirations between system users
;; Creates an aspiration directly linked to another principal
(define-public (delegate-aspiration
    (recipient-identity principal)
    (aspiration-content (string-ascii 100)))
    (let
        (
            (existing-entry (map-get? aspiration-vault recipient-identity))
        )
        (if (is-none existing-entry)
            (begin
                (if (is-eq aspiration-content "")
                    (err ERR_BAD_REQUEST)
                    (begin
                        (map-set aspiration-vault recipient-identity
                            {
                                aspiration-text: aspiration-content,
                                completion-indicator: false
                            }
                        )
                        (ok "Aspiration successfully delegated to specified user.")
                    )
                )
            )
            (err ERR_DUPLICATE_ENTRY)
        )
    )
)

;; ================================================================
;; EXTENDED MANAGEMENT CAPABILITIES
;; ================================================================

;; Sets a blockchain-based timeframe for completion
;; Allows temporal tracking of progress toward aspiration
(define-public (set-aspiration-timeframe (block-count-deadline uint))
    (let
        (
            (user-identity tx-sender)
            (existing-entry (map-get? aspiration-vault user-identity))
            (completion-checkpoint (+ block-height block-count-deadline))
        )
        (if (is-some existing-entry)
            (if (> block-count-deadline u0)
                (begin
                    (map-set aspiration-timeframes user-identity
                        {
                            target-block: completion-checkpoint,
                            notification-sent: false
                        }
                    )
                    (ok "Aspiration timeframe successfully established.")
                )
                (err ERR_BAD_REQUEST)
            )
            (err ERR_NOT_FOUND)
        )
    )
)

;; Classifies aspiration by importance level
;; Uses three-tier classification system (1=low, 2=medium, 3=high)
(define-public (set-aspiration-importance (importance-level uint))
    (let
        (
            (user-identity tx-sender)
            (existing-entry (map-get? aspiration-vault user-identity))
        )
        (if (is-some existing-entry)
            (if (and (>= importance-level u1) (<= importance-level u3))
                (begin
                    (map-set aspiration-significance user-identity
                        {
                            importance-metric: importance-level
                        }
                    )
                    (ok "Aspiration importance level successfully recorded.")
                )
                (err ERR_BAD_REQUEST)
            )
            (err ERR_NOT_FOUND)
        )
    )
)

