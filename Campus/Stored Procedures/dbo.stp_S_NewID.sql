IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_NewID]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_NewID]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_NewID
	@FieldID int,
	@Range int,
	@PersonsID int = 0,
	@ProductsID int = 0,
	@EmployersID int = 0,
	@DependentsID int = 0,
	@PersonsCoverageID int  = 0,
	@AuditLogonID int,
	@StartID int  = 0 Output,
	@EndID int  = 0 Output
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_S_NewID
		-- Purpose		: This procedure generates a new ID for the specified fieldID, it can also return a range of ID's that
							mapper can use for bulk inserts

FieldID	FieldName					Table
	1	PersonsID					Persons
	2	PersonsCoverageID			Max of PersonCoverage, AppPersonCoverage and PendingPersCoverage
	3	AppPersonRecordID			AppPersonCoverage
	4	PendingPersRecordID		PendingPersCoverage
	5	PersonsCoverageID			Max of NextYearPersonCoverage and NextYearPendingPersCoverage
	6	DependentsID				Dependents
	7	DependentCoveragesID		Max of DependentCoverage and AppDependentCoverage
	8	AppDepRecordID			AppDependentCoverage
	9	DependentCoveragesID		NextYearDependentCoverage
	10	PersonCOBCoverageID		PersonCOBCoverage
	11	TableRecordID				PersonDependentCOBRACoverage -- This is not in use because
									the Primary Key of this table is an identity column.
	12	RejectedID					RejectedAppDependentCoverage
	13	RejectedAppID				RejectedAppPersonCoverage
	14	RejectedID					RejectedNYPendingPersCoverage
	15	RejectedID					RejectedPendingPersCoverage
	16	LogonID				Logon from the Inc Database TD#4856
							
		-- Notes			:  Release 6.6 Project 66-16
		-- Created By	: Yogesh
		-- Created On	: 5/2/2005

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}

**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure

Declare		@FieldID int,
			@Range int,
			@AuditLogonID int,
			@StartID int,
			@EndID int, 
			@PersonsID int ,
			@ProductsID int ,
			@EmployersID int,
			@DependentsID int,
			@PersonsCoverageID int


Set	@FieldID = 7
Set  @Range = 1
Set @AuditLogonID = -33
--Set @PersonsID = 214170
--Set @ProductsID = 9
--Set @EmployersID = 1
Set @DependentsID = 1170928
Set @PersonsCoverageID = 1625215 
	
**/
-- End Test Code


--Begin Variable Declaration
--End Variable Declaration


-- Begin Variable Initialization
Set @StartID = 0
Set @EndID = 0
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	If (@Range > 0)
		Begin
		
			-- PersonsCoverageID from PersonCoverage OR AppPersonCoverage OR PendingPersCoverage
			If (@FieldID = 2) and (@PersonsID > 0) and (@ProductsID > 0) and (@EmployersID > 0) and (@Range = 1)
				Begin
					Select @StartID = MaxID
					from
					(	Select PersonsCoverageID as MaxID from PersonCoverage Where PersonsID = @PersonsID and EmployersID = @EmployersID and ProductsID = @ProductsID UNION
						Select PersonsCoverageID as MaxID from AppPersonCoverage Where PersonsID = @PersonsID and EmployersID = @EmployersID and ProductsID = @ProductsID UNION
						Select PersonsCoverageID as MaxID from PendingPersCoverage Where PersonsID = @PersonsID and EmployersID = @EmployersID and ProductsID = @ProductsID 
					) as MaxIDs Where MaxID > 0
				
					If @@Error <> 0
						Begin
							raiserror ('Error generating new id, please contact support staff',16,1)
							
						End
		
					If @StartID > 0
						Set @EndID = @StartID
				End
			-- PersonsCoverageID from NextYearPersonCoverage OR NextYearPendingPersCoverage	
			If (@FieldID = 5) and (@PersonsID > 0) and (@ProductsID > 0) and (@EmployersID > 0) and (@Range = 1)
				Begin
					Select @StartID = MaxID
					from
					(	Select PersonsCoverageID as MaxID from NextYearPersonCoverage Where PersonsID = @PersonsID and EmployersID = @EmployersID and ProductsID = @ProductsID UNION
						Select PersonsCoverageID as MaxID from NextYearPendingPersCoverage Where PersonsID = @PersonsID and EmployersID = @EmployersID and ProductsID = @ProductsID 
					) as MaxIDs Where MaxID > 0
		
					If @@Error <> 0
						Begin
							raiserror ('Error generating new id, please contact support staff',16,1)
							
						End
				
					If @StartID > 0
						Set @EndID = @StartID
				End
		
			-- DependentCoveragesID from AppDependentCoverage and DependentCoverage
			If (@FieldID = 7) and (@PersonsCoverageID > 0) and (@DependentsID > 0) and (@Range = 1)
				Begin
					Select @StartID = MaxID
					from
					(	Select DependentCoveragesID as MaxID from DependentCoverage Where PersonsCoverageID  = @PersonsCoverageID and DependentsID = @DependentsID UNION
						Select DependentCoveragesID as MaxID from AppDependentCoverage Where PersonsCoverageID  = @PersonsCoverageID and DependentsID = @DependentsID
					) as MaxIDs Where MaxID > 0
		
					If @@Error <> 0
						Begin
							raiserror ('Error generating new id, please contact support staff',16,1)
							
						End
				
					If @StartID > 0
						Set @EndID = @StartID
				End
				
		
			-- DependentCoveragesID from NextYearDependentCoverage
			If (@FieldID = 9) and (@PersonsCoverageID > 0) and (@DependentsID > 0) and (@Range = 1)
				Begin
					Select @StartID = DependentCoveragesID 
					from NextYearDependentCoverage 
					Where	PersonsCoverageID  = @PersonsCoverageID and 
							DependentsID = @DependentsID 
		
					If @@Error <> 0
						Begin
							raiserror ('Error generating new id, please contact support staff',16,1)
							
						End
							
					If @StartID > 0
						Set @EndID = @StartID
				End
				
			
			If (@StartID <= 0) and (@EndID <= 0)
				Begin
					SET TRANSACTION ISOLATION LEVEL REPEATABLE READ
					BEGIN TRANSACTION

				
					Select @StartID = IDValue, @EndID = (IDValue + @Range - 1) 
					from CampusIDValue
					Where FieldID = @FieldID
		
					If @@Error <> 0
						Begin
							raiserror ('Error generating new id, please contact support staff',16,1)
							ROLLBACK TRANSACTION
						End
		
					Update CampusIDValue
						Set 	IDValue = @EndID + 1,
							AuditLogonID = @AuditLogonID,
							DataChangeDate = getdate()
					Where FieldID = @FieldID
		
					If @@Error <> 0
						Begin
							raiserror ('Error generating new id, please contact support staff',16,1)
							ROLLBACK TRANSACTION
						End
					COMMIT TRANSACTION						
				End
		--Select 'Final Answer', @StartID,@EndID
		End
	Else
		raiserror ('Error generating new id, please provide a valid range',16,1)			

END
