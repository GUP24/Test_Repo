SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_PendingPersCovg_id    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_get_max_PendingPersCovg_id]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_get_max_PendingPersCovg_id]
GO


CREATE procedure [dbo].[map_get_max_PendingPersCovg_id]
	@iEmpID 			int,
	@iJobID 			int,
	@iPersonsCoverageID	int,
	@PersonsID 			int		=	0,
	@ProductsID 		int		=	0,
	@DependentsID 		int		=	0,
	@tiFlag66			tinyint	= 	1
			     
/******************************************************************
Purpose :   This will retrieve 
				1) the Max(PendingPersRecordID) + 1 From PendingPersCoverage
				2) the Max(SaveOrder) + 1 From PendingPersCoverage Where PersonCoverageID = x
				for the AppPersonCoverage table to use in Mapper

Inputs  :   EmployersId	@iEmpID 
			JobID		@iJobID 
		
Returns :   SaveOrder

Authors :	Hung Bui		Created		09/21/2001

			Thuy Bui		06/21/2005	6.6

FieldID	FieldName					Table
	1	PersonsID					Persons
	2	PersonsCoverageID			Max of PersonCoverage, AppPersonCoverage and PendingPersCoverage
	3	AppPersonRecordID			AppPersonCoverage
	4	PendingPersRecordID			PendingPersCoverage
	5	PersonsCoverageID			Max of NextYearPersonCoverage and NextYearPendingPersCoverage
	6	DependentsID				Dependents
	7	DependentCoveragesID		Max of DependentCoverage and AppDependentCoverage
	8	AppDepRecordID				AppDependentCoverage
	9	DependentCoveragesID		NextYearDependentCoverage
	10	PersonCOBCoverageID			PersonCOBCoverage
	11	TableRecordID				PersonDependentCOBRACoverage
	12	RejectedID					RejectedAppDependentCoverage
	13	RejectedAppID				RejectedAppPersonCoverage
	14	RejectedID					RejectedNYPendingPersCoverage
	15	RejectedID					RejectedPendingPersCoverage
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @iErrNo 	int

DECLARE @vcMsg		varchar(255)

DECLARE @vcEmpKey	varchar(30)

/*
DECLARE @iEmpID 			int,
		@iJobID 			int,
		@iPersonsCoverageID	int,
		@PersonsID 			int,
		@ProductsID 		int,
		@DependentsID 		int,
		@tiFlag66			tinyint

SELECT	@iEmpID 			= xxx,
		@iJobID 			= xxx,
		@iPersonsCoverageID	= xxxxxx,
		@PersonsID 			= xxxxxx,
		@ProductsID 		= xxxxxx,
		@DependentsID 		= xxxxxx,
		@tiFlag66			= 0
*/

IF @tiFlag66 = 1
	BEGIN
		DECLARE	@Range 				int,
				@EmployersID 		int,
				@AuditLogonID 		int,
				@StartID 			int,
				@EndID 				int

		SELECT	@Range 				= 1,
				@EmployersID 		= 0,
				@AuditLogonID 		= -99,
				@StartID 			= 0,
				@EndID 				= 0
				
		
		SET @vcEmpKey = CAST(@iEmpID AS varchar(30))

		SELECT	@EmployersID = [EmployersID]
		FROM	Employers
		WHERE	EmployerKey = @vcEmpKey

		SET @EmployersID = ISNULL(@EmployersID, 0)

		IF @EmployersID = 0
			RAISERROR ('EmployersID cannot be zero! Please contact support staff', 16, 1)


		EXEC dbo.stp_S_NewID	@FieldID 			= 	4,
								@Range 				= 	@Range,
								@PersonsID 			= 	@PersonsID,
								@ProductsID 		= 	@ProductsID,
								@EmployersID 		= 	@EmployersID,
								@DependentsID 		= 	@DependentsID,
								@PersonsCoverageID 	= 	@iPersonsCoverageID,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SELECT	@EndID
	END
ELSE
	BEGIN
		-- Get PendingPersRecordID
		-- Max(PendingPersRecordID) + 1 From PendingPersCoverage
		SELECT	ISNULL(MAX(PendingPersRecordID), 0) + 1
		FROM	PendingPersCoverage
	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@iErrNo = 1
		GOTO 	ERRHANDLER
	END
	
	
RETURN


ERRHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'Cannot get max ids for PendingPersCoverage table.'
			
			ELSE 'Unknown error occured.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

