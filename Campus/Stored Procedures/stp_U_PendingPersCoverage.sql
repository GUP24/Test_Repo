CREATE PROCEDURE [stage].[stp_U_PendingPersCoverage]
	 @PendingPersRecordID int,
	 @eeElectionTypeID int,
	 @eeApprovalFlagID int,
	 @ApprovedBy int,
	 @ApprovalDate DateTime,
	 @RejectionReason varchar(255)

AS
SET NOCOUNT ON

update	PendingPersCoverage
set 	eeApprovalFlagID = @eeApprovalFlagID,
		ApprovedBy = @ApprovedBy,
		ApprovalDate = @ApprovalDate,
		RejectionReason = @RejectionReason

where	PendingPersRecordID = @PendingPersRecordID
	and eeElectionTypeID = @eeElectionTypeID




