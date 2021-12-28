CREATE PROCEDURE [stage].[stp_U_NextYearPendingPersCoverage]
	 @PendingPersRecordID int,
	 @eeElectionTypeID int,
	 @eeApprovalFlagID int,
	 @ApprovedBy int,
	 @ApprovalDate DateTime,
	 @RejectionReason varchar(255)

AS
SET NOCOUNT ON

update	NextYearPendingPersCoverage
set 	eeApprovalFlagID = @eeApprovalFlagID,
		ApprovedBy = @ApprovedBy,
		ApprovalDate = @ApprovalDate,
		RejectionReason = @RejectionReason

where	PersonsCoverageID = @PendingPersRecordID
	and eeElectionTypeID = @eeElectionTypeID

