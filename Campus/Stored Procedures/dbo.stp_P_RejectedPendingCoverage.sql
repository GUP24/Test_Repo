create procedure stage.stp_P_RejectedPendingCoverage 
(
@PersonsCoverageID int, 
@PersonsID int,
@ProductsID int,
@OptionsID int,
@EmployersID int,
@Volume decimal(18,2),
@CYNYFlag tinyint,
@RejectionReason varchar(255),
@RejectedID int,
@AuditLogonID int
)
AS

/********************************************************************************
FOR:		Rejected pending coverage record insert or update
CAMPUS VERSION: 10.05
DATE CREATED:	[03/12/2010]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/

/*
@CYNYFlag 
	1 - Current Year
	2 - Next Year
@RejectedID
	0 - EOI approved, delete any existing record from table
	> 0 - Insert/Update
*/

Set nocount on

Declare @MaxRejectedPendingRecordID int

IF @RejectedID = 0
begin
	Delete from RejectedPendingCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID
end
ELSE
begin
	If Exists(Select * from RejectedPendingCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID)
	begin
		Update RejectedPendingCoverage
		set OptionsID = @OptionsID,
			Volume = @Volume,
			RejectionReason = @RejectionReason,
			RejectedID = @RejectedID,
			CYNYFlag = @CYNYFlag,
			AuditLogonID = @AuditLogonID,
			DataChangeDate = getdate()
		Where PersonsID = @PersonsID 
			and ProductsID = @ProductsID 
	end
	Else
	begin
		select @MaxRejectedPendingRecordID = isnull(Max(RejectedPendingRecordID),0) + 1 from RejectedPendingCoverage

		Insert Into RejectedPendingCoverage
		values(@MaxRejectedPendingRecordID, @PersonsCoverageID, @PersonsID, @ProductsID, @OptionsID, @EmployersID, @Volume, @CYNYFlag, @RejectionReason,@RejectedID, @AuditLogonID, getdate())
	end
end